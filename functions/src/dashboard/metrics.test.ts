import assert from "node:assert/strict";
import { describe, test } from "node:test";

import { DayRange, Funnel, Warehouse } from "forge_functions";

import { EventCounts, sql, workoutMetrics } from "./metrics";

const key = ({ from, to }: DayRange) => `${from}..${to}`;

const counts = (workouts: number): EventCounts => ({
  workoutsCompleted: workouts,
  programStarts: 3,
  customExercisesCreated: 1,
  weightsLogged: 2,
  notificationsOpened: 4,
});

const week = { from: "2026-11-14", to: "2026-11-20" };
const weekBefore = { from: "2026-11-07", to: "2026-11-13" };

/** Answers each query from rows keyed by query and range. */
function fakeWarehouse(rows: Record<string, unknown[]>) {
  const warehouse: Warehouse = {
    async rows<T>(
      range: DayRange,
      build: (events: string, inRange: string) => string,
    ) {
      const query = build("events", "in range");
      const name = query.includes("program_id") ? "top" : "counts";
      return (rows[`${name} ${key(range)}`] ?? []) as T[];
    },
  };
  return warehouse;
}

const funnel: Funnel = { installed: 0, trialStarted: 0, paid: 0 };

describe("workoutMetrics", () => {
  const warehouse = fakeWarehouse({
    [`counts ${key(week)}`]: [counts(30)],
    [`counts ${key(weekBefore)}`]: [counts(12)],
    [`top ${key(week)}`]: [{ id: "ppl", starts: 3 }],
  });
  const metrics = workoutMetrics(warehouse);

  test("measures a range's event counts", async () => {
    assert.deepEqual(await metrics.measure(week), counts(30));
  });

  test("the workouts tile against the range before, and usage", async () => {
    const report = await metrics.report(
      week,
      { active: 20, funnel, app: counts(30) },
      { active: 10, funnel, app: counts(12) },
    );
    assert.deepEqual(report.tiles, {
      workoutsCompleted: { value: 30, previous: 12 },
    });
    assert.deepEqual(report.sections, {
      usage: {
        programStarts: 3,
        workoutsPerActiveUser: 1.5,
        customExercisesCreated: 1,
        weightsLogged: 2,
        notificationsOpened: 4,
        topProgram: { id: "ppl", starts: 3 },
      },
    });
  });

  test("no users, no range before and no program give nulls", async () => {
    const report = await metrics.report(
      weekBefore,
      { active: 0, funnel, app: counts(0) },
      null,
    );
    assert.deepEqual(report.tiles.workoutsCompleted, {
      value: 0,
      previous: null,
    });
    const usage = report.sections.usage as {
      workoutsPerActiveUser: number | null;
      topProgram: unknown;
    };
    assert.equal(usage.workoutsPerActiveUser, null);
    assert.equal(usage.topProgram, null);
  });
});

describe("sql", () => {
  test("queries the events table within the range", () => {
    for (const query of [sql.eventCounts, sql.topProgram]) {
      const text = query("`p.a.events_*`", "IN_RANGE");
      assert.ok(text.includes("FROM `p.a.events_*`"));
      assert.ok(text.includes("WHERE IN_RANGE"));
    }
  });
});
