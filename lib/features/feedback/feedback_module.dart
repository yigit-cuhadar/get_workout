import 'dart:async';

import 'package:forge_core/forge_core.dart';
import 'package:forge_review/forge_review.dart';
import 'package:forge_support/forge_support.dart';
import 'package:get_it/get_it.dart';

import '../analytics/domain/analytics.dart';

/// Registers forge_support's feedback form, with messages in [path].
/// Needs `AuthModule` for the current user and forge_device's
/// `DeviceModule`.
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

  /// The id of each user's feedback collection, which the admin panel's
  /// support inbox reads as a collection group. It must match
  /// `firestore.rules` (`match /feedback/{id}` and the collection-group
  /// match), `firestore.indexes.json` and `THREAD_PATH` in
  /// `threads` in `functions/src/config.ts`.
  static const collection = 'feedback';

  /// User [uid]'s feedback collection.
  static String path(String uid) => 'users/$uid/$collection';

  static void _sent() => unawaited(sl<Analytics>().feedbackSend());

  @override
  void register(GetIt sl) =>
      const FeedbackFormModule(feedback: path, onSent: _sent).register(sl);
}
