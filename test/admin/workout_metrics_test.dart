import 'package:flutter_test/flutter_test.dart';
import 'package:forge_admin/forge_admin.dart';
import 'package:get_workout/admin/workout_metrics.dart';

void main() {
  const metrics = WorkoutMetrics();

  test('adds the workouts tile as a count', () {
    expect(
      [for (final tile in metrics.tiles) (tile.name, tile.kind)],
      [('workoutsCompleted', TileKind.count)],
    );
  });

  test('reads the usage section as workoutMetrics writes it', () {
    expect(
      metrics.sections({
        'usage': {
          'programStarts': 6,
          'workoutsPerActiveUser': 1.5,
          'customExercisesCreated': 2,
          'weightsLogged': 1200,
          'notificationsOpened': 4,
          'topProgram': {'id': 'ppl_beginner', 'starts': 3},
        },
      }),
      const [
        FactSection('Usage', [
          ('Program starts', '6'),
          ('Workouts per active user', '1.5'),
          ('Custom exercises created', '2'),
          ('Weights logged', '1,200'),
          ('Notifications opened', '4'),
          ('Most started program', 'ppl_beginner · 3 starts'),
        ]),
      ],
    );
  });

  test('reads a missing or odd field as unknown', () {
    expect(
      metrics.sections({
        'usage': {'programStarts': '6', 'topProgram': null},
      }),
      const [
        FactSection('Usage', [
          ('Program starts', '—'),
          ('Workouts per active user', '—'),
          ('Custom exercises created', '—'),
          ('Weights logged', '—'),
          ('Notifications opened', '—'),
          ('Most started program', 'None'),
        ]),
      ],
    );
  });
}
