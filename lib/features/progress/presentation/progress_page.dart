import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/volume_band.dart';
import '../../../core/widgets/unit_figure.dart';
import '../../../l10n/app_localizations.dart';
import '../../body/domain/body_stats.dart';
import '../../body/presentation/body_list_cubit.dart';
import '../../body/presentation/body_text.dart';
import '../../body/presentation/weight_sheet.dart';
import '../../cardio/domain/cardio_week.dart';
import '../../cardio/presentation/cardio_list_cubit.dart';
import '../../cardio/presentation/cardio_text.dart';
import '../../exercises/domain/muscle_volume.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../profile/presentation/profile_cubit.dart';
import '../../programs/presentation/program_list_cubit.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/domain/user_settings.dart';
import '../../settings/presentation/first_weekday.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../../today/presentation/today_steps_cubit.dart';
import '../../today/presentation/today_volume_cubit.dart';
import '../../today/presentation/today_week_cubit.dart';
import '../../today/presentation/week_card.dart';
import '../../volume/domain/weekly_volume.dart';
import '../../volume/presentation/volume_charts.dart';
import '../../volume/presentation/volume_text.dart';
import '../domain/measurement_prompt.dart';
import 'measurement_prompt_cubit.dart';
import 'progress_body_cubit.dart';
import 'progress_strength_cubit.dart';

/// The Progress tab: one card per area, each opening its page and each on
/// its own data, so one failing leaves the others; the measurement-day
/// prompt under Body when one is due.
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final firstWeekday = context.watchFirstWeekday();
    final cardio = sl<CardioListCubit>();
    return MultiBlocProvider(
      providers: [
        // The app's shared lists, as their pages show them.
        BlocProvider.value(value: sl<BodyListCubit>()),
        BlocProvider.value(value: cardio),
        BlocProvider.value(value: sl<ProgramListCubit>()),
        BlocProvider(create: (_) => sl<ProgressBodyCubit>()),
        BlocProvider(create: (_) => sl<MeasurementPromptCubit>()),
        // Today's, so both tabs show the same week.
        BlocProvider(create: (_) => sl<TodayWeekCubit>(param1: firstWeekday)),
        BlocProvider(create: (_) => sl<TodayVolumeCubit>(param1: firstWeekday)),
        BlocProvider(create: (_) => sl<ProgressStrengthCubit>()),
        BlocProvider(create: (_) => sl<TodayStepsCubit>()),
      ],
      child: FirstWeekdayListener(
        created: firstWeekday,
        onChanged: (context, firstWeekday) {
          context.read<TodayWeekCubit>().changeFirstWeekday(firstWeekday);
          context.read<TodayVolumeCubit>().changeFirstWeekday(firstWeekday);
        },
        child: FirstWeekdayListener(
          created: cardio.firstWeekday,
          onChanged: (context, firstWeekday) =>
              context.read<CardioListCubit>().changeFirstWeekday(firstWeekday),
          child: const _ProgressView(),
        ),
      ),
    );
  }
}

class _ProgressView extends StatefulWidget {
  const _ProgressView();

  @override
  State<_ProgressView> createState() => _ProgressViewState();
}

class _ProgressViewState extends State<_ProgressView> {
  late final AppLifecycleListener _lifecycle;

