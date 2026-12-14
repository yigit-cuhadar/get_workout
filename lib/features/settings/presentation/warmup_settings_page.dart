import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../exercises/presentation/vocabulary_labels.dart';
import '../../subscription/presentation/premium.dart';
import '../../workout/domain/warmups.dart';
import '../../workout/presentation/widgets/set_bubble.dart';
import '../domain/user_settings.dart';
import 'settings_cubit.dart';

/// One set of the example a preset scheme shows: its weight in the user's
/// unit, its reps and the share of the working weight it is.
typedef WarmupExampleSet = ({String weight, int reps, int percent});

extension WarmupText on AppLocalizations {
  String warmupSchemeLabel(WarmupScheme scheme) => switch (scheme) {
    WarmupScheme.off => warmupSchemeOff,
    WarmupScheme.light => warmupSchemeLight,
    WarmupScheme.standard => warmupSchemeStandard,
    WarmupScheme.full => warmupSchemeFull,
    WarmupScheme.custom => warmupSchemeCustom,
  };

  /// An option's name; the default one says so.
  String warmupSchemeName(WarmupScheme scheme) =>
      scheme == const WarmupSettings().scheme
      ? warmupSchemeDefault(warmupSchemeLabel(scheme))
      : warmupSchemeLabel(scheme);

  /// What [scheme] adds, under its name: its sets, listed while there are
  /// at most two, or the [custom] sets once there are some.
  String warmupSchemeValue(WarmupScheme scheme, List<WarmupStep> custom) {
    String steps(List<WarmupStep> steps) => inlineList([
      for (final step in steps) warmupStep(step.percent, step.reps),
    ]);
    switch (scheme) {
      case WarmupScheme.off:
        return warmupSchemeOffHint;
      case WarmupScheme.custom:
        return custom.isEmpty
            ? warmupSchemeCustomHint
            : warmupHintWith(warmupSchemeCustomHint, steps(custom));
      default:
        final preset = scheme.presetSteps;
        final sets = warmupSets(preset.length);
        return preset.length > 2 ? sets : warmupHintWith(sets, steps(preset));
    }
  }

  String warmupScopeLabel(WarmupScope scope) => switch (scope) {
    WarmupScope.every => warmupScopeEvery,
    WarmupScope.firstPerMuscle => warmupScopeFirst,
  };

  /// `Standard · Every exercise`, or `Off`.
  String warmupSettingsSummary(WarmupSettings settings) =>
      settings.scheme == WarmupScheme.off
      ? warmupSchemeOff
      : warmupSummary(
          warmupSchemeLabel(settings.scheme),
          warmupScopeLabel(settings.scope),
        );

  /// The example's title: `Bench Press at 80 kg`.
  String warmupExampleText(WeightUnit unit) => warmupExampleTitle(
    _weight(warmupExampleWorking(unit)),
    unit == WeightUnit.kg ? unitKg : unitLb,
  );

  /// `40 kg × 8`.
  String warmupExampleSetText(WarmupExampleSet set, WeightUnit unit) =>
      warmupExampleSet(
        set.weight,
        unit == WeightUnit.kg ? unitKg : unitLb,
        set.reps,
      );
}

/// The working weight of the example: a round number in each unit.
double warmupExampleWorking(WeightUnit unit) => switch (unit) {
  WeightUnit.kg => 80,
  WeightUnit.lb => 175,
};

/// The warm-up sets [steps] give before the example's working weight in
/// [unit], each rounded as a workout rounds it.
List<WarmupExampleSet> warmupExample(List<WarmupStep> steps, WeightUnit unit) {
  final working = unit.toKg(warmupExampleWorking(unit));
  return [
    for (final (i, step) in steps.indexed)
      if (rampedWarmup(i, working, unit, steps) case final set?)
        (
          weight: _weight(unit.fromKg(set.weightKg)),
          reps: set.reps,
          percent: step.percent,
        ),
  ];
}

String _weight(double value) => NumberFormat('0.#').format(value);

