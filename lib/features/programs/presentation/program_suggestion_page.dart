import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/exercise_row.dart';
import '../../../core/widgets/featured_card.dart';
import '../../../core/widgets/muscle_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_queries.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/body_model_cubit.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../exercises/presentation/widgets/exercise_thumbnail.dart';
import '../../profile/domain/obstacle.dart';
import '../../profile/presentation/profile_questions.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/catalogue_program.dart';
import '../domain/catalogue_queries.dart';
import '../domain/program.dart';
import '../domain/program_schedule.dart';
import '../domain/program_volume.dart';
import 'catalogue_detail_cubit.dart';
import 'catalogue_text.dart';
import 'premium_prompt.dart';
import 'program_catalogue_cubit.dart';
import 'program_text.dart';
import 'suggestion_flow_cubit.dart';
import 'training_days_sheet.dart';

/// After onboarding's questions ([SuggestionFlowCubit] orders the pages):
/// "plan being prepared" from the answers, then the ready-made program
/// that suits the user best, with its muscles, why and its first workout,
/// to continue with or pass for the catalogue. The first choice goes
/// through the [interlude] (the tour and the permissions), then
/// [beforeLeaving] (the app's onboarding paywall), unless the user has just
/// closed the paywall. Continuing asks the training days, saves a copy
/// among the user's programs, starts it and lands on Today; a premium one
/// a user without Premium continues through the paywall, and is saved once
/// subscribed, while closing the paywall passes it. With nothing to suggest
/// the interlude and the paywall lead to Today.
class ProgramSuggestionPage extends StatelessWidget {
  const ProgramSuggestionPage({
    super.key,
    required this.beforeLeaving,
    required this.interlude,
  });

  final Future<void> Function(BuildContext context) beforeLeaving;

  /// The pages between the choice and leaving, given the obstacle answered
  /// in onboarding (unknown after a restart); they call `done` at their
  /// end.
  final Widget Function(Obstacle? obstacle, VoidCallback done) interlude;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: sl<ProgramCatalogueCubit>()),
      BlocProvider(create: (_) => SuggestionFlowCubit()),
    ],
    child: RepositoryProvider.value(
      value: _Leave(beforeLeaving),
      child: _FlowView(
        interlude: (done) => interlude(sl<OnboardingObstacle>().value, done),
        premium: sl<PremiumPrompt>(),
      ),
    ),
  );
}

/// Goes on from the suggestion once [_beforeLeaving] is done, which
/// completes onboarding: with the suggested [programId] when it was saved.
class _Leave {
  const _Leave(this._beforeLeaving);

  final Future<void> Function(BuildContext context) _beforeLeaving;

  /// Without [paywall], [_beforeLeaving] is skipped: the user has just
  /// seen or closed the paywall.
  static Future<void> to(
    BuildContext context,
    String location, {
    String? programId,
    bool paywall = true,
  }) async {
    unawaited(
      context.read<Analytics>().onboardingComplete(programId: programId),
    );
    if (paywall) await paywallFirst(context);
    if (context.mounted) context.go(location);
  }

  static Future<void> paywallFirst(BuildContext context) =>
      context.read<_Leave>()._beforeLeaving(context);
}

class _FlowView extends StatefulWidget {
  const _FlowView({required this.interlude, required this.premium});

  final Widget Function(VoidCallback done) interlude;
  final PremiumPrompt premium;

  @override
  State<_FlowView> createState() => _FlowViewState();
}

