import 'package:cloud_functions/cloud_functions.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_it/get_it.dart';
import 'package:forge_admin/forge_admin.dart';

import '../../app/functions_region.dart';
import 'data/callable_generator_rules_repository.dart';
import 'domain/generator_rules_repository.dart';
import 'domain/generator_rules_usecases.dart';
import 'presentation/generator_rules_cubit.dart';
import 'presentation/generator_simulator_cubit.dart';

/// Registers the panel's Generator page. Needs the access module's
/// `CheckAdminAccess` and the exercise module's `WatchExerciseRecords`.
class GeneratorAdminModule implements FeatureModule {
  const GeneratorAdminModule();

  @override
  void register(GetIt sl) {
    sl
      ..registerLazySingleton<GeneratorRulesRepository>(
        () => CallableGeneratorRulesRepository(
          FirebaseFunctions.instanceFor(region: functionsRegion),
        ),
      )
      ..registerLazySingleton<UnloadGuard>(platformUnloadGuard)
      ..registerFactory(() => LoadGeneratorRules(sl()))
      ..registerFactory(() => CheckGeneratorRules(sl()))
      ..registerFactory(() => PublishGeneratorRules(sl()))
      ..registerFactory(() => LoadGeneratorRulesHistory(sl()))
      ..registerFactory(() => SimulateGenerator(sl()))
      ..registerFactory(
        () => GeneratorRulesCubit(
          loadGeneratorRules: sl(),
          checkGeneratorRules: sl(),
          publishGeneratorRules: sl(),
          loadGeneratorRulesHistory: sl(),
          checkAdminAccess: sl(),
        ),
      )
      ..registerFactory(
        () => GeneratorSimulatorCubit(
          simulateGenerator: sl(),
          watchExerciseRecords: sl(),
        ),
      );
  }
}