  /// This week and today move on while the app sleeps, without a new
  /// snapshot to recompute them.
  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshNow);
    context.read<ProgramListCubit>().refreshNow();
    _loadSteps();
  }

  void _refreshNow() {
    context.read<ProgressBodyCubit>().refreshNow();
    context.read<MeasurementPromptCubit>().refreshNow();
    context.read<ProgramListCubit>().refreshNow();
    context.read<TodayWeekCubit>().refreshNow();
    context.read<TodayVolumeCubit>().refreshNow();
    context.read<CardioListCubit>().refreshNow();
    // Steps are read, never followed, and may change in the health store.
    _loadSteps();
  }

  void _loadSteps() => context.read<TodayStepsCubit>().load(
    context.read<SettingsCubit>().state.settings.stepGoal,
  );

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prompt = context.watch<MeasurementPromptCubit>().state;
    final steps = context.select(
      (TodayStepsCubit cubit) =>
          cubit.state.status != TodayStepsStatus.unavailable,
    );
    final cards = [
      const _BodyCard(),
      if (prompt != null) _MeasurementPromptBanner(prompt),
      const WeekCard(),
      const _VolumeCard(),
      const _StrengthCard(),
      const _CardioCard(),
      // No card on a device without a health store.
      if (steps) const _StepsCard(),
    ];
    return Scaffold(
      appBar: ForgeAppBar(title: AppLocalizations.of(context).tabProgress),
      body: BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (previous, current) =>
            previous.settings.stepGoal != current.settings.stepGoal,
        listener: (_, _) => _loadSteps(),
        child: ListView.separated(
          padding: const EdgeInsets.all(Gap.md),
          itemCount: cards.length,
          separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
          itemBuilder: (_, index) => cards[index],
        ),
      ),
    );
  }
}

/// The latest weight as a figure with its change over the last 2 weeks
/// beside it as a tag, the newest body fat under it, those weeks as a line
/// with their first and last weight and date, and the two ways to log; the
/// whole card opens Body.
class _BodyCard extends StatelessWidget {
  const _BodyCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ProgressBodyState(:status, :snapshot) = context
        .watch<ProgressBodyCubit>()
        .state;
    final unit = context.select(
      (SettingsCubit cubit) => cubit.state.settings.weightUnit,
    );
    final target = context.select(
      (ProfileCubit cubit) => cubit.state.profile.targetWeightKg,
    );
    final title = l10n.progressBody;
    void open() => context.go(Routes.body);
    final style = ForgeStyle.of(context);
    final text = Theme.of(context).textTheme;
    final buttons = Row(
      spacing: Gap.sm,
      children: [
        Expanded(
          child: ForgeButton(
            label: l10n.bodyLogWeight,
            onPressed: () => showWeightSheet(context),
          ),
        ),
        Expanded(
          child: ForgeButton(
            label: l10n.bodyMeasurementDay,
            variant: ForgeButtonVariant.secondary,
            onPressed: () => context.push(Routes.bodyMeasureNew),
          ),
        ),
      ],
    );
    Widget card(List<Widget> content) => SectionCard(
      title: title,
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.md,
        children: [...content, buttons],
      ),
    );
    return switch ((status, snapshot.latest)) {
      (BodyListStatus.loading, _) => SectionCard.loading(
        title: title,
        onTap: open,
      ),
      (BodyListStatus.failure, _) => card([
        Row(
          spacing: Gap.sm,
          children: [
            Expanded(
              child: Text(
                l10n.bodyLoadFailed,
                style: text.bodySmall!.copyWith(color: style.colors.danger),
              ),
            ),
            ForgeButton(
              label: l10n.retry,
              onPressed: context.read<ProgressBodyCubit>().retry,
              variant: ForgeButtonVariant.outline,
            ),
          ],
        ),
      ]),
      (BodyListStatus.ready, null) => card([
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              l10n.bodyEmptyTitle,
              style: text.titleMedium!.copyWith(fontSize: 20, height: 26 / 20),
            ),
            Text(l10n.progressBodyEmptyNote, style: text.bodySmall),
          ],
        ),
      ]),
      (BodyListStatus.ready, final latest?) => card([
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                UnitFigure(
                  l10n.bodyWeightNumber(latest.kg, unit),
                  unit: l10n.weightUnitLabel(unit),
                ),
                if (snapshot.change case (:final kg, :final weeks))
                  _ChangeTag(
                    l10n.progressBodyChange(
                      l10n.bodyWeightChange(kg, unit),
                      l10n.progressWeeks(weeks),
                    ),
                    tone: weightChangeTone(
                      from: snapshot.weights.first.kg,
                      to: snapshot.weights.last.kg,
                      targetKg: target,
                    ),
                  ),
              ],
            ),
            if (snapshot.latestBodyFat case (:final date, :final percent))
              Text(
                l10n.progressBodyFatOn(
                  l10n.bodyFat(percent),
                  l10n.bodyShortDate(date),
                ),
                style: text.bodySmall,
              ),
          ],
        ),
        // A single weigh-in has no trend: the card goes without one.
        ?_trend(l10n, snapshot.weights, unit),
      ]),
    };
  }

  Widget? _trend(
    AppLocalizations l10n,
    List<WeightPoint> weights,
    WeightUnit unit,
  ) {
    if (weights.length < 2) return null;
    return TrendLine.scaled(
      values: [for (final point in weights) point.kg],
      startValue: l10n.bodyWeightNumber(weights.first.kg, unit),
      endValue: l10n.bodyWeightNumber(weights.last.kg, unit),
      startLabel: l10n.bodyShortDate(weights.first.date),
      endLabel: l10n.bodyShortDate(weights.last.date),
      semanticLabel: l10n.progressBodyTrend,
    );
  }
}

