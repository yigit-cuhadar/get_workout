import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/volume_model.dart';
import '../../../core/widgets/volume_muscle_list.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/domain/muscle_volume.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../programs/domain/calendar_date.dart';
import '../../settings/presentation/first_weekday.dart';
import '../../analytics/domain/analytics.dart';
import '../../subscription/presentation/premium.dart';
import '../domain/weekly_volume.dart';
import 'volume_cubit.dart';
import 'volume_text.dart';

/// A week's sets per muscle on the body model and as bars against the
/// reference band, with the 12-week trend of the total; a muscle opens
/// where its sets came from and its 12-week trend.
class VolumePage extends StatelessWidget {
  const VolumePage({super.key});

  @override
  Widget build(BuildContext context) {
    final firstWeekday = context.watchFirstWeekday();
    return BlocProvider(
      create: (_) => sl<VolumeCubit>(param1: firstWeekday),
      child: FirstWeekdayListener(
        created: firstWeekday,
        onChanged: (context, firstWeekday) =>
            context.read<VolumeCubit>().changeFirstWeekday(firstWeekday),
        child: const _VolumeView(),
      ),
    );
  }
}

class _VolumeView extends StatelessWidget {
  const _VolumeView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<VolumeCubit>();
    final state = context.watch<VolumeCubit>().state;
    final shown = state.shown;
    final free = context.watchPremium() == PremiumStatus.free;
    return Scaffold(
      appBar: ForgeAppBar(title: l10n.volumeTitle),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xs, Gap.md, Gap.md),
          children: [
            for (final part in [
              _WeekSelector(state),
              // While another week loads the one before stays, so the model
              // keeps its camera and nothing flashes.
              ...switch (state.status) {
                VolumeStatus.failure => [
                  ErrorView(
                    title: l10n.volumeLoadFailed,
                    message: l10n.loadFailedDetail,
                    retryLabel: l10n.retry,
                    onRetry: cubit.retry,
                  ),
                ],
                _ when shown == null => [
                  const VolumeModel(sets: {}),
                  SectionCard.loading(
                    title: l10n.volumeSetsPerMuscle,
                    onTap: null,
                  ),
                ],
                _ when shown.entries.isEmpty => [
                  EmptyView(
                    title: state.isThisWeek
                        ? l10n.volumeNoSetsThisWeek
                        : l10n.volumeNoSetsThatWeek,
                    message: l10n.volumeNoSetsDetail,
                  ),
                  _TotalTrend(state, free: free),
                ],
                _ => [
                  VolumeModel(
                    sets: shown.sets,
                    semanticLabel: l10n.volumeModelLabel(
                      weekRangeText(context, state.week),
                    ),
                    onOpen: (muscle) => _showMuscle(context, muscle),
                  ),
                  VolumeMuscleList(
                    muscles: [
                      for (final muscle in shown.musclesBySets)
                        (muscle: muscle, sets: shown.splitOf(muscle)),
                    ],
                    total: shown.totalSets,
                    onOpen: (muscle) => _showMuscle(context, muscle),
                    onUnlock: free
                        ? () => unawaited(
                            context.unlockPremium(PremiumFeature.muscleVolume),
                          )
                        : null,
                  ),
                  _TotalTrend(state, free: free),
                ],
              },
            ])
              Padding(padding: const EdgeInsets.only(bottom: 10), child: part),
          ],
        ),
      ),
    );
  }
}

class _WeekSelector extends StatelessWidget {
  const _WeekSelector(this.state);
  final VolumeState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<VolumeCubit>();
    return PeriodSelector(
      period: weekRangeText(context, state.week),
      onPrevious: cubit.previousWeek,
      onNext: state.hasNext ? cubit.nextWeek : null,
      onPeriodTap: () => _pickDay(context),
      previousLabel: l10n.volumePreviousWeek,
      nextLabel: l10n.volumeNextWeek,
    );
  }

  /// The system date picker up to today; the picked day's week opens.
  Future<void> _pickDay(BuildContext context) async {
    final cubit = context.read<VolumeCubit>();
    final now = DateTime.now();
    final shown = state.week.toLocalDateTime();
    final picked = await showDatePicker(
      context: context,
      initialDate: shown.isAfter(now) ? now : shown,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) cubit.showWeekOf(CalendarDate.of(picked));
  }
}

/// The total sets of each of the [trendWeeks] weeks ending with the one
/// shown; locked for a [free] user.
class _TotalTrend extends StatelessWidget {
  const _TotalTrend(this.state, {required this.free});
  final VolumeState state;
  final bool free;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dates = MaterialLocalizations.of(context);
    final title = l10n.volumeTrendCard(trendWeeks);
    if (!state.hasTrend) return Chart.loading(title: title);
    final weeks = state.weeks;
    String start(WeekVolume week) =>
        dates.formatShortMonthDay(week.start.toLocalDateTime());
    final totals = [for (final week in weeks) week.totalSets.toDouble()];
    return Chart.line(
      title: title,
      // The figure would show what the lock hides.
      detail: free ? null : l10n.setsText(totals.last),
      values: totals,
      pointLabel: (index) => l10n.volumeTrendPoint(
        l10n.setsText(totals[index]),
        weekRangeText(context, weeks[index].start),
      ),
      startValue: l10n.setsText(totals.first),
      endValue: l10n.setsText(totals.last),
      startLabel: start(weeks.first),
      endLabel: start(weeks.last),
      semanticLabel: l10n.volumeTotalTrendLabel(
        l10n.inlineList(totals.map(l10n.setsText)),
      ),
      plotWrapper: _trendLock(context, free: free),
    );
  }
}

