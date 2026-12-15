import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:forge_model_viewer/forge_model_viewer.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/muscle_model.dart';
import '../../../core/widgets/unit_figure.dart';
import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../settings/domain/user_settings.dart';
import '../../settings/presentation/once_tip.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../../strength/domain/strength.dart';
import '../../strength/presentation/exercise_strength_cubit.dart';
import '../../strength/presentation/strength_text.dart';
import '../../workout/domain/exercise_stats.dart';
import '../../programs/presentation/add_to_program.dart';
import '../../programs/presentation/program_text.dart';
import '../../programs/presentation/add_to_program_cubit.dart';
import '../../workout/presentation/start_workout.dart';
import '../domain/exercise.dart';
import 'body_model_cubit.dart';
import 'exercise_catalogue_cubit.dart';
import 'exercise_detail_cubit.dart';
import 'exercise_motion_cubit.dart';
import 'favorites_cubit.dart';
import 'vocabulary_labels.dart';
import 'widgets/exercise_motion_view.dart';
import 'widgets/exercise_stage.dart';
import 'widgets/exercise_tile.dart';

class ExerciseDetailPage extends StatelessWidget {
  const ExerciseDetailPage({
    super.key,
    required this.exerciseId,
    required this.exerciseRoute,
    required this.from,
    this.preview = false,
  });

  final String exerciseId;

  /// Only the exercise itself, its motion, How to do it and Details: no
  /// favourite, no menu and no Performance, so nothing leaves the flow it
  /// was opened from (onboarding's plan).
  final bool preview;

  /// Where the page was opened, for analytics.
  final ExerciseViewSource from;

  /// Where another exercise opens, so it stays in the tab hosting this one.
  final String Function(String id) exerciseRoute;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => sl<ExerciseDetailCubit>(param1: exerciseId, param2: from),
    child: _DetailView(exerciseRoute, preview: preview),
  );
}

class _DetailView extends StatelessWidget {
  const _DetailView(this.exerciseRoute, {required this.preview});

  final String Function(String id) exerciseRoute;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ExerciseDetailCubit, ExerciseDetailState>(
      listener: (context, state) {
        if (state is DetailDeleted) {
          context.pop();
        } else if (state case DetailReady(:final deleteFailure?)) {
          showForgeSnackbar(
            context,
            message: deleteFailure is NetworkFailure
                ? l10n.errorNetwork
                : l10n.customDeleteFailed,
            error: true,
          );
        }
      },
      builder: (context, state) => Scaffold(
        appBar: ForgeAppBar(
          title: state is DetailReady
              ? state.exercise.localized(context).name
              : '',
          actions: [
            if (state is DetailReady && !preview) ...[
              _FavoriteAction(state.exercise),
              _MoreAction(state),
            ],
          ],
        ),
        body: PageBody(
          child: switch (state) {
            DetailLoading() || DetailDeleted() => const _Loading(),
            DetailFailed() => ListView(
              padding: const EdgeInsets.fromLTRB(
                Gap.md,
                Gap.xs,
                Gap.md,
                Gap.md,
              ),
              children: [
                ErrorView(
                  title: l10n.libraryLoadFailed,
                  message: l10n.loadFailedDetail,
                  retryLabel: l10n.retry,
                  onRetry: context.read<ExerciseCatalogueCubit>().retry,
                  card: true,
                ),
              ],
            ),
            DetailNotFound() => ListView(
              padding: const EdgeInsets.fromLTRB(
                Gap.md,
                Gap.xs,
                Gap.md,
                Gap.md,
              ),
              children: [
                EmptyView(
                  icon: ForgeIcons.search,
                  message: l10n.detailNotFound,
                  card: true,
                ),
              ],
            ),
            DetailReady() => _DetailBody(
              state,
              exerciseRoute,
              preview: preview,
            ),
          },
        ),
      ),
    );
  }
}

