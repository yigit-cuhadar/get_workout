import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:get_workout/features/recovery/presentation/recovery_cubit.dart';
import 'package:get_workout/features/recovery/recovery_module.dart';
import 'package:get_workout/features/workout/domain/workout_repository.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/workout_module.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockWorkoutRepository extends Mock implements WorkoutRepository {}

class MockActiveWorkoutCubit extends MockCubit<ActiveWorkoutState>
    implements ActiveWorkoutCubit {}

void main() {
  test('the cubit resolves from the real module registrations', () async {
    final sl = GetIt.asNewInstance();
    addTearDown(sl.reset);
    final auth = MockAuthRepository();
    when(auth.watchUser).thenAnswer((_) => const Stream.empty());
    final active = MockActiveWorkoutCubit();
    when(() => active.state)
        .thenReturn(const ActiveWorkoutState(status: WorkoutStatus.none));
    // Only what reaches Firebase, or belongs to modules not under test, is
    // replaced; the use cases come from the real WorkoutModule.
    const WorkoutModule().register(sl);
    const RecoveryModule().register(sl);
    sl
      ..allowReassignment = true
      ..registerFactory(() => WatchAuthUser(auth))
      ..registerSingleton<WorkoutRepository>(MockWorkoutRepository())
      ..registerSingleton<ActiveWorkoutCubit>(active);

    final cubit = sl<RecoveryCubit>();
    await cubit.close();
    expect(cubit.state.status, RecoveryStatus.loading);
  });
}