/// A weight change as a soft tag: success toward the target weight, danger
/// away from it, neutral otherwise.
class _ChangeTag extends StatelessWidget {
  const _ChangeTag(this.label, {required this.tone});

  final String label;
  final ChangeTone tone;

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    final (fill, ink) = switch (tone) {
      ChangeTone.good => (
        Color.lerp(colors.surface, colors.success, 0.14)!,
        colors.success,
      ),
      ChangeTone.bad => (
        Color.lerp(colors.surface, colors.danger, 0.14)!,
        colors.danger,
      ),
      ChangeTone.neutral => (colors.surfaceSunken, colors.inkMuted),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: const BorderRadius.all(Radius.circular(6)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 2),
        child: Text(
          label,
          style: style.data.copyWith(fontWeight: FontWeight.w500, color: ink),
        ),
      ),
    );
  }
}

/// The next measurement day, the newest photos and Start; swiping it away
/// hides it until the next one.
class _MeasurementPromptBanner extends StatelessWidget {
  const _MeasurementPromptBanner(this.prompt);
  final MeasurementPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final day = DateFormat.MMMEd(l10n.localeName);
    return TipBanner.action(
      icon: ForgeIcons.straighten,
      title: prompt.today
          ? l10n.progressMeasurementToday
          : l10n.progressMeasurementOn(
              DateFormat.EEEE(l10n.localeName)
                  .format(prompt.date.toLocalDateTime()),
            ),
      detail: switch ((prompt.lastPhotos, prompt.lastMeasured)) {
        ((:final date, :final poses)?, _) => l10n.progressMeasurementPhotos(
          day.format(date),
          poses.map(l10n.poseName).join(', '),
        ),
        (null, final date?) => l10n.progressMeasurementLast(day.format(date)),
        (null, null) => l10n.progressMeasurementNoPhotos,
      },
      action: ForgeButton(
        label: l10n.progressMeasurementStart,
        size: ForgeButtonSize.small,
        onPressed: () => context.push(Routes.bodyMeasureNew),
      ),
      onDismiss: context.read<MeasurementPromptCubit>().dismiss,
    );
  }
}

/// This week's sets against the active program's planned weekly sets, the
/// most trained muscles against their band and a key of the band's
/// colours with how many trained muscles are below, in and above it.
/// Opens weekly volume.
class _VolumeCard extends StatelessWidget {
  const _VolumeCard();

