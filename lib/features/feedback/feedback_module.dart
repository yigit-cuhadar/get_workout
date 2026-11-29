import 'dart:async';

import 'package:forge_core/forge_core.dart';
import 'package:forge_review/forge_review.dart';
import 'package:forge_support/forge_support.dart';
import 'package:get_it/get_it.dart';

import '../analytics/domain/analytics.dart';

/// Registers forge_support's feedback form, with messages in
/// `users/{uid}/feedback`. Needs `AuthModule` for the current user and the
/// app's `DeviceDetailsSource` (`bootstrap`).
class FeedbackModule implements FeatureModule {
  const FeedbackModule();

  /// When the review prompt asks: first after the second finished workout
  /// or on the third different day the app is opened, whichever comes
  /// first; later after a workout with a new record at least 30 days on;
  /// once per version.
  static const reviewRules = ReviewRules(
    firstAfterEvents: 2,
    firstAfterDays: 3,
    cooldown: Duration(days: 30),
  );

  static String _feedback(String uid) => 'users/$uid/feedback';

  static void _sent() => unawaited(sl<Analytics>().feedbackSend());

  @override
  void register(GetIt sl) =>
      const FeedbackFormModule(feedback: _feedback, onSent: _sent).register(sl);
}