/// The star beside the ⋯: makes the exercise a favourite or not.
class _FavoriteAction extends StatelessWidget {
  const _FavoriteAction(this.exercise);

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorite = context.select(
      (FavoritesCubit cubit) => cubit.state.contains(exercise.id),
    );
    return ForgeAppBarAction.icon(
      icon: ForgeIcons.star,
      label: favorite ? l10n.favoriteRemove : l10n.favoriteAdd,
      toggled: favorite,
      onPressed: () => context.read<FavoritesCubit>().toggle(exercise.id),
    );
  }
}

/// The page's ⋯: add the exercise to the workout in progress (or a new
/// one) or to a program, and for a custom exercise Edit, and Delete after
/// asking.
class _MoreAction extends StatelessWidget {
  const _MoreAction(this.detail);

  final DetailReady detail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final exercise = detail.exercise;
    return ForgeAppBarAction.icon(
      icon: ForgeIcons.moreHoriz,
      label: l10n.detailMore,
      onPressed: () => showForgeMenu(
        context: context,
        items: [
          ForgeMenuItem(
            label: l10n.addToWorkout,
            icon: ForgeIcons.fitnessCenter,
            onTap: () => addToWorkout(context, exercise),
          ),
          ForgeMenuItem(
            label: l10n.addToProgram,
            icon: ForgeIcons.editCalendar,
            onTap: () => _addToProgram(context, exercise),
          ),
          if (exercise.isCustom) ...[
            ForgeMenuItem(
              label: l10n.customEdit,
              icon: ForgeIcons.edit,
              onTap: () => context.push(Routes.customExerciseEdit(exercise.id)),
            ),
            if (!detail.deleting)
              ForgeMenuItem(
                label: l10n.customDelete,
                icon: ForgeIcons.delete,
                destructive: true,
                onTap: () => _delete(context),
              ),
          ],
        ],
      ),
    );
  }

  static Future<void> _addToProgram(
    BuildContext context,
    Exercise exercise,
  ) async {
    final cubit = sl<AddToProgramCubit>();
    await addToProgram(context, exercise, cubit);
    await cubit.close();
  }

  static Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ExerciseDetailCubit>();
    final confirmed = await showForgeDialog<bool>(
      context: context,
      builder: (context) => ForgeDialog(
        title: l10n.customDeleteTitle,
        message: l10n.customDeleteBody,
        action: ForgeButton(
          label: l10n.customDelete,
          variant: ForgeButtonVariant.danger,
          onPressed: () => Navigator.pop(context, true),
        ),
        cancel: ForgeButton(
          label: l10n.cancel,
          variant: ForgeButtonVariant.secondary,
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
    );
    if (confirmed == true) await cubit.delete();
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody(this.detail, this.exerciseRoute, {required this.preview});

  final DetailReady detail;
  final String Function(String id) exerciseRoute;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final exercise = detail.exercise;
    if (exercise.isCustom) return _CustomBody(exercise);
    // Read here: the create callback must not look up inherited widgets.
    final unit = context.read<SettingsCubit>().state.settings.weightUnit;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<ExerciseMotionCubit>(param1: exercise.id)..load(),
        ),
        // Made when the Performance tab first shows.
        BlocProvider(
          create: (_) =>
              sl<ExerciseStrengthCubit>(param1: exercise.id, param2: unit)
                ..selectRange(StrengthRange.all),
        ),
      ],
      child: _CatalogueBody(detail, exerciseRoute, preview: preview),
    );
  }
}

