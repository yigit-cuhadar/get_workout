import 'package:forge_admin/forge_admin.dart';

/// A user's activity as GetWorkout's `adminListUsers` and `adminGetUser`
/// (`functions/src/users/extras.ts`) pass it: workouts and the active program.
class WorkoutActivity implements UserActivity {
  const WorkoutActivity();

  @override
  String get columnLabel => 'Last workout';

  @override
  String columnValue(Map<Object?, Object?> data) =>
      userDateLabel(_date(data['lastWorkoutMillis']));

  @override
  List<(String, String)> facts(Map<Object?, Object?> activity) => [
    ('Last workout', columnValue(activity)),
    ('Workouts', '${(activity['workouts'] as num? ?? 0).toInt()}'),
    (
      'Active program',
      switch (activity['activeProgram']) {
        final String program => program,
        _ => '—',
      },
    ),
  ];

  @override
  String deletes(String who) =>
      'This deletes $who and all of their data: workouts, programs, body '
      'entries, progress photos and messages.';

  /// The server's "never" (9999-12-31) and anything later.
  static final _never = DateTime.utc(9999);

  /// Milliseconds as a date; none from [_never] on.
  static DateTime? _date(Object? millis) {
    if (millis is! num) return null;
    final date = DateTime.fromMillisecondsSinceEpoch(
      millis.toInt(),
      isUtc: true,
    );
    return date.isBefore(_never) ? date : null;
  }
}
