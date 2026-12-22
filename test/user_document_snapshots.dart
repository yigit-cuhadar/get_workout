// Stand-ins for Firestore's sealed classes: the fake Firestore cannot tell
// a snapshot from the cache or with writes the server has not confirmed.
// ignore_for_file: subtype_of_sealed_class
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mocktail/mocktail.dart';

class _Firestore extends Mock implements FirebaseFirestore {}

class _Users extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class _User extends Mock implements DocumentReference<Map<String, dynamic>> {}

class _Snapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class _Metadata extends Mock implements SnapshotMetadata {}

/// A Firestore whose `users/{uid}` gives the snapshots a test adds.
class UserDocumentSnapshots {
  UserDocumentSnapshots() {
    final users = _Users();
    final user = _User();
    when(() => firestore.collection('users')).thenReturn(users);
    when(() => users.doc(any())).thenReturn(user);
    when(user.snapshots).thenAnswer((_) => _snapshots.stream);
  }

  final FirebaseFirestore firestore = _Firestore();
  final _snapshots =
      StreamController<DocumentSnapshot<Map<String, dynamic>>>.broadcast();

  /// The document holding [data], null for a missing one; from the server
  /// unless [cached], and with local writes on top when [pending].
  void add(
    Map<String, dynamic>? data, {
    bool cached = false,
    bool pending = false,
  }) {
    final metadata = _Metadata();
    when(() => metadata.isFromCache).thenReturn(cached);
    when(() => metadata.hasPendingWrites).thenReturn(pending);
    final snapshot = _Snapshot();
    when(() => snapshot.exists).thenReturn(data != null);
    when(snapshot.data).thenReturn(data);
    when(() => snapshot.metadata).thenReturn(metadata);
    _snapshots.add(snapshot);
  }
}
