import { ReportMetrics, Warehouse, share } from "forge_functions";

/** How often the counted events fired in a range. */
export interface EventCounts {
  workoutsCompleted: number;
  programStarts: number;
  customExercisesCreated: number;
  weightsLogged: number;
  notificationsOpened: number;
}

/** The ready-made program started most often. */
export interface TopProgram {
  id: string;
  starts: number;
}

const param = (key: string) =>
  `(SELECT value.string_value FROM UNNEST(event_params) WHERE key = '${key}')`;

/** The SQL of the app's report queries; `@` names are query parameters. */
export const sql = {
  eventCounts: (events: string, inRange: string) => `
      SELECT
        COUNTIF(event_name = 'workout_complete') AS workoutsCompleted,
        COUNTIF(event_name = 'program_start') AS programStarts,
        COUNTIF(event_name = 'custom_exercise_create') AS customExercisesCreated,
        COUNTIF(event_name = 'weight_log') AS weightsLogged,
        COUNTIF(event_name = 'notification_tap') AS notificationsOpened
      FROM ${events}
      WHERE ${inRange}`,
  topProgram: (events: string, inRange: string) => `
      SELECT ${param("program_id")} AS id, COUNT(*) AS starts
      FROM ${events}
      WHERE ${inRange} AND event_name = 'program_start'
      GROUP BY id
      HAVING id IS NOT NULL
      ORDER BY starts DESC, id
      LIMIT 1`,
};

/**
 * The Dashboard's workout numbers: the workouts tile against the range
 * before, and the usage section.
 */
export const workoutMetrics = (
  warehouse: Warehouse,
): ReportMetrics<EventCounts> => ({
  async measure(range) {
    const [row] = await warehouse.rows<EventCounts>(range, sql.eventCounts);
    return row;
  },
  async report(range, now, before) {
    const [topProgram] = await warehouse.rows<TopProgram>(
      range,
      sql.topProgram,
    );
    return {
      tiles: {
        workoutsCompleted: {
          value: now.app.workoutsCompleted,
          previous: before === null ? null : before.app.workoutsCompleted,
        },
      },
      sections: {
        usage: {
          programStarts: now.app.programStarts,
          workoutsPerActiveUser: share(now.app.workoutsCompleted, now.active),
          customExercisesCreated: now.app.customExercisesCreated,
          weightsLogged: now.app.weightsLogged,
          notificationsOpened: now.app.notificationsOpened,
          topProgram: topProgram ?? null,
        },
      },
    };
  },
});
