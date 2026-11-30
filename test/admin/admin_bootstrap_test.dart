import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/admin/admin_bootstrap.dart';
import 'package:forge_admin/forge_admin.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/admin/admin_router.dart';
import 'package:get_workout/admin/announcement_destinations.dart';
import 'package:get_workout/app/router.dart';
import 'package:get_workout/app/functions_region.dart';
import 'package:get_workout/features/exercises/domain/content_rules.dart';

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

  test('announcements open Today by default, or the app\'s routes', () {
    expect(announcementsSetup.opens, 'Today');
    expect(announcementsSetup.destinations, announcementDestinations);
    final byLabel = {
      for (final destination in announcementDestinations)
        destination.label: destination,
    };
    String link(String label, [String? id]) => byLabel[label]!.linkTo(id);
    expect(link('Programs'), Routes.programs);
    expect(link('Program generator'), Routes.programGenerator);
    expect(link('Premium (paywall)'), Routes.paywall);
    expect(link('Progress'), Routes.progress);
    expect(link('An exercise', 'ex_squat'), Routes.exercise('ex_squat'));
    expect(link('A catalogue program', 'p 1'), Routes.catalogueProgram('p 1'));
    for (final destination in announcementDestinations) {
      final path = destination.linkTo(destination.needsItem ? 'x' : null);
      expect(isAppLink(path), isTrue, reason: path);
    }
  });

  test('a search matches label or id, ignoring case, by label', () {
    const items = [
      AnnouncementItem(id: 'ex_squat', label: 'Squat'),
      AnnouncementItem(id: 'ex_bench', label: 'Bench Press'),
      AnnouncementItem(id: 'ex_front_squat', label: 'front Squat'),
    ];
    expect(matchingItems(items, '').map((i) => i.label), [
      'Bench Press',
      'front Squat',
      'Squat',
    ]);
    expect(matchingItems(items, ' SQUAT ').map((i) => i.id), [
      'ex_front_squat',
      'ex_squat',
    ]);
    expect(matchingItems(items, 'ex_bench').single.label, 'Bench Press');
    expect(
      matchingItems([
        for (var i = 0; i < 30; i++) AnnouncementItem(id: '$i', label: '$i'),
      ], ''),
      hasLength(announcementSearchLimit),
    );
  });

  test('the panel is named GetWorkout and opens on the dashboard', () {
    expect(adminPanel.name, 'GetWorkout');
    expect(adminPanel.grantedBy, 'tool/set_admin.sh');
    expect(adminPanel.home, AdminRoutes.dashboard);
  });
}
