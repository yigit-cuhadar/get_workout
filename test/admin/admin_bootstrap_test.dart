import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/admin/admin_bootstrap.dart';
import 'package:get_workout/admin/admin_router.dart';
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

  test('the panel is named GetWorkout and opens on the dashboard', () {
    expect(adminPanel.name, 'GetWorkout');
    expect(adminPanel.grantedBy, 'tool/set_admin.sh');
    expect(adminPanel.home, AdminRoutes.dashboard);
  });
}