/// The facts of [exercise] as label and value rows; a custom exercise has
/// only its equipment here, its tag line naming the logging type.
List<(String, String)> _facts(BuildContext context, Exercise exercise) {
  final l10n = AppLocalizations.of(context);
  final text = exercise.localized(context);
  final equipment = exercise.equipment.isEmpty
      ? null
      : [
          l10n.equipmentNames(exercise.equipment),
          for (final set in exercise.equipmentAlternatives)
            l10n.detailEquipmentOr(l10n.equipmentNames(set)),
        ].join('\n');
  return [
    if (equipment != null) (l10n.detailEquipment, equipment),
    if (!exercise.isCustom) ...[
      if (exercise.level case final level?)
        (l10n.detailLevel, l10n.levelName(level)),
      if (exercise.mechanic case final mechanic?)
        (l10n.detailMechanic, l10n.mechanicName(mechanic)),
      if (exercise.movementPattern case final pattern?)
        (l10n.detailMovementPattern, l10n.movementPatternName(pattern)),
      if (exercise.laterality case final laterality?)
        (l10n.detailLaterality, l10n.lateralityName(laterality)),
      (l10n.detailLoggingType, l10n.loggingTypeName(exercise.loggingType)),
      if (text.aliases.isNotEmpty)
        (l10n.detailAliases, l10n.inlineList(text.aliases)),
    ],
  ];
}

Widget _factsCard(List<(String, String)> facts) => ListRowCard(
  children: [
    for (final (label, value) in facts) ListRow(title: label, value: value),
  ],
);

/// A custom exercise: its muscles, its tag and logging type, its equipment
/// and its note; no animation, tabs or performance.
class _CustomBody extends StatefulWidget {
  const _CustomBody(this.exercise);

  final Exercise exercise;

  @override
  State<_CustomBody> createState() => _CustomBodyState();
}

class _CustomBodyState extends State<_CustomBody> {
  @override
  void initState() {
    super.initState();
    context.read<BodyModelCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final exercise = widget.exercise;
    final colors = ForgeStyle.of(context).colors;
    final facts = _facts(context, exercise);
    final title = l10n.muscleModelWorked;
    final main = exercise.mainMuscles;
    final secondary = exercise.secondaryMuscles;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.md, Gap.lg),
      children: [
        for (final part in [
          switch (context.watch<BodyModelCubit>().state) {
            BodyModelLoading() => MuscleModelPair.loading(
              title: title,
              main: main,
              secondary: secondary,
            ),
            BodyModelFailed() => MuscleModelPair.failed(
              title: title,
              main: main,
              secondary: secondary,
              onRetry: context.read<BodyModelCubit>().load,
            ),
            BodyModelReady(:final model) => MuscleModelPair(
              model: model,
              title: title,
              main: main,
              secondary: secondary,
            ),
          },
          Row(
            spacing: Gap.sm,
            children: [
              ForgeTag(l10n.customLabel),
              Expanded(
                child: Text(
                  l10n.detailLoggedAs(
                    l10n.loggingTypeName(exercise.loggingType).toLowerCase(),
                  ),
                  style: Theme.of(context).textTheme.bodyMedium!
                      .copyWith(color: colors.inkMuted),
                ),
              ),
            ],
          ),
          if (facts.isNotEmpty) _factsCard(facts),
          if (exercise.note case final note? when note.isNotEmpty)
            SectionCard.plain(title: l10n.detailNote, child: Text(note)),
        ]) ...[part, const SizedBox(height: Gap.sm)],
      ],
    );
  }
}

enum _Tab { howTo, details, performance }

/// A catalogue exercise: the stage edge to edge, a card per form under it,
/// then the How to do it, Details and Performance tabs, their bar pinned
/// under the app bar once it reaches it.
class _CatalogueBody extends StatefulWidget {
  const _CatalogueBody(
    this.detail,
    this.exerciseRoute, {
    required this.preview,
  });

  final DetailReady detail;
  final String Function(String id) exerciseRoute;

  /// Without the Performance tab.
  final bool preview;

  @override
  State<_CatalogueBody> createState() => _CatalogueBodyState();
}

