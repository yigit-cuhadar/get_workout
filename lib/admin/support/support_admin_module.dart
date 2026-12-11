import 'package:forge_admin/forge_admin.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_it/get_it.dart';

import '../../app/functions_region.dart';
import '../../features/feedback/feedback_module.dart';

/// Registers forge_admin's Support inbox over the users' feedback and the
/// menu's count of New threads.
class SupportAdminModule implements FeatureModule {
  const SupportAdminModule();

  /// The callable that emails a reply: `functions/src/index.ts` exports it.
  static const replyFunction = 'sendSupportReply';

  @override
  void register(GetIt sl) => const SupportInboxAdminModule(
    SupportInboxSetup(
      functionsRegion: functionsRegion,
      feedback: FeedbackModule.collection,
      replyFunction: replyFunction,
      replyFrom: 'getworkout.support@gmail.com',
      replySubject: 'Re: Your message to GetWorkout',
      subtitle: 'Messages from Help & feedback and the review prompt',
    ),
  ).register(sl);
}
