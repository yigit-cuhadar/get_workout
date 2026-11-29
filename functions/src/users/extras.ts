import { Timestamp, getFirestore } from "firebase-admin/firestore";
import { UserExtras } from "forge_functions";

const timestampMillis = (value: unknown): number | null =>
  value instanceof Timestamp ? value.toMillis() : null;

/**
 * The Users pages' workout fields: each row's `lastWorkoutMillis`, and a
 * user's `activity` (workouts, the latest, the active program's name).
 */
export const workoutExtras = (): UserExtras => {
  const db = getFirestore();
  const lastWorkout = async (uid: string) => {
    const latest = await db
      .collection(`users/${uid}/workouts`)
      .orderBy("finishedAt", "desc")
      .limit(1)
      .get();
    return timestampMillis(latest.docs[0]?.get("finishedAt"));
  };
  return {
    async rows(uids) {
      const last = await Promise.all(uids.map(lastWorkout));
      return new Map(
        uids.map((uid, i) => [uid, { lastWorkoutMillis: last[i] }]),
      );
    },
    async detail(uid) {
      const user = db.collection("users").doc(uid);
      const [count, lastWorkoutMillis, profile] = await Promise.all([
        user.collection("workouts").count().get(),
        lastWorkout(uid),
        user.get(),
      ]);
      const programId = profile.get("activeProgram.programId");
      const program =
        typeof programId === "string"
          ? await user.collection("programs").doc(programId).get()
          : null;
      return {
        activity: {
          workouts: count.data().count,
          lastWorkoutMillis,
          activeProgram: program?.get("name") ?? null,
        },
      };
    },
  };
};
