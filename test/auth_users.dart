import 'dart:async';

import 'package:forge_auth/forge_auth.dart';

/// The signed-in user as Firebase reports it: each new listener first gets
/// the latest user, then every change, so a user added before a cubit
/// subscribes is not lost.
class AuthUsers {
  AuthUsers();

  /// TEMP experiment: no replay.
  AuthUsers.plain() : _replay = false;

  var _replay = true;
  final _changes = StreamController<AuthUser?>.broadcast();
  var _known = false;
  AuthUser? _latest;

  Stream<AuthUser?> get stream => Stream.multi((listener) {
    if (_known && _replay) listener.add(_latest);
    final subscription = _changes.stream.listen(
      listener.add,
      onError: listener.addError,
      onDone: listener.close,
    );
    listener.onCancel = subscription.cancel;
  });

  void add(AuthUser? user) {
    _known = true;
    _latest = user;
    _changes.add(user);
  }

  Future<void> close() => _changes.close();
}