  /// The most trained muscles shown.
  static const _topMuscles = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<TodayVolumeCubit>().state;
    final planned = context.select(
      (ProgramListCubit cubit) => cubit.state.plannedWeeklySets,
    );
    final title = l10n.progressVolume;
    void open() => context.go(Routes.volume);
    return switch ((state.status, state.week)) {
      (TodayVolumeStatus.failure, _) => SectionCard.error(
        title: title,
        onTap: open,
        message: l10n.volumeLoadFailed,
        retryLabel: l10n.retry,
        onRetry: context.read<TodayVolumeCubit>().retry,
      ),
      (TodayVolumeStatus.ready, final week?) when week.sets.isEmpty =>
        SectionCard.empty(
          title: title,
          onTap: open,
          message: l10n.progressVolumeEmpty,
        ),
      (TodayVolumeStatus.ready, final week?) => SectionCard(
        title: title,
        onTap: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Gap.sm,
          children: [
            Row(
              spacing: Gap.sm,
              children: [
                Expanded(
                  child: Text(
                    l10n.progressVolumeThisWeek,
                    style: _quiet(context),
                  ),
                ),
                Text(
                  planned == null || planned == 0
                      ? l10n.setsText(week.totalSets.toDouble())
                      : l10n.progressVolumeOfPlanned(
                          _count(l10n, week.totalSets),
                          _count(l10n, planned),
                        ),
                  style: ForgeStyle.of(context).data,
                ),
              ],
            ),
            if (planned != null && planned > 0)
              Progress.track(
                value: week.totalSets.toDouble(),
                goal: planned.toDouble(),
              ),
            for (final muscle in week.musclesBySets.take(_topMuscles))
              if (week.setsOf(muscle) > 0)
                VolumeBand(
                  muscle: muscle,
                  // One tone: the card has no room for the key.
                  sets: MuscleSets(main: week.setsOf(muscle)),
                  scale: volumeScale(week.sets.values),
                ),
            const Divider(height: 1),
            _zoneKey(context, week),
          ],
        ),
      ),
      _ => SectionCard.loading(title: title, onTap: open),
    };
  }

  Widget _zoneKey(BuildContext context, WeekVolume week) {
    final l10n = AppLocalizations.of(context);
    final band = GwColors.of(context);
    final zones = week.zoneCounts;
    return ColorKey(
      entries: [
        ColorKeyEntry(
          band.bandBelow,
          l10n.progressVolumeUnder(VolumeRange.min, zones[VolumeZone.below]!),
        ),
        ColorKeyEntry(
          band.bandIn,
          l10n.progressVolumeWithin(
            VolumeRange.min,
            VolumeRange.max,
            zones[VolumeZone.within]!,
          ),
        ),
        ColorKeyEntry(
          band.bandOver,
          l10n.progressVolumeOver(VolumeRange.max, zones[VolumeZone.above]!),
        ),
      ],
    );
  }
}

String _count(AppLocalizations l10n, int value) =>
    NumberFormat.decimalPattern(l10n.localeName).format(value);

