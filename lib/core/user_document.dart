import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_firebase/forge_firebase.dart';

/// Follows `users/{uid}`, a document several features share; empty when the
/// user has none. Errors arrive as [Failure]s.
///
/// Offline, a document never loaded on this device reads as missing, or as
/// only the fields written here meanwhile. That says nothing about what an
/// account has stored, so it is a [NetworkFailure], after which the caller
/// has to follow again: Firestore does not report a document the server
/// then finds missing too. A guest ([isGuest]) lives on this device alone,
/// so what the device knows is all there is.
Stream<Map<String, dynamic>> watchUserDocument(
  FirebaseFirestore firestore,
  String uid, {
  required bool Function(String uid) isGuest,
  required String logTag,
}) {
  // Once known, later snapshots build on it, offline too.
  var known = false;
  return firestore
      .collection('users')
      .doc(uid)
      .snapshots()
      .transform(
        StreamTransformer.fromHandlers(
          handleData: (snap, sink) {
            known = known || isGuest(uid) || _isStored(snap);
            known
                ? sink.add(snap.data() ?? const {})
                : sink.addError(const NetworkFailure('user not cached'));
          },
          handleError: (error, stack, sink) {
            final failure =
                mapFirebaseError(error) ?? UnknownFailure('$error', error);
            Log.e(logTag, failure.message, error, stack);
            sink.addError(failure, stack);
          },
        ),
      );
}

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
