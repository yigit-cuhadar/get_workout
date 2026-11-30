import 'package:forge_admin/forge_admin.dart';

/// The Dashboard's workout numbers as `workoutMetrics`
/// (`functions/src/dashboard/metrics.ts`) adds them to every report: the
/// workouts tile and the Usage section.
class WorkoutMetrics implements DashboardMetrics {
  const WorkoutMetrics();

  @override
  List<DashboardTile> get tiles => const [
    DashboardTile('workoutsCompleted', 'Workouts completed'),
  ];

  @override
  List<FactSection> sections(Map<Object?, Object?> report) {
    final usage = _map(report['usage']);
    final top = _map(usage['topProgram']);
    return [
      FactSection('Usage', [
        ('Program starts', countLabel(_count(usage['programStarts']))),
        (
          'Workouts per active user',
          _number(usage['workoutsPerActiveUser'])?.toStringAsFixed(1) ??
              unknownLabel,
        ),
        (
          'Custom exercises created',
          countLabel(_count(usage['customExercisesCreated'])),
        ),
        ('Weights logged', countLabel(_count(usage['weightsLogged']))),
        (
          'Notifications opened',
          countLabel(_count(usage['notificationsOpened'])),
        ),
        (
          'Most started program',
          switch (top['id']) {
            final String id =>
              '$id · ${countLabel(_count(top['starts']))} starts',
            _ => 'None',
          },
        ),
      ]),
    ];
  }

  static Map<Object?, Object?> _map(Object? value) =>
      value is Map ? value : const {};

  static double? _number(Object? value) =>
      value is num && value.isFinite ? value.toDouble() : null;

  static int? _count(Object? value) =>
      value is num && value.isFinite ? value.round() : null;
}
