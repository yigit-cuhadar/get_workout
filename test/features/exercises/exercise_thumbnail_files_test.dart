import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Approved recipes the pinned solver cannot solve yet (`rel must name a
/// trunk bone: clavicle_L`): no picture is drawn, so their rows keep the
/// dumbbell until the recipe is fixed and the tool run again.
const _unsolvable = {'ex_forward_sled_drag'};

void main() {
  test('every live exercise with an approved recipe has both pictures', () {
    final live = {
      for (final file in Directory('content/exercises').listSync())
        if (file.path.endsWith('.json'))
          for (final exercise in jsonDecode(
            File(file.path).readAsStringSync(),
          ) as List<Object?>)
            if ((exercise! as Map<String, Object?>)['status'] == 'live')
              (exercise as Map<String, Object?>)['id']! as String,
    };
    final approved = {
      for (final file in Directory('content/animations').listSync())
        if (file.uri.pathSegments.last.startsWith('ex_') &&
            (jsonDecode(File(file.path).readAsStringSync())
                    as Map<String, Object?>)['status'] ==
                'approved')
          file.uri.pathSegments.last.replaceFirst('.json', ''),
    };
    final missing = [
      for (final id in live.intersection(approved).difference(_unsolvable))
        for (final sex in ['male', 'female'])
          if (!File('assets/exercise_thumbnails/$id.$sex.png').existsSync())
            '$id.$sex',
    ];

    expect(approved.intersection(live), isNotEmpty);
    expect(
      missing,
      isEmpty,
      reason:
          'run tool/thumbnails/render_thumbnails_test.dart (see its header)',
    );
  });
}
