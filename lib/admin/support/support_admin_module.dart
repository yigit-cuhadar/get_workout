import 'package:forge_core/forge_core.dart';
import 'package:forge_support/forge_support.dart';
import 'package:get_it/get_it.dart';

import '../../app/functions_region.dart';
import '../../features/feedback/feedback_module.dart';

/// Registers forge_support's Support inbox over the users' feedback and the
/// menu's count of New threads.
class SupportAdminModule implements FeatureModule {
  const SupportAdminModule();

  /// The callable that emails a reply: `functions/src/index.ts` exports it.
  static const replyFunction = 'sendSupportReply';

  @override
  void register(GetIt sl) => const SupportInboxModule(
    feedback: FeedbackModule.collection,
    replyFunction: replyFunction,
    functionsRegion: functionsRegion,
  ).register(sl);
}
