import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/exercise_row.dart';
import '../../../core/widgets/stage_samples.dart';
import '../../../core/widgets/muscle_model.dart';
import '../../../app/theme.dart';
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
import '../../settings/presentation/first_weekday.dart';
import '../domain/calendar_date.dart';
import '../domain/catalogue_queries.dart';
import '../domain/plan_header.dart';
import '../domain/program.dart';
import '../domain/program_schedule.dart';
import '../domain/program_volume.dart';
import 'catalogue_detail_cubit.dart';
import 'plan_answers.dart';
import 'premium_prompt.dart';
import 'program_catalogue_cubit.dart';
import 'program_text.dart';
import 'suggestion_flow_cubit.dart';
import 'training_days_sheet.dart';
import '../../settings/presentation/app_language.dart';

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
/// completes onboarding the way it was left ([OnboardingExit]): with the
/// suggested [programId] when it was saved.
class _Leave {
  const _Leave(this._beforeLeaving);

  final Future<void> Function(BuildContext context) _beforeLeaving;

  /// Without [paywall], [_beforeLeaving] is skipped: the user has just
  /// seen or closed the paywall.
  static Future<void> to(
    BuildContext context,
    String location,
    OnboardingExit exit, {
    String? programId,
    bool paywall = true,
  }) async {
    unawaited(
      context.read<Analytics>().onboardingComplete(exit, programId: programId),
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

  /// Keeps "plan being prepared" running when the suggestion's cubit
  /// comes in above it.
  final _page = GlobalKey();

  @override
  Widget build(BuildContext context) =>
      BlocListener<ProgramCatalogueCubit, ProgramCatalogueState>(
        listener: (context, state) => _decide(state),
        // "Plan being prepared" stays in place, so it runs once, whenever
        // the suggestion arrives; it ends only once that is known. The
        // suggestion's program is read from when it is known, so the page
        // can draw its muscles meanwhile.
        child: BlocBuilder<SuggestionFlowCubit, SuggestionFlowState>(
          buildWhen: (previous, current) =>
              previous.suggestion != current.suggestion ||
              (previous.phase == SuggestionPhase.preparing) !=
                  (current.phase == SuggestionPhase.preparing),
          builder: (context, flow) {
            final suggestion = flow.suggestion;
            final page = KeyedSubtree(
              key: _page,
              child: flow.phase == SuggestionPhase.preparing
                  ? _Preparing(suggestion)
                  : _Phases(
                      interlude: widget.interlude,
                      suggestion: suggestion,
                      premium: suggestion == null ? null : widget.premium,
                    ),
            );
            if (suggestion == null) return page;
            return BlocProvider(
              key: ValueKey(suggestion.program.id),
              create: (_) => sl<CatalogueDetailCubit>(
                param1: suggestion.program.id,
                param2: context.appLanguageCode,
              ),
              child: page,
            );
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
        unawaited(
          _Leave.to(context, Routes.today, OnboardingExit.noSuggestion),
        );
      case SuggestionExit.others:
        unawaited(_Leave.to(context, Routes.catalogue, OnboardingExit.others));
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
        OnboardingExit.existingCopy,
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
  /// unlocks; closed, the suggestion is passed. With a page already above
  /// this one (another paywall), none opens and the suggestion stays.
  Future<void> _unlock() async {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return _flow.stay();
    final unlocked = await widget.premium!.show(context);
    if (!mounted) return;
    if (!unlocked) {
      return _Leave.to(
        context,
        Routes.today,
        OnboardingExit.declined,
        paywall: false,
      );
    }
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
        final started = state.copyIntent == CopyIntent.start;
        unawaited(
          _Leave.to(
            context,
            started
                ? Routes.today
                : Routes.program(
                    state.copyId!,
                    created: true,
                    onboarding: true,
                  ),
            started ? OnboardingExit.started : OnboardingExit.saved,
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

/// "Plan being prepared" on a stage: the answers ticked one by one, each
/// with what follows from it, then the program chosen, for [duration],
/// while the program's muscles fill in on the body model once its days are
/// read ([suggestion] known).
class _Preparing extends StatelessWidget {
  const _Preparing(this.suggestion);

  final Recommendation? suggestion;

  static const duration = Duration(seconds: 3);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = context.appLanguageCode;
    final profile = context.select(
      (ProgramCatalogueCubit cubit) => cubit.state.profile,
    );
    final exercises = context.select(
      (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
        CatalogueReady(:final exercises) => exercises,
        _ => null,
      },
    );
    final owned = profile.equipment;
    final program = suggestion?.program;
    final muscles = program == null ? null : _watchMuscles(context);
    return Scaffold(
      body: ProgressChecklist(
        eyebrow: l10n.planPreparingEyebrow,
        title: exercises == null
            ? l10n.planPreparingTitle
            : l10n.planPreparingMatching(
                exercises.where((e) => !e.isCustom).length,
              ),
        visual: (context, progress) => muscles == null
            ? const SizedBox.shrink()
            : _Filling(muscles, progress: progress),
        items: l10n.preparingLines(
          profile: profile,
          obstacle: sl<OnboardingObstacle>().value,
          choices: exercises == null || owned == null
              ? null
              : doableExercises(exercises, owned).length,
          program: program?.text(language).name,
        ),
        duration: duration,
        onDone: context.read<SuggestionFlowCubit>().prepared,
      ),
    );
  }
}

/// The suggested program's [muscles], front and back, coloured in as
/// [progress] goes from 0 to 1.
class _Filling extends StatefulWidget {
  const _Filling(this.muscles, {required this.progress});

  final WorkedMuscles muscles;
  final double progress;

  @override
  State<_Filling> createState() => _FillingState();
}

class _FillingState extends State<_Filling> {
  /// How finely the colours follow the progress, so the models are not
  /// painted anew every frame.
  static const _steps = 20;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<BodyModelCubit>().load());
  }

  @override
  Widget build(BuildContext context) {
    final model = switch (context.watch<BodyModelCubit>().state) {
      BodyModelReady(:final model) => model,
      _ => null,
    };
    if (model == null) return const SizedBox.shrink();
    final p = ForgeStyle.of(context).colors;
    final gw = GwColors.of(context);
    final base = Color.lerp(p.surface, p.lineStrong, 0.25)!;
    final shown = (widget.progress * _steps).round() / _steps;
    Color fill(Color color) => Color.lerp(base, color, shown)!;
    final colors = muscleMeshColors({
      for (final muscle in widget.muscles.secondary)
        muscle: fill(gw.muscleSecondary),
      for (final muscle in widget.muscles.main) muscle: fill(gw.heatHigh),
    });
    return Row(
      spacing: Gap.lg,
      children: [
        for (final back in [false, true])
          Expanded(
            child: StillMuscleModel(
              model: model,
              back: back,
              base: base,
              colors: colors,
              zoom: MuscleFigures.fill,
            ),
          ),
      ],
    );
  }
}

/// The main and assisting muscles of a program's week.
typedef WorkedMuscles = ({List<Muscle> main, List<Muscle> secondary});

/// The suggested program's main and assisting muscles in a week, once its
/// days and the exercises are read; null before.
WorkedMuscles? _watchMuscles(BuildContext context) {
  final language = context.appLanguageCode;
  final program = context.select(
    (CatalogueDetailCubit cubit) => switch (cubit.state) {
      CatalogueDetailState(status: CatalogueDetailStatus.ready, :final days)
          when days.isNotEmpty =>
        (cubit.state.program, days),
      _ => null,
    },
  );
  final catalogue = context.select(
    (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
      CatalogueReady(:final exercises) => exercises,
      _ => null,
    },
  );
  if (program == null || catalogue == null) return null;
  final (card, days) = program;
  if (card == null) return null;
  return workedMuscles(
    programVolume(card.copy(days, language), {
      for (final exercise in catalogue) exercise.id: exercise,
    }),
  );
}

/// The plan: a stage with the program built from the answers (its name,
/// the answers, its week and three figures), then why it fits, its sets
/// per muscle and its first workout, with Start this plan and See other
/// programs fixed at the bottom.
class _Plan extends StatelessWidget {
  const _Plan(this.suggestion);

  final Recommendation suggestion;

  /// The first workout's exercises listed before "+ N more".
  static const _firstShown = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ForgeStyle.of(context).colors;
    final profile = context.select(
      (ProgramCatalogueCubit cubit) => cubit.state.profile,
    );
    final leaving = context.select(
      (SuggestionFlowCubit cubit) =>
          cubit.state.phase == SuggestionPhase.leaving,
    );
    final flow = context.read<SuggestionFlowCubit>();
    final fit = l10n.fitLines(
      profile: profile,
      reasons: suggestion.reasons,
      obstacle: sl<OnboardingObstacle>().value,
    );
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
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              _PlanHeader(
                suggestion: suggestion,
                profile: profile,
                days: days,
                locked: locked,
              ),
              PageBody(
                child: Padding(
                  padding: const EdgeInsets.all(Gap.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      if (fit.isNotEmpty) _Fit(fit),
                      if (days != null && days.isNotEmpty) ...[
                        const _WeeklySets(),
                        _FirstWorkout(days.first, shown: _firstShown),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          // In the bar, so a snackbar shows above it rather than over it.
          bottomNavigationBar: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(top: BorderSide(color: colors.line)),
            ),
            child: PageBody(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Gap.md,
                    12,
                    Gap.md,
                    Gap.md,
                  ),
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
          ),
        );
      },
    );
  }
}

/// The plan page's stage, from the top of the screen: "Built from your
/// answers", the program's name, the answers as chips (and Premium when
/// [locked]), its week as the training days sheet would place it, and its
/// minutes, weeks and weekly sets, each once known.
class _PlanHeader extends StatelessWidget {
  const _PlanHeader({
    required this.suggestion,
    required this.profile,
    required this.days,
    required this.locked,
  });

  final Recommendation suggestion;
  final TrainingProfile profile;

  /// Null until read.
  final List<ProgramDay>? days;
  final bool locked;

  /// Muted text's opacity on the stage.
  static const double _muted = 0.65;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final text = Theme.of(context).textTheme;
    final program = suggestion.program;
    final language = context.appLanguageCode;
    final header = planHeader(
      program,
      days: days,
      defaultName: (index) => l10n.programDayDefault(index + 1),
    );
    final muted = colors.onFeatured.withValues(alpha: _muted);
    final chips = [
      if (profile.goal case final goal?) l10n.goalName(goal),
      if (profile.daysPerWeek case final days?) l10n.profileDays(days),
      if (profile.level case final level?) l10n.levelName(level),
      if (profile.equipment case final owned?) l10n.ownedEquipmentName(owned),
      if (locked) l10n.cataloguePremium,
    ];
    final figures = [
      if (header.minutes case final minutes?)
        (
          minutes.min == minutes.max
              ? l10n.programEstimate(minutes.min)
              : l10n.catalogueMinutesSpan(minutes.min, minutes.max),
          l10n.planPerWorkout,
        ),
      if (header.weeks case final weeks?)
        (l10n.progressWeeks(weeks), l10n.planProgramLength),
      if (header.weeklySets case final sets?)
        ('$sets', l10n.planSetsAWeek(sets)),
    ];
    return HeroStage(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Gap.md,
          MediaQuery.paddingOf(context).top + Gap.md,
          Gap.md,
          Gap.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Gap.xs,
              children: [
                Text(
                  l10n.planEyebrow,
                  style: text.labelSmall!.copyWith(
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
                Text(
                  program.text(language).name,
                  style: text.headlineMedium!.copyWith(
                    color: colors.onFeatured,
                  ),
                ),
              ],
            ),
            if (chips.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final chip in chips) _StageChip(chip)],
              ),
            if (header.week.isNotEmpty)
              StageWeek(
                weekdays: weekdaysFrom(context.watchFirstWeekday()),
                training: header.week,
                restLabel: l10n.planWeekRest,
              ),
            if (figures.isNotEmpty)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, (figure, caption)) in figures.indexed) ...[
                      if (i > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Gap.sm,
                          ),
                          child: Container(
                            width: 1,
                            color: colors.onFeatured.withValues(alpha: 0.2),
                          ),
                        ),
                      Expanded(
                        child: MergeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                figure,
                                style: style.data.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onFeatured,
                                ),
                              ),
                              Text(
                                caption,
                                style: text.labelSmall!.copyWith(
                                  fontWeight: FontWeight.w400,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// An answer as a pill on the stage.
class _StageChip extends StatelessWidget {
  const _StageChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = ForgeStyle.of(context).colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: Gap.xs),
      decoration: BoxDecoration(
        color: colors.onFeatured.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Gap.md),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium!
            .copyWith(fontWeight: FontWeight.w600, color: colors.onFeatured),
      ),
    );
  }
}