class _FlowViewState extends State<_FlowView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _decide(context.read<ProgramCatalogueCubit>().state),
    );
  }

  void _decide(ProgramCatalogueState state) {
    if (!mounted) return;
    final flow = context.read<SuggestionFlowCubit>();
    switch (state.status) {
      case ProgramCatalogueStatus.loading:
        return;
      case ProgramCatalogueStatus.offline || ProgramCatalogueStatus.failure:
        return flow.suggested(null);
      case ProgramCatalogueStatus.ready:
    }
    // Recommendations would not yet be judged by the equipment.
    if (state.programs.isNotEmpty && state.profile.equipment == null) return;
    flow.suggested(state.recommended.firstOrNull);
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<ProgramCatalogueCubit, ProgramCatalogueState>(
        listener: (context, state) => _decide(state),
        // "Plan being prepared" stays in place, so it runs once, whenever
        // the suggestion arrives; it ends only once that is known.
        child: BlocBuilder<SuggestionFlowCubit, SuggestionFlowState>(
          buildWhen: (previous, current) =>
              (previous.phase == SuggestionPhase.preparing) !=
              (current.phase == SuggestionPhase.preparing),
          builder: (context, flow) => switch (flow) {
            SuggestionFlowState(phase: SuggestionPhase.preparing) =>
              const _Preparing(),
            SuggestionFlowState(suggestion: null) => _Phases(
              interlude: widget.interlude,
            ),
            SuggestionFlowState(:final suggestion?) => BlocProvider(
              create: (_) => sl<CatalogueDetailCubit>(
                param1: suggestion.program.id,
                param2: Localizations.localeOf(context).languageCode,
              ),
              child: _Phases(
                interlude: widget.interlude,
                suggestion: suggestion,
                premium: widget.premium,
              ),
            ),
          },
        ),
      );
}

/// The page of the flow's phase, and what leaving does.
class _Phases extends StatefulWidget {
  const _Phases({required this.interlude, this.suggestion, this.premium});

  final Widget Function(VoidCallback done) interlude;

  /// With it, a [CatalogueDetailCubit] of its program is above.
  final Recommendation? suggestion;
  final PremiumPrompt? premium;

  @override
  State<_Phases> createState() => _PhasesState();
}

class _PhasesState extends State<_Phases> {
  bool _planLogged = false;

  SuggestionFlowCubit get _flow => context.read<SuggestionFlowCubit>();

  void _leave(SuggestionFlowState state) {
    switch (state.exit) {
      case SuggestionExit.nothing:
        unawaited(_Leave.to(context, Routes.today));
      case SuggestionExit.others:
        unawaited(_Leave.to(context, Routes.catalogue));
      case SuggestionExit.start:
        unawaited(_continue());
      case null:
    }
  }

  /// The suggested program, as the plan's Continue would take it now.
  Future<void> _continue() async {
    final cubit = context.read<CatalogueDetailCubit>();
    final state = cubit.state;
    // The user's copy opens rather than another one.
    if (cubit.existingCopyId case final id?) {
      return _Leave.to(
        context,
        Routes.program(id, onboarding: true),
        programId: widget.suggestion!.program.id,
      );
    }
    switch (state.status) {
      case CatalogueDetailStatus.locked:
        return _unlock();
      case CatalogueDetailStatus.ready when state.useStatus != UseStatus.ready:
        return _flow.stay();
      case CatalogueDetailStatus.loading || CatalogueDetailStatus.notFound:
        return _flow.stay();
      case CatalogueDetailStatus.ready ||
          CatalogueDetailStatus.unlocking ||
          CatalogueDetailStatus.offline ||
          CatalogueDetailStatus.failure:
        await _Leave.paywallFirst(context);
        if (mounted) await _start();
    }
  }

  /// The paywall for a locked program: subscribed, it saves once it
  /// unlocks; closed, the suggestion is passed.
  Future<void> _unlock() async {
    final unlocked = await widget.premium!.show(context);
    if (!mounted) return;
    if (!unlocked) return _Leave.to(context, Routes.today, paywall: false);
    // Premium was just bought: no limit applies.
    await _start(bought: true);
  }