TextStyle _quiet(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall!;

/// The shown exercise's latest estimated 1RM, its change over the last 2
/// weeks and those weeks as a line; opens the strength list. A line under
/// the title names the exercise and opens the sheet to pick another.
class _StrengthCard extends StatelessWidget {
  const _StrengthCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<ProgressStrengthCubit>().state;
    final unit = context.select(
      (SettingsCubit cubit) => cubit.state.settings.weightUnit,
    );
    final title = l10n.progressStrength;
    void open() => context.go(Routes.strength);
    return switch ((state.status, state.highlight)) {
      (ProgressStrengthStatus.loading, _) => StatTile.loading(
        title: title,
        onTap: open,
      ),
      (ProgressStrengthStatus.failure, _) => StatTile.error(
        title: title,
        onTap: open,
        message: l10n.strengthLoadFailed,
        retryLabel: l10n.retry,
        onRetry: context.read<ProgressStrengthCubit>().retry,
      ),
      (ProgressStrengthStatus.ready, null) => StatTile.empty(
        title: title,
        onTap: open,
        message: state.trained
            ? l10n.progressStrengthNoE1rm
            : l10n.progressStrengthEmpty,
      ),
      (ProgressStrengthStatus.ready, final highlight?) => () {
        final name =
            state.exercise?.localized(context).name ??
            l10n.strengthRemovedExercise;
        final trend = highlight.trend.length > 1
            ? TrendLine(values: highlight.trend)
            : null;
        return StatTile(
          title: title,
          // The figure is an estimate, not a lift the user did: the line
          // over it says which exercise and what the number is.
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StrengthPick(
                name: name,
                onPressed: state.choices.isEmpty
                    ? null
                    : () => _pickExercise(context, state),
              ),
              Text(
                l10n.progressStrengthE1rm,
                style: Theme.of(context).textTheme.labelMedium!.copyWith(
                  fontWeight: FontWeight.w400,
                  color: ForgeStyle.of(context).colors.inkMuted,
                ),
              ),
            ],
          ),
          onTap: open,
          figure: l10n.estimatedWeightNumber(highlight.e1rmKg, unit),
          unit: l10n.weightUnitLabel(unit),
          caption: highlight.change == null ? l10n.progressStrengthFirst : null,
          change: switch (highlight.change) {
            final change? when change.kg == 0 => l10n.progressStrengthNoChange(
              l10n.progressWeeks(change.weeks),
            ),
            final change? => l10n.progressStrengthChange(
              l10n.bodyWeightChangeNumber(change.kg, unit),
              l10n.progressWeeks(change.weeks),
            ),
            null => null,
          },
          // A stronger lift is good; no change has no colour.
          changeIsGood: switch (highlight.change?.kg) {
            final kg? when kg > 0 => true,
            final kg? when kg < 0 => false,
            _ => null,
          },
          // A single e1RM in the 2 weeks has no trend.
          chart: trend,
        );
      }(),
    };
  }

  /// "Show on Strength card": Automatic, then each choice with its
  /// sessions; the pick is saved to the settings.
  Future<void> _pickExercise(
    BuildContext context,
    ProgressStrengthState state,
  ) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ProgressStrengthCubit>();
    final names = {
      for (final choice in state.choices)
        choice.exercise.id: choice.exercise.localized(context).name,
    };
    final choices = {for (final c in state.choices) c.exercise.id: c};
    // Automatic is the empty id.
    const automatic = '';
    final picked = await showChoiceSheet<String>(
      context,
      title: l10n.progressStrengthPickTitle,
      values: [automatic, ...names.keys],
      selected: state.picked ?? automatic,
      labelOf: (id) => id == automatic ? l10n.settingAutomatic : names[id]!,
      detailOf: (id) => id == automatic
          ? l10n.progressStrengthAutomaticDetail
          : choices[id]!.mostPopular
          ? l10n.progressStrengthMostPopular
          : l10n.cardioSessions(choices[id]!.sessions),
    );
    if (picked == null || !context.mounted) return;
    await cubit.select(picked == automatic ? null : picked);
  }
}

/// The shown exercise as a plain line with a small chevron; tapping it
/// opens the pick. Without [onPressed] it is the name alone.
class _StrengthPick extends StatelessWidget {
  const _StrengthPick({required this.name, required this.onPressed});