/// The automatic warm-up sets: a scheme (a preset, whose example shows, or
/// advanced sets each edited, removed or added) and which exercises get
/// them. Every change applies at once. Advanced is Premium to choose or
/// edit; a free user whose scheme it already is keeps it. Needs
/// [SettingsCubit] and [EntitlementCubit] above it.
class WarmupSettingsPage extends StatelessWidget {
  const WarmupSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<SettingsCubit>();
    return Scaffold(
      appBar: ForgeAppBar(title: l10n.warmupTitle),
      body: PageBody(
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, state) {
            final settings = state.settings;
            final warmups = settings.warmups;
            void set(WarmupSettings changed) {
              cubit.update(settings.copyWith(warmups: changed));
              // Its tip has nothing left to tell.
              cubit.tipSeen(Tip.autoWarmups);
            }

            final scheme = warmups.scheme;
            final locked = context.watchPremium() == PremiumStatus.free;

            Future<void> select(WarmupScheme option) async {
              if (option != WarmupScheme.custom) {
                set(warmups.copyWith(scheme: option));
                return;
              }
              if (option != scheme &&
                  !(await _unlocked(context) && context.mounted)) {
                return;
              }
              // The settings may have changed under the paywall.
              final fresh = cubit.state.settings;
              unawaited(
                cubit.update(fresh.copyWith(warmups: fresh.warmups.toCustom())),
              );
              unawaited(cubit.tipSeen(Tip.autoWarmups));
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                Gap.md,
                Gap.xs,
                Gap.md,
                Gap.md,
              ),
              children: [
                SettingsColumn(
                  children: [
                    ListRowCard(
                      children: [
                        for (final option in WarmupScheme.values)
                          Semantics(
                            inMutuallyExclusiveGroup: true,
                            checked: option == scheme,
                            child: ListRow(
                              leading: RadioMark(selected: option == scheme),
                              title: l10n.warmupSchemeName(option),
                              detail: l10n.warmupSchemeValue(
                                option,
                                warmups.custom,
                              ),
                              trailing: locked && option == WarmupScheme.custom
                                  ? ForgeTag(
                                      l10n.cataloguePremium,
                                      kind: ForgeTagKind.premium,
                                    )
                                  : null,
                              onTap: () => select(option),
                            ),
                          ),
                      ],
                    ),
                    switch (scheme) {
                      WarmupScheme.off => null,
                      WarmupScheme.custom => _CustomSets(
                        steps: warmups.custom,
                        locked: locked,
                        onChanged: (custom) =>
                            set(warmups.copyWith(custom: custom)),
                      ),
                      _ => _Example(scheme, settings.weightUnit),
                    },
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionLabel(l10n.warmupScopeTitle),
                        ForgeSegmentedControl<WarmupScope>(
                          segments: [
                            for (final scope in WarmupScope.values)
                              ForgeSegment(
                                value: scope,
                                label: l10n.warmupScopeLabel(scope),
                              ),
                          ],
                          selected: warmups.scope,
                          onChanged: (scope) =>
                              set(warmups.copyWith(scope: scope)),
                        ),
                      ],
                    ),
                  ].nonNulls.toList(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

Future<bool> _unlocked(BuildContext context) =>
    context.requirePremium(PremiumFeature.warmupAdvanced);

/// A preset's sets on the example lift.
class _Example extends StatelessWidget {
  const _Example(this.scheme, this.unit);

  final WarmupScheme scheme;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = ForgeStyle.of(context);
    return SectionCard.plain(
      title: l10n.warmupExampleText(unit),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.sm,
        children: [
          for (final set in warmupExample(scheme.presetSteps, unit))
            Row(
              spacing: Gap.sm,
              children: [
                _WarmupBubble(l10n),
                Expanded(
                  child: Text(
                    l10n.warmupExampleSetText(set, unit),
                    style: style.data.copyWith(
                      fontSize: 14,
                      color: style.colors.ink,
                    ),
                  ),
                ),
                Text(
                  l10n.warmupPercentOf(set.percent),
                  style: style.data.copyWith(
                    fontSize: 12,
                    color: style.colors.inkMuted,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _WarmupBubble extends StatelessWidget {
  const _WarmupBubble(this.l10n);

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => SetBubble(
    label: warmupMark,
    semanticLabel: l10n.workoutWarmupBubble,
    onTap: null,
    warmup: true,
    small: true,
  );
}

/// The advanced sets, each edited in its row, removed while another is left,
/// and added up to [WarmupLimits.maxSets]. While [locked] the rows are
/// blurred behind a Get Premium prompt, under their sharp title.
class _CustomSets extends StatelessWidget {
  const _CustomSets({
    required this.steps,
    required this.locked,
    required this.onChanged,
  });

  final List<WarmupStep> steps;
  final bool locked;
  final ValueChanged<List<WarmupStep>> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard.plain(
      title: l10n.warmupCustomTitle,
      note: l10n.warmupCustomDetail,
      child: LockedContent(
        locked: locked,
        title: l10n.warmupAdvancedLocked,
        detail: l10n.warmupAdvancedLockedDetail,
        actionLabel: l10n.premiumGet,
        onAction: () =>
            unawaited(context.unlockPremium(PremiumFeature.warmupAdvanced)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Gap.xs,
          children: [
            for (final (i, step) in steps.indexed)
              _StepRow(
                number: i + 1,
                step: step,
                onChanged: (changed) => onChanged([
                  for (final (j, other) in steps.indexed)
                    j == i ? changed : other,
                ]),
                onRemove: steps.length > 1
                    ? () => onChanged([...steps]..removeAt(i))
                    : null,
              ),
            ForgeButton(
              label: l10n.warmupAddSet,
              variant: ForgeButtonVariant.text,
              size: ForgeButtonSize.small,
              leadingIcon: ForgeIcons.add,
              onPressed: steps.length >= WarmupLimits.maxSets
                  ? null
                  : () => onChanged([...steps, nextWarmupStep(steps)]),
            ),
          ],
        ),
      ),
    );
  }
}

/// One advanced set: `Set 1  [− 50 % +]  ×  [− 8 reps +]  ✕`. A typed value
/// outside [WarmupLimits] is not kept.
class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.step,
    required this.onChanged,
    required this.onRemove,
  });

  final int number;
  final WarmupStep step;
  final ValueChanged<WarmupStep> onChanged;

  /// Null for the only set.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = Theme.of(context).textTheme.bodySmall!
        .copyWith(color: ForgeStyle.of(context).colors.inkMuted);
    Widget field({
      required int value,
      required String unit,
      required int min,
      required int max,
      required int increment,
      required ValueChanged<int> onValue,
    }) => Expanded(
      child: StepperField(
        compact: true,
        value: value.toDouble(),
        unit: unit,
        step: increment.toDouble(),
        min: min.toDouble(),
        max: max.toDouble(),
        onChanged: (typed) {
          final next = typed?.round();
          if (next != null && next >= min && next <= max) onValue(next);
        },
      ),
    );
    return Row(
      spacing: Gap.xs,
      children: [
        // A fixed width keeps the steppers of every row aligned.
        SizedBox(
          width: 40,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(l10n.warmupSetNumber(number), style: muted),
          ),
        ),
        field(
          value: step.percent,
          unit: l10n.warmupPercentUnit,
          min: WarmupLimits.minPercent,
          max: WarmupLimits.maxPercent,
          increment: 5,
          onValue: (percent) => onChanged(WarmupStep(percent, step.reps)),
        ),
        Text('×', style: muted),
        field(
          value: step.reps,
          unit: l10n.warmupRepsUnit,
          min: WarmupLimits.minReps,
          max: WarmupLimits.maxReps,
          increment: 1,
          onValue: (reps) => onChanged(WarmupStep(step.percent, reps)),
        ),
        ForgeIconButton(
          icon: ForgeIcons.close,
          label: l10n.warmupRemoveSet,
          onPressed: onRemove,
        ),
      ],
    );
  }
}