/// Locks a 12-week trend's plot for a [free] user; its title stays sharp.
Widget Function(Widget plot) _trendLock(
  BuildContext context, {
  required bool free,
}) {
  final l10n = AppLocalizations.of(context);
  return (plot) => LockedContent(
    locked: free,
    title: l10n.volumeLockedTrendTitle(trendWeeks),
    detail: l10n.volumeLockedTrendDetail,
    actionLabel: l10n.premiumGet,
    onAction: () =>
        unawaited(context.unlockPremium(PremiumFeature.volumeTrend)),
    child: plot,
  );
}

Future<void> _showMuscle(BuildContext context, Muscle muscle) =>
    showForgeBottomSheet<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: context.read<VolumeCubit>(),
        child: _MuscleSheet(muscle),
      ),
    );

/// One muscle in the week shown: its sets, where they came from and its
/// trend.
class _MuscleSheet extends StatelessWidget {
  const _MuscleSheet(this.muscle);
  final Muscle muscle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final dates = MaterialLocalizations.of(context);
    final state = context.watch<VolumeCubit>().state;
    final week = state.shown;
    if (week == null) return const SizedBox.shrink();
    final free = context.watchPremium() == PremiumStatus.free;
    final sets = week.setsOf(muscle);
    final contributions = week.contributionsTo(muscle);
    final locked = free && lockedMuscles(week.sets).contains(muscle);
    final summary = l10n.volumeMuscleSummary(
      l10n.setsText(sets),
      l10n.zoneLabel(VolumeZone.of(sets)),
    );
    return ForgeBottomSheet(
      title: l10n.muscleName(muscle),
      // A locked muscle's sets and zone are part of what the lock covers.
      subtitle: locked ? null : summary,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            LockedContent(
              locked: locked,
              title: l10n.volumeLockedMusclesTitle,
              detail: l10n.volumeLockedMusclesDetail,
              actionLabel: l10n.premiumGet,
              onAction: () =>
                  unawaited(context.unlockPremium(PremiumFeature.muscleVolume)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  if (locked) Text(summary, style: text.bodySmall),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.volumeContributionsTitle,
                      style: text.titleMedium,
                    ),
                  ),
                  if (contributions.isEmpty)
                    Text(l10n.volumeNoContributions, style: text.bodySmall)
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (:entry, sets: given) in contributions)
                          ListRow(
                            title: _exerciseName(context, entry),
                            detail: l10n.volumeContribution(
                              entry.workoutName,
                              dates.formatShortMonthDay(
                                entry.startedAt.toLocal(),
                              ),
                            ),
                            value: l10n.setsText(given),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            _Trend(muscle: muscle, state: state, free: free),
          ],
        ),
      ),
    );
  }

  /// The library's name, custom exercises included; the name stored with
  /// the workout for one no longer there.
  String _exerciseName(BuildContext context, VolumeEntry entry) {
    final catalogue = context.watch<ExerciseCatalogueCubit>().state;
    final known = catalogue is CatalogueReady
        ? catalogue.exercises.where((e) => e.id == entry.exerciseId).firstOrNull
        : null;
    return known?.localized(context).name ?? entry.exerciseName;
  }
}

/// The muscle's sets per week; their title over a stand-in while they
/// load.
class _Trend extends StatelessWidget {
  const _Trend({required this.muscle, required this.state, required this.free});

  final Muscle muscle;
  final VolumeState state;
  final bool free;

  /// The stand-in's height while the weeks load.
  static const _height = 110.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final dates = MaterialLocalizations.of(context);
    final weeks = state.weeks;
    final title = state.isThisWeek
        ? l10n.volumeTrendTitle(trendWeeks)
        : l10n.volumeTrendTitleUntil(
            trendWeeks,
            dates.formatShortMonthDay(
              state.week.addDays(DateTime.daysPerWeek - 1).toLocalDateTime(),
            ),
          );
    if (state.hasTrend) {
      final numbers = NumberFormat.decimalPattern(l10n.localeName);
      final sets = [for (final week in weeks) week.setsOf(muscle)];
      return Chart.bar(
        title: title,
        card: false,
        band: (
          low: VolumeRange.min.toDouble(),
          high: VolumeRange.max.toDouble(),
        ),
        bars: [
          for (final (i, week) in weeks.indexed)
            ChartBar(
              label: '${week.start.day}',
              value: sets[i],
              valueLabel: numbers.format(sets[i]),
              tooltip: l10n.volumeTrendTooltip(
                l10n.setsText(sets[i]),
                dates.formatShortMonthDay(week.start.toLocalDateTime()),
              ),
            ),
        ],
        semanticLabel: l10n.volumeTrendLabel(
          l10n.muscleName(muscle),
          l10n.inlineList(sets.map(l10n.setsText)),
        ),
        plotWrapper: _trendLock(context, free: free),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Semantics(header: true, child: Text(title, style: text.titleMedium)),
        const SkeletonBar(widthFactor: 1, height: _height, radius: Gap.sm),
      ],
    );
  }
}
