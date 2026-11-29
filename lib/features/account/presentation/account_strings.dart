import 'package:forge_account/forge_account.dart';

import '../../../l10n/app_localizations.dart';

/// The delete-account page's text, with what GetWorkout deletes.
DeleteAccountStrings localizedDeleteAccountStrings(AppLocalizations l10n) =>
    DeleteAccountStrings(
      removes: (email) => [
        l10n.deleteItemProfile,
        l10n.deleteItemTraining,
        l10n.deleteItemBody,
        if (email != null) l10n.deleteItemSignIn(email),
      ],
      notes: [l10n.deleteDeviceNote, l10n.deleteSubscriptionNote],
      title: l10n.accountDelete,
      guestTitle: l10n.accountDeleteGuest,
      intro: l10n.deleteIntro,
      after: l10n.deleteAfter,
      almostDone: l10n.deleteAlmostDone,
      finish: l10n.deleteFinish,
      confirmTitle: l10n.deleteConfirmTitle,
      confirmBody: l10n.deleteConfirmBody,
      confirmAppleBody: l10n.deleteConfirmAppleBody,
      confirm: l10n.deleteConfirm,
      cancel: l10n.cancel,
      signInTitle: l10n.deletePasswordTitle,
      passwordBody: l10n.deletePasswordBody,
      signInBody: l10n.deleteSignInBody,
      signInGoogleBody: l10n.deleteSignInGoogleBody,
      signInAppleBody: l10n.deleteSignInAppleBody,
      signInOr: l10n.deleteSignInOr,
      password: l10n.authPassword,
      continueWithGoogle: l10n.authContinueWithGoogle,
      continueWithApple: l10n.authContinueWithApple,
      signingIn: l10n.authSigningIn,
      unavailable: l10n.deleteUnavailable,
      offline: l10n.deleteOffline,
      passwordWrong: l10n.deletePasswordWrong,
      otherAccount: l10n.deleteOtherAccount,
      tooManyRequests: l10n.authErrorTooManyRequests,
      failed: l10n.deleteFailed,
    );

/// Help and privacy's text.
PrivacyStrings localizedPrivacyStrings(AppLocalizations l10n) => PrivacyStrings(
  title: l10n.helpPrivacyHeader,
  shareUsage: l10n.privacyShareUsage,
  shareUsageInfo: l10n.privacyShareUsageInfo,
  policy: l10n.privacyPolicy,
  saveFailed: l10n.privacySaveFailed,
);
