import 'package:material_ui/material_ui.dart';

/// What a premium call to action does: the subscription feature's paywall.
class PremiumPrompt {
  const PremiumPrompt(
    this.show, {
    Future<bool> Function(BuildContext)? showProgramLimit,
    Future<bool> Function(BuildContext)? showMuscleVolume,
  }) : showProgramLimit = showProgramLimit ?? show,
       showMuscleVolume = showMuscleVolume ?? show;

  /// Completes with whether the user has Premium afterwards.
  final Future<bool> Function(BuildContext context) show;

  /// [show] for a free user who met the program limit.
  final Future<bool> Function(BuildContext context) showProgramLimit;

  /// [show] for a free user's tap on the muscles locked beyond the three
  /// busiest.
  final Future<bool> Function(BuildContext context) showMuscleVolume;
}
