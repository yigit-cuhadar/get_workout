import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/core/set_changes.dart';

void main() {
  test('only what the picker changed is changed', () {
    expect(
      // 3 arrived while the picker was open; 1 was unticked, 4 ticked.
      {1, 2, 3}.withChanges(opened: {1, 2}, picked: {2, 4}),
      {2, 3, 4},
    );
  });
}