  /// Asks which weekdays the program is trained on, then starts the copy
  /// it makes, so onboarding's last step leaves an active program as it
  /// promised. With the days not loaded yet (a program just bought waits
  /// for the server to unlock it) there is nothing to name in the sheet:
  /// the copy is kept unstarted and its page starts it. Reads the days
  /// again where they stopped coming.
  Future<void> _start({bool bought = false}) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CatalogueDetailCubit>();
    // Past the limit the suggestion stays until Premium is bought.
    if (!bought &&
        (!await cubit.requireProgramSlot(
              () => widget.premium!.showProgramLimit(context),
            ) ||
            !mounted)) {
      return _flow.stay();
    }
    final days = cubit.state.days;
    if (days.isEmpty) return cubit.copyOnceReady(CopyIntent.keep);
    final schedule = await showTrainingDays(
      context,
      dayNames: [
        for (final (index, day) in days.indexed) l10n.dayName(day, index),
      ],
      initial: ProgramSchedule.suggestedSchedule(days.length),
      confirmLabel: l10n.programStart,
    );
    if (!mounted) return;
    if (schedule == null) return _flow.stay();
    cubit.copyOnceReady(CopyIntent.start, schedule: schedule);
  }

  void _onCopy(CatalogueDetailState state) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<CatalogueDetailCubit>();
    final programId = widget.suggestion!.program.id;
    switch (state.copyStatus) {
      case CopyStatus.copied:
        cubit.copyHandled();
        unawaited(
          _Leave.to(
            context,
            state.copyIntent == CopyIntent.start
                ? Routes.today
                : Routes.program(
                    state.copyId!,
                    created: true,
                    onboarding: true,
                  ),
            programId: programId,
            paywall: false,
          ),
        );
      case CopyStatus.failed:
        cubit.copyHandled();
        _flow.stay();
        showForgeSnackbar(
          context,
          message: switch (state.copyFailure) {
            NetworkFailure() => l10n.errorNetwork,
            // Bought, but the server has not unlocked it yet.
            PermissionFailure() => l10n.suggestionUnlockLate,
            _ => l10n.catalogueCopyFailed,
          },
          error: true,
        );
      case CopyStatus.startFailed:
        cubit.copyHandled();
        _flow.stay();
        showForgeSnackbar(
          context,
          message: l10n.catalogueStartFailed,
          error: true,
        );
      case CopyStatus.idle || CopyStatus.copying:
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = widget.suggestion;
    final view = BlocConsumer<SuggestionFlowCubit, SuggestionFlowState>(
      listenWhen: (previous, current) =>
          previous.phase != current.phase &&
          current.phase == SuggestionPhase.leaving,
      listener: (_, state) => _leave(state),
      buildWhen: (previous, current) => previous.phase != current.phase,
      builder: (context, state) {
        switch (state.phase) {
          case SuggestionPhase.interlude:
            return widget.interlude(_flow.interludeDone);
          // Shown only past "plan being prepared".
          case SuggestionPhase.preparing ||
              SuggestionPhase.plan ||
              SuggestionPhase.leaving:
            if (suggestion == null) {
              return const Scaffold(body: LoadingView());
            }
            if (!_planLogged) {
              _planLogged = true;
              unawaited(
                context.read<Analytics>().onboardingStep(
                  OnboardingStep.program,
                ),
              );
            }
            return _Plan(suggestion);
        }
      },
    );
    if (suggestion == null) return view;
    return BlocListener<CatalogueDetailCubit, CatalogueDetailState>(
      listenWhen: (previous, current) =>
          previous.copyStatus != current.copyStatus,
      listener: (_, state) => _onCopy(state),
      child: view,
    );
  }
}

/// "Plan being prepared": the answers ticked one by one, then the choice
/// of the program, for [duration].
class _Preparing extends StatelessWidget {
  const _Preparing();

  static const duration = Duration(seconds: 3);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = context.select(
      (ProgramCatalogueCubit cubit) => cubit.state.profile,
    );
    final exercises = context.select(
      (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
        CatalogueReady(:final exercises) => exercises,
        _ => null,
      },
    );
    final TrainingProfile(:goal, :level, :daysPerWeek, :equipment) = profile;
    final equipmentName = switch (equipment) {
      null => null,
      final owned => switch (EquipmentProfile.matching(owned)) {
        final preset? => l10n.presetName(preset),
        null => l10n.profileEquipmentCustom,
      },
    };
    return Scaffold(
      body: SafeArea(
        child: ProgressChecklist(
          title: l10n.planPreparingTitle,
          items: [
            if (goal != null) l10n.planPreparingGoal(l10n.goalName(goal)),
            if (daysPerWeek != null && level != null)
              l10n.planPreparingDays(daysPerWeek, l10n.levelName(level)),
            if (equipmentName != null)
              exercises == null || equipment == null
                  ? equipmentName
                  : l10n.planPreparingEquipment(
                      equipmentName,
                      doableExercises(exercises, equipment).length,
                    ),
            l10n.planPreparingChoosing,
          ],
          duration: duration,
          onDone: context.read<SuggestionFlowCubit>().prepared,
        ),
      ),
    );
  }
}

