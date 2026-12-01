import 'dart:io';
import 'dart:typed_data';

import '../../profile/domain/user_profile.dart';

/// The thumbnails' PNG files, one per exercise: `<id>.<sex>.<key>.png`.
/// Writing one removes the others of the same exercise, so a changed recipe
/// or body leaves no old file behind.
class ThumbnailCache {
  const ThumbnailCache(this._directory);

  final Future<Directory> Function() _directory;

  static String fileName(String exerciseId, Sex sex, String key) =>
      '$exerciseId.${sex.code}.$key.png';

  /// The stored picture, or null when there is none or it cannot be read.
  Future<Uint8List?> read(String exerciseId, Sex sex, String key) async {
    final file = File(
      '${(await _directory()).path}/${fileName(exerciseId, sex, key)}',
    );
    try {
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  Future<void> write(
    String exerciseId,
    Sex sex,
    String key,
    Uint8List bytes,
  ) async {
    final directory = await _directory();
    await directory.create(recursive: true);
    final name = fileName(exerciseId, sex, key);
    // Renamed into place, so a reader never sees half a file.
    final partial = File('${directory.path}/$name.part');
    await partial.writeAsBytes(bytes, flush: true);
    await partial.rename('${directory.path}/$name');
    await for (final entry in directory.list()) {
      final other = entry.uri.pathSegments.last;
      if (entry is File && other != name && other.startsWith('$exerciseId.')) {
        await entry.delete();
      }
    }
  }
}