class _CatalogueBodyState extends State<_CatalogueBody>
    with SingleTickerProviderStateMixin {
  late final _shown = [
    for (final tab in _Tab.values)
      if (!widget.preview || tab != _Tab.performance) tab,
  ];

  late final _tabs = TabController(length: _shown.length, vsync: this)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _scroll.dispose();
    _tabs.dispose();
    super.dispose();
  }

  final _scroll = ScrollController();

  /// Brings the stage into view; the form cards follow the clip picked.
  void _showMotion() => _scroll.animateTo(
    0,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detail = widget.detail;
    final exercise = detail.exercise;
    final text = exercise.localized(context);
    final tab = _shown[_tabs.index];
    const side = EdgeInsets.symmetric(horizontal: Gap.md);
    final content = switch (tab) {
      _Tab.howTo => [
        if (text.mistakes.isNotEmpty)
          _Mistakes(text.mistakes, onWatch: _showMotion),
        if (text.setup.isNotEmpty ||
            text.execution.isNotEmpty ||
            text.cues.isNotEmpty)
          // Untitled: the tab above already says How to do it.
          ListRowCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: _Steps(
                  setup: text.setup,
                  execution: text.execution,
                  cues: text.cues,
                ),
              ),
            ],
          ),
        if (text.safety case final safety?)
          SectionCard.plain(
            title: l10n.detailSafety,
            icon: ForgeIcons.warning,
            warning: true,
            child: _Bullets([safety]),
          ),
      ],
      _Tab.details => [
        _factsCard(_facts(context, exercise)),
        if (detail.variations.isNotEmpty || detail.alternatives.isNotEmpty)
          _Similar(detail, widget.exerciseRoute),
      ],
      _Tab.performance => [_Performance(exercise)],
    };
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverToBoxAdapter(child: _Hero(exercise)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, Gap.sm),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Gap.sm,
              children: [
                // Only a stage that plays can be turned.
                if (context.watch<ExerciseMotionCubit>().state is MotionReady)
                  OnceTip(Tip.modelTurn, l10n.tipModelTurn),
              ],
            ),
          ),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _TabBarHeader(
            TabBar(
              controller: _tabs,
              tabs: [
                for (final tab in _shown)
                  Tab(
                    // A label wider than its third of a narrow phone, or
                    // in larger text, shrinks instead of being cut.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(switch (tab) {
                        _Tab.howTo => l10n.detailExecution,
                        _Tab.details => l10n.detailDetailsTab,
                        _Tab.performance => l10n.detailPerformanceTab,
                      }),
                    ),
                  ),
              ],
            ),
            ForgeStyle.of(context).colors.ground,
          ),
        ),
        SliverPadding(
          padding: side.copyWith(top: Gap.sm, bottom: Gap.lg),
          sliver: SliverList.list(
            children: [
              for (final (i, part) in content.indexed) ...[
                if (i > 0) const SizedBox(height: Gap.sm),
                part,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The tab bar on the page's ground, so content scrolls under it unseen.
class _TabBarHeader extends SliverPersistentHeaderDelegate {
  _TabBarHeader(this.bar, this.ground);

  final TabBar bar;
  final Color ground;

  @override
  double get minExtent => bar.preferredSize.height;

  @override
  double get maxExtent => bar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      ColoredBox(color: ground, child: bar);

  @override
  bool shouldRebuild(_TabBarHeader old) =>
      old.bar != bar || old.ground != ground;
}

/// The user's own sets with [exercise]: the best estimated 1RM with its
/// line, the last time and the heaviest weight as cards, the latest
/// workouts (each opening its workout), and See progress opening the
/// strength page. Never done, it says so and offers Add to workout.
class _Performance extends StatelessWidget {
  const _Performance(this.exercise);

  final Exercise exercise;

  static const _shown = 5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ExerciseStrengthCubit>();
    final state = context.watch<ExerciseStrengthCubit>().state;
    final unit = context.select(
      (SettingsCubit cubit) => cubit.state.settings.weightUnit,
    );
    final type = exercise.loggingType;
    final bestE1rm = state.records
        .where((entry) => entry.kind == RecordKind.bestE1rm)
        .firstOrNull;
    final Widget body = switch (state.status) {
      ExerciseStrengthStatus.loading => ListRowCard(
        children: [for (var i = 0; i < 3; i++) ListRow.loading(index: i)],
      ),
      ExerciseStrengthStatus.failure => ErrorView(
        title: l10n.strengthLoadFailed,
        message: l10n.loadFailedDetail,
        retryLabel: l10n.retry,
        onRetry: cubit.retry,
        card: true,
      ),
      ExerciseStrengthStatus.ready when !state.trained => EmptyView(
        icon: ForgeIcons.history,
        title: l10n.performanceEmptyTitle,
        message: l10n.performanceEmptyMessage,
        card: true,
        actions: [
          ForgeButton(
            label: l10n.addToWorkout,
            onPressed: () => addToWorkout(context, exercise),
          ),
        ],
      ),
      ExerciseStrengthStatus.ready => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.sm,
        children: [
          if (bestE1rm case final entry?)
            _BestE1rmCard(
              caption: l10n.recordName(entry.kind),
              value: l10n.estimatedWeightNumber(entry.record.value, unit),
              unit: l10n.weightUnitLabel(unit),
              trend: [
                for (final session in state.sessions.reversed)
                  ?session.bestE1rmKg,
              ],
            ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Gap.sm,
              children: [
                if (state.sessions.firstOrNull case final last?)
                  Expanded(
                    child: _FactCard(
                      caption: l10n.performanceLastTime(
                        l10n.shortDate(last.date),
                      ),
                      value: switch (last.bestSet) {
                        final set? => l10n.liftText(
                          set,
                          type,
                          unit,
                          unitOnLoad: true,
                        ),
                        null => l10n.sessionText(last, type, unit),
                      },
                    ),
                  ),
                for (final entry in state.records)
                  if (entry.kind == RecordKind.heaviestWeight)
                    Expanded(
                      child: _FactCard(
                        caption: l10n.recordName(entry.kind),
                        value: l10n.recordValue(entry, type, unit),
                      ),
                    ),
              ],
            ),
          ),
          if (state.sessions.isNotEmpty)
            ListRowCard(
              children: [
                for (final session in state.sessions.take(_shown))
                  ListRow(
                    title: l10n.sessionText(session, type, unit),
                    dataTitle: true,
                    detail: l10n.sessionDetail(session),
                    end: ListRowEnd.chevron,
                    onTap: () =>
                        context.go(Routes.calendarWorkout(session.workoutId)),
                  ),
              ],
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ForgeButton(
              label: l10n.performanceSeeProgress,
              variant: ForgeButtonVariant.text,
              onPressed: () => context.go(Routes.strengthExercise(exercise.id)),
            ),
          ),
        ],
      ),
    };
    return BlocListener<SettingsCubit, SettingsState>(
      listenWhen: (previous, current) =>
          previous.settings.weightUnit != current.settings.weightUnit,
      listener: (_, settings) => cubit.setUnit(settings.settings.weightUnit),
      child: body,
    );
  }
}

/// A card of the Performance tab, in the flat Forge card's look.
class _PerformanceCard extends StatelessWidget {
  const _PerformanceCard({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.colors.surface,
        borderRadius: BorderRadius.circular(style.radii.lg),
        border: style.cardBorder == 0
            ? null
            : Border.all(color: style.colors.line, width: style.cardBorder),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// The best estimated 1RM: its [caption] over its figure, and at the right
/// a small line of the sessions' best e1RM, [trend] oldest first, once
/// there are two.
class _BestE1rmCard extends StatelessWidget {
  const _BestE1rmCard({
    required this.caption,
    required this.value,
    required this.unit,
    required this.trend,
  });

  final String caption;
  final String value;
  final String unit;
  final List<double> trend;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    return _PerformanceCard(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 14),
      child: Row(
        spacing: Gap.md,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  caption,
                  style: Theme.of(context).textTheme.labelMedium!.copyWith(
                    fontWeight: FontWeight.w400,
                    color: style.colors.inkMuted,
                  ),
                ),
                UnitFigure(value, unit: unit),
              ],
            ),
          ),
          if (trend.length >= 2)
            SizedBox(width: 124, height: 40, child: TrendLine(values: trend)),
        ],
      ),
    );
  }
}