/// The plan: the suggested program's card, its muscles, why it fits and
/// its first workout, with Continue with this plan and See other programs
/// fixed at the bottom.
class _Plan extends StatelessWidget {
  const _Plan(this.suggestion);

  final Recommendation suggestion;

  /// The first workout's exercises listed before "+ N more".
  static const _firstShown = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = ForgeStyle.of(context).colors;
    final program = suggestion.program;
    final language = Localizations.localeOf(context).languageCode;
    final profile = context.select(
      (ProgramCatalogueCubit cubit) => cubit.state.profile,
    );
    final leaving = context.select(
      (SuggestionFlowCubit cubit) =>
          cubit.state.phase == SuggestionPhase.leaving,
    );
    final flow = context.read<SuggestionFlowCubit>();
    return BlocBuilder<CatalogueDetailCubit, CatalogueDetailState>(
      builder: (context, state) {
        final locked = state.status == CatalogueDetailStatus.locked;
        final busy =
            state.queuedCopy != null ||
            state.copyStatus == CopyStatus.copying ||
            (state.status == CatalogueDetailStatus.ready &&
                state.useStatus == UseStatus.waiting);
        final enabled = switch (state.status) {
          CatalogueDetailStatus.ready => state.useStatus == UseStatus.ready,
          CatalogueDetailStatus.locked ||
          CatalogueDetailStatus.unlocking ||
          CatalogueDetailStatus.offline ||
          CatalogueDetailStatus.failure => true,
          CatalogueDetailStatus.loading ||
          CatalogueDetailStatus.notFound => false,
        };
        final days = state.status == CatalogueDetailStatus.ready
            ? state.days
            : null;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Gap.md, 40, Gap.md, Gap.md),
              children: [
                Text(
                  l10n.suggestionTitle,
                  style: ForgeStyle.of(context).heading,
                ),
                const SizedBox(height: 10),
                FeaturedCard(
                  form: FeaturedCardForm.outline,
                  eyebrow: program.premium
                      ? l10n.catalogueRecommended
                      : l10n.suggestionEyebrow,
                  title: program.text(language).name,
                  premiumTag: locked ? l10n.cataloguePremium : null,
                  line: FeaturedLine(
                    l10n.catalogueRowFacts(program),
                    data: switch (program.minutes) {
                      null => null,
                      final minutes when minutes.min == minutes.max =>
                        l10n.programEstimate(minutes.min),
                      final minutes => l10n.catalogueMinutesSpan(
                        minutes.min,
                        minutes.max,
                      ),
                    },
                  ),
                  rows: _dayRows(l10n, program, state),
                ),
                if (days != null && days.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _Muscles(program.copy(days, language)),
                ],
                const SizedBox(height: 10),
                SectionCard.plain(
                  title: l10n.suggestionWhy,
                  child: Text(
                    l10n.suggestionReason(
                      profile,
                      suggestion.reasons,
                      program.text(language).summary,
                    ),
                    style: text.bodyMedium,
                  ),
                ),
                if (days != null && days.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _FirstWorkout(days.first, shown: _firstShown),
                ],
              ],
            ),
          ),
          // In the bar, so a snackbar shows above it rather than over it.
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(top: BorderSide(color: colors.line)),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, 12, Gap.md, Gap.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Gap.sm,
                  children: [
                    ForgeButton(
                      label: l10n.planContinue,
                      size: ForgeButtonSize.large,
                      loading: busy,
                      onPressed: leaving || busy || !enabled
                          ? null
                          : () => flow.choose(SuggestionExit.start),
                    ),
                    ForgeButton(
                      label: l10n.suggestionSeeOthers,
                      onPressed: leaving
                          ? null
                          : () => flow.choose(SuggestionExit.others),
                      variant: ForgeButtonVariant.text,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Each day on the weekday it starts on, its name and exercise count:
  /// from the days once read, else from the card's list.
  List<Widget> _dayRows(
    AppLocalizations l10n,
    CatalogueProgram program,
    CatalogueDetailState state,
  ) {
    final days = state.status == CatalogueDetailStatus.ready
        ? [
            for (final (index, day) in state.days.indexed)
              (l10n.dayName(day, index), day.items.length),
          ]
        : [
            for (final (index, day) in (program.dayList ?? []).indexed)
              (
                day.name.trim().isEmpty
                    ? l10n.programDayDefault(index + 1)
                    : day.name.trim(),
                day.exercises,
              ),
          ];
    final weekdays = ProgramSchedule.suggestedWeekdays(days.length);
    return [
      for (final (index, (name, exercises)) in days.indexed)
        ListRow(
          leading: ForgeTag(l10n.weekdayShort(weekdays[index])),
          title: '$name · ${l10n.programExerciseCount(exercises)}',
        ),
    ];
  }
}

/// The muscles a week of [program] trains on the body model, main and
/// assisting apart, front and back.
class _Muscles extends StatefulWidget {
  const _Muscles(this.program);

  final Program program;

  @override
  State<_Muscles> createState() => _MusclesState();
}

class _MusclesState extends State<_Muscles> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<BodyModelCubit>().load());
  }

  @override
  Widget build(BuildContext context) {
    final program = widget.program;
    final l10n = AppLocalizations.of(context);
    final catalogue = context.select(
      (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
        CatalogueReady(:final exercises) => exercises,
        _ => null,
      },
    );
    if (catalogue == null) return const SizedBox.shrink();
    final muscles = workedMuscles(
      programVolume(program, {
        for (final exercise in catalogue) exercise.id: exercise,
      }),
    );
    final title = l10n.planMuscles;
    return switch (context.watch<BodyModelCubit>().state) {
      BodyModelLoading() => MuscleModelPair.loading(
        title: title,
        main: muscles.main,
        secondary: muscles.secondary,
      ),
      BodyModelFailed() => MuscleModelPair.failed(
        title: title,
        main: muscles.main,
        secondary: muscles.secondary,
        onRetry: context.read<BodyModelCubit>().load,
      ),
      BodyModelReady(:final model) => MuscleModelPair(
        model: model,
        title: title,
        main: muscles.main,
        secondary: muscles.secondary,
      ),
    };
  }
}