/// "Why this plan fits you": each of [lines] with a check, the answer
/// small over what the plan does about it.
class _Fit extends StatelessWidget {
  const _Fit(this.lines);

  final List<AnswerLine> lines;

  @override
  Widget build(BuildContext context) {
    final colors = ForgeStyle.of(context).colors;
    final text = Theme.of(context).textTheme;
    return SectionCard.plain(
      title: AppLocalizations.of(context).planFitTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, line) in lines.indexed) ...[
            if (i > 0) Divider(height: Gap.md, color: colors.line),
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  const StageCheck(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.caption, style: text.bodySmall),
                        Text(
                          line.title,
                          style: text.bodyMedium!.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Sets per muscle a week": the program's weekly sets in all, its main
/// and assisting muscles on the body model, and their key.
class _WeeklySets extends StatefulWidget {
  const _WeeklySets();

  @override
  State<_WeeklySets> createState() => _WeeklySetsState();
}

class _WeeklySetsState extends State<_WeeklySets> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<BodyModelCubit>().load());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = ForgeStyle.of(context).colors;
    final gw = GwColors.of(context);
    final muscles = _watchMuscles(context);
    final total = context.select(
      (CatalogueDetailCubit cubit) => cubit.state.days.fold<int>(
        0,
        (total, day) =>
            total + day.items.fold(0, (sets, item) => sets + item.sets),
      ),
    );
    if (muscles == null) return const SizedBox.shrink();
    final title = l10n.planSetsTitle;
    final model = context.watch<BodyModelCubit>().state;
    if (model is BodyModelFailed) {
      return MuscleModelPair.failed(
        title: title,
        main: muscles.main,
        secondary: muscles.secondary,
        onRetry: context.read<BodyModelCubit>().load,
      );
    }
    Widget key(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        Text(label, style: text.bodySmall),
      ],
    );
    return SectionCard.plain(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            l10n.planSetsTotal(total),
            style: text.bodySmall!.copyWith(color: colors.inkMuted),
          ),
          MuscleFigures(
            model: switch (model) {
              BodyModelReady(:final model) => model,
              _ => null,
            },
            main: muscles.main,
            secondary: muscles.secondary,
          ),
          Wrap(
            spacing: Gap.md,
            runSpacing: Gap.xs,
            children: [
              key(gw.heatHigh, l10n.muscleModelMain),
              if (muscles.secondary.isNotEmpty)
                key(gw.muscleSecondary, l10n.planSetsAlsoWorks),
            ],
          ),
        ],
      ),
    );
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
