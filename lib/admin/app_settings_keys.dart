import 'package:forge_admin/forge_admin.dart';
import 'package:forge_purchases/paywall.dart';

import '../features/subscription/domain/paywall_benefits.dart';
import '../features/subscription/domain/paywall_layout.dart';

String _layoutLabel(PaywallLayout layout) => switch (layout) {
  PaywallLayout.list => 'list',
  PaywallLayout.cards => 'cards',
  PaywallLayout.single => 'one plan',
};

/// The Remote Config keys the App settings page edits, in page order: the
/// app's Remote Config defaults (`SubscriptionModule.remoteConfigDefaults`
/// and `AppGateModule.remoteConfigDefaults`) and `appSettingsConfig` in
/// `functions/src/config.ts`, kept in step by tests.
final settingGroups = [
  SettingGroup('Paywall', [
    SettingSpec(
      paywallLayoutKey,
      kind: SettingKind.choice,
      appDefault: paywallLayoutDefault,
      description:
          'Paywall layout for new sessions: a list, b cards, c one plan. A '
          'running A/B test sets it for its own users.',
      // The owner's pick: the layout stays editable while its A/B test
      // runs.
      warning: 'A change also reaches users outside its A/B test.',
      choices: {
        for (final layout in PaywallLayout.values)
          layout.code: _layoutLabel(layout),
      },
    ),
    SettingSpec(
      paywallBenefitsKey,
      kind: SettingKind.choice,
      appDefault: paywallBenefitsDefault,
      description:
          'Paywall benefits for new sessions: rows, or a Free / Premium '
          'table. A running A/B test sets it for its own users.',
      warning: 'A change also reaches users outside its A/B test.',
      choices: {
        for (final benefits in PaywallBenefits.values)
          benefits.code: benefits.code,
      },
    ),
  ]),
  const SettingGroup('Update and maintenance', [
    SettingSpec(
      'maintenance',
      kind: SettingKind.toggle,
      appDefault: 'false',
      description: 'Shows the maintenance page on iOS and Android.',
    ),
    SettingSpec(
      'maintenance_message',
      kind: SettingKind.text,
      appDefault: '',
      description:
          'Text on the maintenance page. Empty uses the app’s own text.',
      // forge_functions' `app_settings` MAX_TEXT.
      maxLength: 300,
    ),
    SettingSpec(
      'min_version_ios',
      kind: SettingKind.version,
      appDefault: '',
      description: 'Below this version the iOS app must update.',
    ),
    SettingSpec(
      'min_version_android',
      kind: SettingKind.version,
      appDefault: '',
      description: 'Below this version the Android app must update.',
    ),
    SettingSpec(
      'recommended_version_ios',
      kind: SettingKind.version,
      appDefault: '',
      description: 'Below this version the iOS app offers an update once.',
    ),
    SettingSpec(
      'recommended_version_android',
      kind: SettingKind.version,
      appDefault: '',
      description: 'Below this version the Android app offers an update once.',
    ),
  ]),
];
