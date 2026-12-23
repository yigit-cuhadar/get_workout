import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/domain/user_settings.dart';
import '../../subscription/presentation/premium.dart';
import '../domain/progression.dart';
import '../domain/progression_card.dart';
import '../domain/progression_step.dart';
import '../domain/set_logging.dart';
import '../domain/workout.dart';
import 'widgets/progression_card.dart';
import 'workout_editor.dart';
import 'workout_text.dart';

/// The card of exercise [index] about today's target, as [card] says: the
/// suggestion, the note of auto-filled targets or the free user's locked
/// card. In a superset or circuit its text begins with [letter], the
/// exercise's place there.
class ProgressionView extends StatelessWidget {
  const ProgressionView({
    super.key,
    required this.card,
    required this.exercise,
    required this.index,
    required this.running,
    required this.unit,
    required this.letter,
  });

  final ProgressionCard card;
  final WorkoutExercise exercise;
  final int index;
  final RunningWorkout running;
  final WeightUnit unit;
  final String? letter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offer = card.offer;
    String led(String text) =>
        letter == null ? text : '$letter${l10n.partSeparator}$text';
    return switch (card.kind) {
      ProgressionCardKind.suggest => ProgressionSuggestion(
        title: led(
          l10n.progressionTodayText(offer.target, exercise.loggingType, unit),
        ),
        reason: l10n.progressionReasonText(offer.target),
        stepLabel: exercise.loggingType.logsLoad
            ? l10n.progressionStepChip(
                l10n.liftedWeightText(offer.step.kg, unit),
              )
            : null,
        onStep: () => unawaited(_pickStep(context)),
        onUse: () => running.useProgression(index),
        onNotToday: () => running.hideProgression(index),
      ),
      ProgressionCardKind.autofilled => ProgressionAutofilled(
        text: led(
          offer.target.reason == ProgressionReason.deload
              ? l10n.progressionLowered
              : l10n.progressionRaised,
        ),
        onUndo: () => running.undoProgression(index),
      ),
      ProgressionCardKind.locked => ProgressionLocked(
        title: led(l10n.progressionLockedTitle),
        onSeePremium: () => context.unlockPremium(PremiumFeature.progression),
        onClose: running.dismissProgressionLock,
      ),
    };
  }

  Future<void> _pickStep(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final offer = card.offer;
    final picked = offer.step.source == StepSource.picked
        ? offer.step.kg
        : null;
    final choices = [
      const _Step.automatic(),
      for (final kg in stepChoices(unit)) _Step.preset(kg),
      const _Step.other(),
    ];
    final selected = picked == null
        ? choices.first
        : choices.firstWhere(
            (choice) => choice.matches(picked),
            orElse: () => choices.last,
          );
    final choice = await showChoiceSheet<_Step>(
      context,
      title: l10n.progressionStepTitle(exercise.name),
      subtitle: l10n.progressionStepNote,
      values: choices,
      selected: selected,
      labelOf: (step) => switch (step.kind) {
        _StepKind.automatic => l10n.progressionStepAutomatic,
        _StepKind.preset => l10n.liftedWeightText(step.kg!, unit),
        _StepKind.other => l10n.progressionStepOther,
      },
      detailOf: (step) => switch (step.kind) {
        _StepKind.automatic => _automaticText(l10n, offer.automatic),
        _StepKind.other when selected == step && picked != null =>
          l10n.liftedWeightText(picked, unit),
        _ => null,
      },
      form: ChoiceListForm.stacked,
    );
    if (choice == null || !context.mounted) return;
    switch (choice.kind) {
      case _StepKind.automatic:
        await _save(context, null);
      case _StepKind.preset:
        await _save(context, choice.kg);
      case _StepKind.other:
        await _typeStep(context, picked);
    }
  }

  /// Saves the pick; the chip follows the account, so a failure only says so.
  Future<void> _save(BuildContext context, double? kg) async {
    final message = AppLocalizations.of(context).settingsSaveFailed;
    if (await running.pickProgressionStep(index, kg) || !context.mounted) {
      return;
    }
    showForgeSnackbar(context, message: message, error: true);
  }

  Future<void> _typeStep(BuildContext context, double? picked) async {
    final l10n = AppLocalizations.of(context);
    final bounds = switch (unit) {
      WeightUnit.kg => const NumberBounds(0.25, 50, decimals: 2),
      WeightUnit.lb => const NumberBounds(0.5, 100, decimals: 2),
    };
    String text(double value) => l10n.liftedWeightText(unit.toKg(value), unit);
    final result = await showNumberSheet(
      context,
      title: l10n.progressionStepLabel,
      label: l10n.progressionStepLabel,
      unit: l10n.weightUnitLabel(unit),
      bounds: bounds,
      error: l10n.progressionStepError(text(bounds.min), text(bounds.max)),
      value: picked == null ? null : unit.fromKg(picked),
      clearLabel: l10n.progressionStepAutomatic,
      saveLabel: l10n.save,
    );
    if (result == null) return;
    final value = result.value;
    if (!context.mounted) return;
    await _save(context, value == null ? null : unit.toKg(value));
  }

  String _automaticText(AppLocalizations l10n, ProgressionStep step) {
    final weight = l10n.liftedWeightText(step.kg, unit);
    return switch (step.source) {
      StepSource.log => l10n.progressionStepFromLog(weight),
      StepSource.exercise => l10n.progressionStepFromExercise(weight),
      _ => l10n.progressionStepFromEquipment(weight),
    };
  }
}

enum _StepKind { automatic, preset, other }

/// A row of the weight step sheet.
class _Step {
  const _Step.automatic() : kind = _StepKind.automatic, kg = null;
  const _Step.preset(double this.kg) : kind = _StepKind.preset;
  const _Step.other() : kind = _StepKind.other, kg = null;

  final _StepKind kind;
  final double? kg;

  bool matches(double picked) =>
      kind == _StepKind.preset && (kg! - picked).abs() < 0.005;
}
