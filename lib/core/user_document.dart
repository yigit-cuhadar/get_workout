import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_firebase/forge_firebase.dart';

/// How long the server is asked for a document this device does not know:
/// about as long as Firestore itself takes to call the app offline.
const _serverWait = Duration(seconds: 10);

/// Follows `users/{uid}`, a document several features share; empty when the
/// user has none. Errors arrive as [Failure]s.
///
/// Firestore gives a document this device never loaded, or last heard is
/// missing, as missing, or as only the fields written here meanwhile, even
/// online while the server has yet to answer. That says nothing about what
/// an account has stored, so the server is asked. Without an answer it is a
/// [NetworkFailure], after which the caller has to follow again: Firestore
/// does not report a document the server then finds missing too. For a guest
/// ([isGuest]) what the device knows counts, so that onboarding opens
/// offline.
///
/// While [deletionUnderway] nothing is followed or asked: Firestore is
/// terminated then, and a call meanwhile can crash the app. The stream stays
/// open, and goes on if the account was not deleted.
Stream<Map<String, dynamic>> watchUserDocument(
  FirebaseFirestore firestore,
  String uid, {
  required bool Function(String uid) isGuest,
  required ValueListenable<bool> deletionUnderway,
  required String logTag,
}) => Stream.multi((listener) {
  // Once known, later snapshots build on it, offline too.
  var known = false;
  var asking = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? snapshots;
  // An answer that comes too late to count.
  bool late() => known || deletionUnderway.value || listener.isClosed;
  void add(DocumentSnapshot<Map<String, dynamic>> snap) {
    known = true;
    listener.add(snap.data() ?? const {});
  }

  Future<void> ask(DocumentReference<Map<String, dynamic>> user) async {
    asking = true;
    try {
      final answer = await user
          .get(const GetOptions(source: Source.server))
          .timeout(_serverWait);
      // It holds the writes made here too.
      if (!late()) add(answer);
    } on Object {
      if (!late()) listener.addError(const NetworkFailure('user not cached'));
    } finally {
      asking = false;
    }
  }

  void follow() {
    if (deletionUnderway.value) {
      unawaited(snapshots?.cancel());
      snapshots = null;
      return;
    }
    snapshots ??= firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen(
          (snap) {
            if (known || isGuest(uid) || _isStored(snap)) {
              add(snap);
            } else if (!asking) {
              unawaited(ask(snap.reference));
            }
          },
          onError: (Object error, StackTrace stack) {
            final failure =
                mapFirebaseError(error) ?? UnknownFailure('$error', error);
            Log.e(logTag, failure.message, error, stack);
            listener.addError(failure, stack);
          },
          onDone: listener.close,
        );
  }

  deletionUnderway.addListener(follow);
  follow();
  listener.onCancel = () {
    deletionUnderway.removeListener(follow);
    return snapshots?.cancel();
  };
});

/// Whether [snap] is what the server has, not only what this device wrote:
/// with writes still pending, only a completed onboarding tells.
bool _isStored(DocumentSnapshot<Map<String, dynamic>> snap) {
  if (!snap.metadata.isFromCache) return true;
  if (!snap.exists) return false;
  if (!snap.metadata.hasPendingWrites) return true;
  final profile = snap.data()?['profile'];
  return profile is Map && profile.containsKey('onboardingCompletedAt');
}

/// Whether [uid] is signed in as a guest.
bool isGuestUser(GetCurrentUser currentUser, String uid) {
  final user = currentUser();
  return user != null && user.id == uid && user.isAnonymous;
}
