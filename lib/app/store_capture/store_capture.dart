import 'capture_handshake.dart';

/// The environment variable that starts the store capture in a debug build,
/// set by `tool/store/capture.sh` as `SIMCTL_CHILD_GW_STORE_CAPTURE`: `all`,
/// or [Shot.file] names separated by commas.
const storeCaptureVariable = 'GW_STORE_CAPTURE';

/// The request that has the host seed the demo data for the uid written
/// before it.
const seedRequest = 'seed';

/// A store screenshot, in the order the capture takes them. The lock
/// screen's is last: the device stays locked after it.
enum Shot {
  plan('plan', Duration(seconds: 7)),
  today('today', Duration(seconds: 4)),
  progress('progress', Duration(seconds: 4)),
  volume('volume', Duration(seconds: 4)),
  strength('strength', Duration(seconds: 4)),
  exerciseBench('exercise_bench', Duration(seconds: 6)),
  exercisesChest('exercises_chest', Duration(seconds: 6)),
  programs('programs', Duration(seconds: 4)),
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

/// How long the host waits after locking before it captures; the same in
/// `tool/store/capture.sh`.
const lockSettle = Duration(seconds: 6);

/// The rest left when the lock screen is captured: under a minute, as above
/// it the countdown shows "M:--".
const lockRestLeft = Duration(seconds: 55);

/// How long to wait, at [now], before asking for the lock screen with a
/// rest ending at [restEndsAt], so [lockRestLeft] is left once captured.
Duration lockDelay(DateTime restEndsAt, DateTime now) {
  final delay = restEndsAt.difference(now) - lockRestLeft - lockSettle;
  return delay.isNegative ? Duration.zero : delay;
}

/// What the app does for the capture.
abstract interface class CaptureScreens {
  /// Waits for the signed-in user.
  Future<String> signedInUid();

  /// Once the demo data is seeded: Premium, no tips, no workout in
  /// progress.
  Future<void> prepare();

  /// Opens [shot]'s screen.
  Future<void> show(Shot shot);
}

/// Takes the shots [request] asks for ([parseShots]): the uid for the
/// host, the [seedRequest], then each shot shown, left to settle and asked
/// of the host. A failure is told to the host, then rethrown.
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
      await screens.show(shot);
      await wait(shot.settle);
      await host.request(shot.file);
    }
  } on Object catch (error) {
    await host.fail(error);
    rethrow;
  }
}