/// The program's first [day]: its first [shown] exercises with their
/// pictures and sets, each opening its page, and how many more follow.
class _FirstWorkout extends StatelessWidget {
  const _FirstWorkout(this.day, {required this.shown});

  final ProgramDay day;
  final int shown;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = ForgeStyle.of(context).colors;
    final unit = context.select(
      (SettingsCubit cubit) => cubit.state.settings.weightUnit,
    );
    final exercises = context.select(
      (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
        CatalogueReady(:final exercises) => {
          for (final exercise in exercises) exercise.id: exercise,
        },
        _ => const <String, Exercise>{},
      },
    );
    final items = [
      for (final item in day.items)
        if (exercises[item.exerciseId] case final exercise?) (item, exercise),
    ];
    final more = day.items.length - shown;
    return SectionCard.plain(
      title: l10n.planFirstWorkout(l10n.dayName(day, 0)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (item, exercise) in items.take(shown))
            ExerciseRow(
              name: exercise.localized(context).name,
              detail: l10n.itemSummary(item, unit),
              thumbnail: ExerciseThumbnail(exercise),
              onTap: () => context.push(Routes.suggestedExercise(exercise.id)),
            ),
          if (more > 0)
            Padding(
              padding: const EdgeInsets.only(top: Gap.sm),
              child: Text(
                l10n.planMoreExercises(more),
                style: text.bodyMedium!.copyWith(color: colors.inkMuted),
              ),
            ),
        ],
      ),
    );
  }
}
