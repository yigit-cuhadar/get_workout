import 'package:material_ui/material_ui.dart';
import 'package:forge_account/forge_account.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/legal_links.dart';
import '../../../app/router.dart';
import '../../../core/open_link.dart';
import '../../../l10n/app_localizations.dart';
import 'account_strings.dart';

/// Profile's last group, Help and privacy: Help & feedback, then
/// `forge_account`'s analytics consent switch and the privacy policy.
/// Needs [ConsentCubit] above it.
class HelpPrivacySection extends StatelessWidget {
  const HelpPrivacySection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PrivacySection(
      strings: localizedPrivacyStrings(l10n),
      leading: [
        ListRow(
          title: l10n.profileFeedback,
          detail: l10n.profileFeedbackDetail,
          end: ListRowEnd.chevron,
          onTap: () => context.go(Routes.profileFeedback),
        ),
      ],
      onPolicy: () => _openPolicy(context),
    );
  }

  Future<void> _openPolicy(BuildContext context) async {
    final failed = AppLocalizations.of(context).linkOpenFailed;
    if (await openLink(LegalLinks.privacy)) return;
    if (context.mounted) {
      showForgeSnackbar(context, message: failed, error: true);
    }
  }
}