  final String name;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ForgeStyle.of(context).colors;
    final label = Text(
      name,
      style: Theme.of(context).textTheme.bodyMedium!
          .copyWith(fontWeight: FontWeight.w500),
    );
    final onPressed = this.onPressed;
    if (onPressed == null) return label;
    return Semantics(
      button: true,
      label: l10n.progressStrengthChangeExercise(name),
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Gap.xs,
            children: [
              Flexible(child: label),
              ForgeIcon(ForgeIcons.expandMore, size: 16, color: colors.ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// This week's distance, or minutes when no session has one, with the
/// sessions under it and each day's minutes as a bar; opens cardio.
class _CardioCard extends StatelessWidget {
  const _CardioCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<CardioListCubit>().state;
    final unit = distanceUnitFor(
      context.select((SettingsCubit cubit) => cubit.state.settings.lengthUnit),
    );
    final title = l10n.progressCardio;
    void open() => context.go(Routes.cardio);
    return switch ((state.status, state.chart.lastOrNull)) {
      (CardioListStatus.failure, _) => StatTile.error(
        title: title,
        onTap: open,
        message: l10n.cardioLoadFailed,
        retryLabel: l10n.retry,
        onRetry: context.read<CardioListCubit>().retry,
      ),
      (CardioListStatus.ready, _)
          when state.sessions.isEmpty && state.healthConnected =>
        StatTile.empty(
          title: title,
          onTap: open,
          message: l10n.progressCardioNoneConnected,
          actionLabel: l10n.cardioLog,
          onAction: () => context.go(Routes.cardioNew),
        ),
      (CardioListStatus.ready, _) when state.sessions.isEmpty => StatTile.empty(
        title: title,
        onTap: open,
        message: l10n.progressCardioEmpty,
      ),
      (CardioListStatus.ready, final week?) when week.sessions.isNotEmpty =>
        switch (week.distanceKm) {
          final km? => StatTile(
            title: title,
            detail: l10n.progressThisWeek,
            onTap: open,
            figure: formatDecimal(unit.fromKm(km), 2),
            unit: l10n.distanceUnitLabel(unit),
            caption: l10n.progressCardioLineNoDistance(
              l10n.cardioSessions(week.sessions.length),
              l10n.cardioMinutesOf(week.duration),
            ),
            chart: _days(context, week),
          ),
          null => StatTile(
            title: title,
            detail: l10n.progressThisWeek,
            onTap: open,
            figure: '${(week.duration.inSeconds / 60).round()}',
            unit: l10n.cardioMinutesShort,
            caption: l10n.cardioSessions(week.sessions.length),
            chart: _days(context, week),
          ),
        },
      (CardioListStatus.ready, _) => StatTile.empty(
        title: title,
        onTap: open,
        message: l10n.progressCardioNoneThisWeek,
      ),
      _ => StatTile.loading(title: title, onTap: open),
    };
  }

  Widget _days(BuildContext context, CardioWeek week) {
    final l10n = AppLocalizations.of(context);
    final letter = DateFormat.EEEEE(l10n.localeName);
    final weekday = DateFormat.EEEE(l10n.localeName);
    final start = week.start;
    final days = [
      for (final (i, duration) in week.dailyDurations.indexed)
        (
          date: DateTime(start.year, start.month, start.day + i),
          duration: duration,
        ),
    ];
    return DayBars(
      days: [
        for (final (:date, :duration) in days)
          (label: letter.format(date), value: duration.inSeconds / 60),
      ],
      color: ForgeStyle.of(context).colors.info,
      semanticLabel: l10n.progressCardioDays(
        [
          for (final (:date, :duration) in days)
            if (duration > Duration.zero)
              '${weekday.format(date)} ${l10n.cardioMinutesOf(duration)}',
        ].join(', '),
      ),
    );
  }
}

/// Today's steps against the daily goal; without access, why there is no
/// number and the way to the Steps page, which sets access up.
class _StepsCard extends StatelessWidget {
  const _StepsCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<TodayStepsCubit>().state;
    final title = l10n.progressSteps;
    void open() => context.go(Routes.steps);
    return switch ((state.status, state.progress)) {
      (TodayStepsStatus.setUp, _) => StatTile.empty(
        title: title,
        onTap: open,
        message: l10n.progressStepsConnect(healthStoreName(context)),
        actionLabel: l10n.progressStepsConnectAction(healthStoreName(context)),
        onAction: open,
      ),
      (TodayStepsStatus.failure, _) => SectionCard.error(
        title: title,
        onTap: open,
        message: l10n.stepsLoadFailed,
        retryLabel: l10n.retry,
        onRetry: () => context.read<TodayStepsCubit>().load(
          context.read<SettingsCubit>().state.settings.stepGoal,
        ),
      ),
      (TodayStepsStatus.ready, final progress?) => SectionCard(
        title: title,
        detail: l10n.progressStepsOfGoal(
          _count(l10n, progress.steps),
          _count(l10n, progress.goal),
        ),
        onTap: open,
        child: Progress.track(
          value: progress.steps.toDouble(),
          goal: progress.goal.toDouble(),
        ),
      ),
      _ => SectionCard.loading(title: title, onTap: open),
    };
  }
}
