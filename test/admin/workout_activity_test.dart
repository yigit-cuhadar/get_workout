import 'package:flutter_test/flutter_test.dart';
import 'package:forge_admin/forge_admin.dart';
import 'package:get_workout/admin/workout_activity.dart';

void main() {
  const activity = WorkoutActivity();
  final lastWorkout = DateTime.utc(2026, 11, 20, 18);
  final shown = userDateLabel(lastWorkout);

  test('the list column reads an adminListUsers row', () {
    final row = <Object?, Object?>{
      'uid': 'u1',
      'email': 'u1@example.com',
      'guest': false,
      'premium': false,
      'signedUpMillis': 1,
      'lastWorkoutMillis': lastWorkout.millisecondsSinceEpoch,
      'platform': 'ios',
    };
    expect(activity.columnLabel, 'Last workout');
    expect(activity.columnValue(row), shown);
    expect(activity.columnValue({...row, 'lastWorkoutMillis': null}), '—');
  });

  test("the facts read adminGetUser's activity", () {
    final facts = activity.facts({
      'workouts': 4,
      'lastWorkoutMillis': lastWorkout.millisecondsSinceEpoch,
      'activeProgram': 'PPL',
    });
    expect(facts, [
      ('Last workout', shown),
      ('Workouts', '4'),
      ('Active program', 'PPL'),
    ]);
  });

  test('an empty activity reads as none', () {
    expect(activity.facts(const {}), [
      ('Last workout', '—'),
      ('Workouts', '0'),
      ('Active program', '—'),
    ]);
  });

  test('dates from the server\'s "never" on read as none', () {
    const never = 253402214400000; // 9999-12-31
    expect(activity.columnValue({'lastWorkoutMillis': never}), '—');
    final justBefore = DateTime.utc(9998, 12, 31);
    expect(
      activity.columnValue({
        'lastWorkoutMillis': justBefore.millisecondsSinceEpoch,
      }),
      userDateLabel(justBefore),
    );
  });

  test('the delete sentence names the user and their data', () {
    expect(
      activity.deletes('u1@example.com'),
      'This deletes u1@example.com and all of their data: workouts, '
      'programs, body entries, progress photos and messages.',
    );
  });
}