/// A small fact: its [caption] over its [value] on one line, scaled down
/// rather than wrapped.
class _FactCard extends StatelessWidget {
  const _FactCard({required this.caption, required this.value});

  final String caption;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    return _PerformanceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            caption,
            style: Theme.of(context).textTheme.labelMedium!.copyWith(
              fontWeight: FontWeight.w400,
              color: style.colors.inkMuted,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              softWrap: false,
              style: style.dataLg.copyWith(
                fontSize: 20,
                height: 26 / 20,
                color: style.colors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Setup and the movement as numbered steps, then the cues each with a
/// bulb; every part under its own heading when there is more than one.
class _Steps extends StatelessWidget {
  const _Steps({
    required this.setup,
    required this.execution,
    required this.cues,
  });

  final List<String> setup;
  final List<String> execution;
  final List<String> cues;

  /// The numbered steps' circle (Forge BenefitList's).
  static const double _circle = 28;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ForgeStyle.of(context).colors;
    final heading = Theme.of(context).textTheme.labelLarge!
        .copyWith(color: colors.inkMuted);
    final parts = [
      if (setup.isNotEmpty) (l10n.detailSetup, BenefitList.numbered(setup)),
      if (execution.isNotEmpty)
        (l10n.detailMovement, BenefitList.numbered(execution)),
      if (cues.isNotEmpty)
        (
          l10n.detailCues,
          // Each cue beside a bulb in a pale warning-tinted circle, sized
          // and spaced as the numbered steps and mistakes it sits among.
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Gap.md,
            children: [
              for (final cue in cues)
                Row(
                  spacing: Gap.md,
                  children: [
                    Container(
                      width: _circle,
                      height: _circle,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.lerp(colors.surface, colors.warning, 0.14),
                      ),
                      child: ForgeIcon(
                        ForgeIcons.lightbulb,
                        size: 16,
                        color: Color.lerp(colors.ink, colors.warning, 0.7),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        cue,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
    ];
    if (parts.length == 1) return parts.single.$2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Gap.md,
      children: [
        for (final (i, (title, part)) in parts.indexed) ...[
          if (i > 0) const Divider(height: 1),
          Text(title, style: heading),
          part,
        ],
      ],
    );
  }
}

/// Every common mistake in its catalogue number; one the animation shows
/// ends in a play button that plays it on the stage and calls [onWatch].
class _Mistakes extends StatelessWidget {
  const _Mistakes(this.mistakes, {required this.onWatch});

  final List<String> mistakes;
  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final motion = context.watch<ExerciseMotionCubit>().state;
    return SectionCard.plain(
      title: l10n.detailMistakes,
      icon: ForgeIcons.warning,
      child: BenefitList.numbered(
        mistakes,
        danger: true,
        trailing: {
          if (motion is MotionReady)
            for (final (i, clip) in motion.clips.indexed)
              ?clip.line: ForgeIconButton(
                icon: ForgeIcons.playArrow,
                label: l10n.motionWatchMistake((clip.line ?? 0) + 1),
                variant: ForgeIconButtonVariant.ink,
                fill: ForgeIconButtonFill.sunken,
                // On while it plays; a second tap goes back to the
                // correct form.
                toggled: i == motion.selected,
                onPressed: () {
                  final cubit = context.read<ExerciseMotionCubit>();
                  if (i == motion.selected) {
                    cubit.select(0);
                  } else {
                    cubit.select(i);
                    onWatch();
                  }
                },
              ),
        },
      ),
    );
  }
}

/// The exercise's variations and alternatives, each group under its label
/// with its count, its first few as library rows (muscles and equipment,
/// the star, and Easier or Harder when the level differs from this
/// exercise's) and, when it has more, See all opening the whole group in a
/// sheet. A row opens that exercise in the same tab.
class _Similar extends StatelessWidget {
  const _Similar(this.detail, this.exerciseRoute);

  final DetailReady detail;
  final String Function(String id) exerciseRoute;

  static const int _preview = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final groups = [
      if (detail.variations.isNotEmpty)
        (l10n.detailVariations(detail.variations.length), detail.variations),
      if (detail.alternatives.isNotEmpty)
        (
          l10n.detailAlternatives(detail.alternatives.length),
          detail.alternatives,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.sm,
      children: [
        for (final (label, exercises) in groups)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionLabel(label),
              ListRowCard(
                children: [
                  for (final exercise in exercises.take(_preview))
                    _tile(context, exercise),
                  if (exercises.length > _preview)
                    ListRow(
                      title: l10n.detailSeeAllCount(exercises.length),
                      end: ListRowEnd.chevron,
                      onTap: () => _showAll(context, label, exercises),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }

  /// [exercise] as a library row; [onOpen] in place of opening it here.
  Widget _tile(
    BuildContext context,
    Exercise exercise, {
    VoidCallback? onOpen,
  }) {
    final l10n = AppLocalizations.of(context);
    final here = detail.exercise.level;
    final level = exercise.level;
    return ExerciseTile(
      exercise,
      showFavorite: true,
      route: exerciseRoute,
      onOpen: onOpen,
      tag: here == null || level == null || level == here
          ? null
          : level.index < here.index
          ? l10n.similarEasier
          : l10n.similarHarder,
    );
  }

  /// The whole group; a row closes the sheet and opens that exercise.
  Future<void> _showAll(
    BuildContext context,
    String label,
    List<Exercise> exercises,
  ) => showForgeBottomSheet<void>(
    context: context,
    builder: (sheet) => ForgeBottomSheet(
      title: label,
      child: SingleChildScrollView(
        child: ListRowCard(
          children: [
            for (final exercise in exercises)
              _tile(
                context,
                exercise,
                onOpen: () {
                  Navigator.pop(sheet);
                  context.push(exerciseRoute(exercise.id));
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// One line per item, each marked with a bullet.
class _Bullets extends StatelessWidget {
  const _Bullets(this.items);

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Gap.xs,
      children: [for (final item in items) Text(l10n.stepBullet(item))],
    );
  }
}

/// The page's shape in shimmering stand-ins: the model, the facts and two
/// cards.
class _Loading extends StatelessWidget {
  const _Loading();

  static const double _modelHeight = 200;

  @override
  Widget build(BuildContext context) {
    Widget card(List<double> widths) => ListRowCard(
      children: [
        Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Gap.sm,
            children: [
              for (final (i, width) in widths.indexed)
                SkeletonBar(widthFactor: width, height: i == 0 ? 14 : 10),
            ],
          ),
        ),
      ],
    );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.md, Gap.md),
      children: [
        SkeletonBar(
          widthFactor: 1,
          height: _modelHeight,
          radius: ForgeStyle.of(context).radii.lg,
        ),
        const SizedBox(height: Gap.sm),
        ListRowCard(
          children: [for (var i = 0; i < 4; i++) ListRow.loading(index: i)],
        ),
        const SizedBox(height: Gap.sm),
        card(const [0.4, 0.9, 0.7, 0.8]),
        const SizedBox(height: Gap.sm),
        card(const [0.4, 0.6, 0.8]),
      ],
    );
  }
}

/// The stage edge to edge under the app bar: the animation (Movement) or
/// the still front and back (Muscles), Movement / Muscles in its corner
/// when the exercise has an animation. Without one, the still pair alone.
class _Hero extends StatefulWidget {
  const _Hero(this.exercise);

  final Exercise exercise;

  /// The still pair's width before it is scaled into the stage.
  static const double figuresWidth = 320;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  var _moving = true;

  @override
  void initState() {
    super.initState();
    context.read<BodyModelCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final exercise = widget.exercise;
    final main = exercise.mainMuscles;
    final secondary = exercise.secondaryMuscles;
    final motion = context.watch<ExerciseMotionCubit>().state;
    final ready = motion is MotionReady ? motion : null;
    // Room above the still pair for Movement / Muscles.
    final top = ready == null
        ? Gap.md
        : Gap.sm * 2 + ForgeSegmentedControl.height;
    // The still pair is scaled into the stage's box, so Movement and
    // Muscles take the same height and nothing below moves.
    Widget figures(Model3D? model) => Padding(
      padding: EdgeInsets.fromLTRB(Gap.md, top, Gap.md, Gap.md),
      child: FittedBox(
        child: SizedBox(
          width: _Hero.figuresWidth,
          child: MuscleFigures(model: model, main: main, secondary: secondary),
        ),
      ),
    );
    final model = context.watch<BodyModelCubit>().state;
    final stage = switch (model) {
      BodyModelFailed() => Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: ErrorView(
          title: l10n.muscleModelFailedTitle,
          message: l10n.muscleModelPairFailedDetail,
          retryLabel: l10n.retry,
          onRetry: context.read<BodyModelCubit>().load,
          compact: true,
        ),
      ),
      BodyModelLoading() => figures(null),
      BodyModelReady() when motion is MotionLoading => figures(null),
      BodyModelReady() when ready != null && _moving => ExerciseMotionView(
        motion: ready,
        main: main,
        secondary: secondary,
        height: ExerciseStage.height,
      ),
      BodyModelReady(:final model) => figures(model),
    };
    return ExerciseStage(
      main: main,
      secondary: secondary,
      legend: model is! BodyModelFailed,
      overlays: [
        if (ready != null)
          PositionedDirectional(
            top: Gap.sm,
            start: Gap.md,
            width: 200,
            child: ForgeSegmentedControl<bool>(
              segments: [
                ForgeSegment(value: true, label: l10n.motionTab),
                ForgeSegment(value: false, label: l10n.musclesTab),
              ],
              selected: _moving,
              onChanged: (moving) => setState(() => _moving = moving),
            ),
          ),
        if (ready != null && _moving && ready.selected != 0)
          Positioned(
            left: Gap.sm,
            right: Gap.sm,
            bottom: Gap.sm,
            child: _PlayingMistake(exercise, ready),
          ),
      ],
      child: stage,
    );
  }
}

/// The mistake playing on the stage, on its foot over the floor: its number,
/// its line and × back to the correct form. The correct form shows nothing.
class _PlayingMistake extends StatelessWidget {
  const _PlayingMistake(this.exercise, this.motion);

  final Exercise exercise;
  final MotionReady motion;

  static const double _badge = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = ForgeStyle.of(context);
    final p = style.colors;
    final line = motion.clips[motion.selected].line!;
    final text =
        exercise.localized(context).mistakes.elementAtOrNull(line) ??
        l10n.motionMistake(line + 1);
    return ClipRRect(
      borderRadius: BorderRadius.circular(style.radii.md),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(Gap.sm, 2, 2, 2),
          decoration: BoxDecoration(
            color: p.surface.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(style.radii.md),
            border: Border.all(color: p.danger, width: 1.5),
          ),
          child: Row(
            spacing: Gap.sm,
            children: [
              Container(
                width: _badge,
                height: _badge,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.lerp(p.surface, p.danger, 0.14),
                ),
                child: Text(
                  '${line + 1}',
                  style: style.data.copyWith(color: p.danger),
                ),
              ),
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall!
                      .copyWith(color: p.ink, fontWeight: FontWeight.w500),
                ),
              ),
              ForgeIconButton(
                icon: ForgeIcons.close,
                label: l10n.motionBackToCorrect,
                variant: ForgeIconButtonVariant.ink,
                onPressed: () => context.read<ExerciseMotionCubit>().select(0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
