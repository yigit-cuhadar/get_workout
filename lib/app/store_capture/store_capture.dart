import 'package:forge_auth/forge_auth.dart';

import 'capture_handshake.dart';

/// The request that has the host seed the demo data for the uid written
/// before it.
const seedRequest = 'seed';

/// A store screenshot, in the order the capture takes them. The lock
/// screen's is last: the device stays locked after it.
enum Shot {
  plan('plan', Duration(seconds: 7)),
  today('today', Duration(seconds: 4)),
  progress('progress', Duration(seconds: 4)),
  calendar('calendar', Duration(seconds: 5)),
  volume('volume', Duration(seconds: 4)),
  strength('strength', Duration(seconds: 4)),
  exerciseBench('exercise_bench', Duration(seconds: 6)),
  lock('lock', Duration.zero);

  const Shot(this.file, this.settle);

  /// The capture's file name without `.png`, and its request's name.
  final String file;

  /// How long the screen is left to settle before it is captured.
  final Duration settle;
}

/// The shots [value] asks for, in [Shot] order.
List<Shot> parseShots(String value) {
  if (value.trim() == 'all') return Shot.values;
  final byFile = {for (final shot in Shot.values) shot.file: shot};
  final asked = <Shot>{};
  for (final name in value.split(',')) {
    final shot = byFile[name.trim()];
    if (shot == null) {
      throw FormatException(
        'Unknown shot "${name.trim()}"; known: ${byFile.keys.join(', ')}',
      );
    }
    asked.add(shot);
  }
  return [
    for (final shot in Shot.values)
      if (asked.contains(shot)) shot,
  ];
}

/// Whether the calendar shot shows last month instead of [today]'s: the
/// demo account's workouts reach only up to today, so a month in its first
/// half would look empty, while last month is whole (the seed covers eight
/// weeks).
bool calendarShowsLastMonth(DateTime today) => today.day < 15;

/// The uid the host may seed: [user]'s when it is a guest. The host's seed
/// deletes the user's own workouts and body entries and overwrites the
/// profile and the program, so an account somebody signed in to is refused.
String guestUid(AuthUser user) => user.isAnonymous
    ? user.id
    : throw StateError(
        'The store capture seeds over its user: sign out of '
        '${user.email ?? user.id} and run it on a guest.',
      );

/// What the app does for the capture.
abstract interface class CaptureScreens {
  /// Waits for the signed-in user, who must be a guest ([guestUid]).
  Future<String> signedInUid();

  /// Once the demo data is seeded: Premium, no tips, no workout in
  /// progress.
  Future<void> prepare();

  /// Opens [shot]'s screen. For [Shot.lock], a rest is running and its end
  /// is returned: the host captures once it is under a minute away.
  Future<DateTime?> show(Shot shot);
}

/// Takes the shots [request] asks for ([parseShots]): the uid for the
/// host, the [seedRequest], then each shot shown, left to settle and asked
/// of the host, with the rest's end when the shot has one. A failure is
/// told to the host, then rethrown.
Future<void> runCapture(
  String request,
  CaptureScreens screens,
  CaptureHandshake host, {
  Future<void> Function(Duration) wait = Future<void>.delayed,
}) async {
  try {
    final shots = parseShots(request);
    await host.writeUid(await screens.signedInUid());
    await host.request(seedRequest);
    await screens.prepare();
    for (final shot in shots) {
      final restEndsAt = await screens.show(shot);
      await wait(shot.settle);
      if (restEndsAt != null) await host.writeRestEnd(restEndsAt);
      await host.request(shot.file);
    }
  } on Object catch (error) {
    await host.fail(error);
    rethrow;
  }
}
