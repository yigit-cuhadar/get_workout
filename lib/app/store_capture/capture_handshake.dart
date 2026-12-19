import 'dart:async';
import 'dart:io';

/// The folder of the handshake in the app's Documents, which the host
/// reaches through `xcrun simctl get_app_container`.
const captureFolder = 'store_capture';

/// The file handshake with `tool/store/capture.sh` in [dir]. Before the
/// launch the host writes the request (`all`, or `Shot.file` names separated
/// by commas) to `run`, which the app takes ([takeRun]); iOS hands an app
/// none of the launch's environment variables. The app then writes
/// a request's name to `ready`; the host acts on it (a screenshot, or the
/// seed) and writes the same name to `shot`. Files are written whole and
/// renamed into place, so neither side reads half of one.
class CaptureHandshake {
  CaptureHandshake(
    this.dir, {
    this.poll = const Duration(milliseconds: 250),
    this.timeout = const Duration(minutes: 15),
  });

  final Directory dir;
  final Duration poll;

  /// How long a request waits for the host: the lock screen's waits for
  /// the device to be locked by hand and for the rest to run down.
  final Duration timeout;

  File get _shot => File('${dir.path}/shot');

  /// The request the host left for this launch, the file deleted so the
  /// host sees the capture mode started and a later launch runs as usual;
  /// null without one.
  Future<String?> takeRun() async {
    final run = File('${dir.path}/run');
    if (!await run.exists()) return null;
    final request = (await run.readAsString()).trim();
    await run.delete();
    return request.isEmpty ? null : request;
  }

  /// For the host's seed.
  Future<void> writeUid(String uid) => _write('uid', uid);

  /// When the running rest ends, in seconds since the epoch, for the host
  /// to time the lock screen's capture.
  Future<void> writeRestEnd(DateTime endsAt) =>
      _write('rest_end', '${endsAt.millisecondsSinceEpoch ~/ 1000}');

  /// Asks the host for [name] and waits for its answer.
  Future<void> request(String name) async {
    if (await _shot.exists()) await _shot.delete();
    await _write('ready', name);
    final waited = Stopwatch()..start();
    while (!await _answered(name)) {
      if (waited.elapsed > timeout) {
        throw TimeoutException('The host did not answer "$name"', timeout);
      }
      await Future<void>.delayed(poll);
    }
  }

  /// Tells the host the capture stopped, without waiting.
  Future<void> fail(Object error) =>
      _write('ready', 'error ${'$error'.replaceAll('\n', ' ')}');

  Future<bool> _answered(String name) async =>
      await _shot.exists() && (await _shot.readAsString()).trim() == name;

  Future<void> _write(String name, String text) async {
    await dir.create(recursive: true);
    final part = File('${dir.path}/$name.part');
    await part.writeAsString(text, flush: true);
    await part.rename('${dir.path}/$name');
  }
}
