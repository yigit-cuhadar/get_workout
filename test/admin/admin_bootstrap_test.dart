import 'package:flutter_test/flutter_test.dart';
import 'package:forge_admin/forge_admin.dart';
import 'package:forge_app_gate/forge_app_gate.dart';
import 'package:forge_purchases/paywall.dart';
import 'package:get_workout/admin/admin_bootstrap.dart';
import 'package:get_workout/admin/admin_router.dart';
import 'package:get_workout/app/functions_region.dart';
import 'package:get_workout/app/remote_config_fetch.dart';
import 'package:get_workout/features/exercises/domain/content_rules.dart';
import 'package:get_workout/features/subscription/subscription_module.dart';

void main() {
  test('the users pages call the deployed callables by name', () {
    expect(usersSetup.functionsRegion, functionsRegion);
    expect(
      [
        usersSetup.listFunction,
        usersSetup.findFunction,
        usersSetup.getFunction,
        usersSetup.grantPremiumFunction,
        usersSetup.revokePremiumFunction,
        usersSetup.setAdminFunction,
        usersSetup.deleteFunction,
      ],
      [
        'adminListUsers',
        'adminFindUser',
        'adminGetUser',
        'adminGrantPremium',
        'adminRevokePremium',
        'adminSetAdmin',
        'adminDeleteUser',
      ],
    );
  });

  test('announcements call the deployed callables by name', () {
    expect(announcementsSetup.functionsRegion, functionsRegion);
    expect(announcementsSetup.sendFunction, 'sendAnnouncement');
    expect(announcementsSetup.cancelFunction, 'cancelAnnouncement');
    expect(announcementsSetup.languages, languages);
    expect(announcementsSetup.languages.first, 'en');
  });

  test('the panel is named GetWorkout and opens on the dashboard', () {
    expect(adminPanel.name, 'GetWorkout');
    expect(adminPanel.grantedBy, 'tool/set_admin.sh');
    expect(adminPanel.home, AdminRoutes.dashboard);
  });

  group('app settings', () {
    final specs = appSettingsSetup.specs;

    test('call the deployed callables by name', () {
      expect(appSettingsSetup.functionsRegion, functionsRegion);
      expect(
        [
          appSettingsSetup.getFunction,
          appSettingsSetup.publishFunction,
          appSettingsSetup.historyFunction,
        ],
        ['appSettingsGet', 'appSettingsPublish', 'appSettingsHistory'],
      );
      // The app's release fetch interval, which the panel promises.
      expect(appSettingsSetup.fetchInterval, remoteConfigFetchInterval);
      expect(remoteConfigFetchInterval, const Duration(hours: 12));
    });

    test("edit the app's Remote Config keys with its defaults", () {
      final appDefaults = {
        ...SubscriptionModule.remoteConfigDefaults,
        ...AppGateModule.remoteConfigDefaults,
      };
      expect(
        {for (final spec in specs) spec.key: spec.appDefault},
        {
          for (final MapEntry(:key, :value) in appDefaults.entries)
            key: '$value',
        },
      );
    });

    test('check each key as the functions do', () {
      expect(
        {for (final spec in specs) spec.key: spec.kind},
        {
          'paywall_layout': SettingKind.choice,
          'maintenance': SettingKind.toggle,
          'maintenance_message': SettingKind.text,
          'min_version_ios': SettingKind.version,
          'min_version_android': SettingKind.version,
          'recommended_version_ios': SettingKind.version,
          'recommended_version_android': SettingKind.version,
        },
      );
      expect(specs.first.choices.keys, [
        for (final layout in PaywallLayout.values) layout.code,
      ]);
      expect(specs.first.choices.values, ['list', 'cards', 'one plan']);
      expect(specs[2].maxLength, 300);
      expect(
        [for (final group in appSettingsSetup.groups) group.title],
        ['Paywall', 'Update and maintenance'],
      );
    });
  });

  test('the dashboard reads the stored reports and calls the callables', () {
    expect(dashboardSetup.functionsRegion, functionsRegion);
    expect(dashboardSetup.collection, 'dashboard');
    expect(dashboardSetup.rangeFunction, 'dashboardRange');
    expect(dashboardSetup.refreshFunction, 'dashboardRefresh');
    // `dashboardConfig.funnel` in functions/src/config.ts.
    expect(
      [for (final step in dashboardSetup.funnel) (step.field, step.tile?.name)],
      [
        ('onboardingComplete', 'onboardingCompleted'),
        ('firstWorkout', 'firstWorkout'),
        ('paywallSeen', null),
      ],
    );
    expect(
      [for (final tile in dashboardSetup.tiles) (tile.name, tile.label)],
      [
        ('dailyActiveUsers', 'Daily active users'),
        ('monthlyActiveUsers', 'Monthly active users'),
        ('newUsers', 'New users'),
        ('onboardingCompleted', 'Onboarding completed'),
        ('firstWorkout', 'First workout'),
        ('workoutsCompleted', 'Workouts completed'),
        ('trialStarts', 'Trial starts'),
        ('paidConversion', 'Paid conversion'),
        ('mrr', 'MRR'),
        ('crashFreeUsers', 'Crash-free users'),
      ],
    );
  });

  test("the dashboard's paywall test labels every layout", () {
    final test = dashboardSetup.paywallTest!;
    expect(test.key, 'paywall_layout');
    // `dashboardConfig.paywallTest` in functions/src/config.ts.
    expect(test.arms, {'a': 'A · List', 'b': 'B · Cards', 'c': 'C · Single'});
    expect(test.arms.keys, [
      for (final layout in PaywallLayout.values) layout.code,
    ]);
    expect(test.plans, {'yearly': 'Yearly', 'monthly': 'Monthly'});
  });
}
