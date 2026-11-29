import 'package:forge_support/forge_support.dart';

import '../../../l10n/app_localizations.dart';

/// The feedback form's text, taken from the app's localizations.
FeedbackStrings localizedFeedbackStrings(AppLocalizations l10n) =>
    FeedbackStrings(
      title: l10n.profileFeedback,
      message: l10n.feedbackMessage,
      messageHint: l10n.feedbackMessageHint,
      email: l10n.feedbackEmail,
      note: l10n.feedbackNote,
      send: l10n.feedbackSend,
      sent: l10n.feedbackSent,
      failed: l10n.feedbackFailed,
      offline: l10n.errorNetwork,
      emptyMessage: l10n.feedbackErrorMessage,
      badEmail: l10n.feedbackErrorEmail,
    );
