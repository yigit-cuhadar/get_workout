/// The callables the panel calls, as `functions/src/` exports them.
abstract final class AdminFunctions {
  static const listUsers = 'adminListUsers';
  static const findUser = 'adminFindUser';
  static const getUser = 'adminGetUser';
  static const grantPremium = 'adminGrantPremium';
  static const revokePremium = 'adminRevokePremium';
  static const syncPremium = 'adminSyncPremium';
  static const setAdmin = 'adminSetAdmin';
  static const deleteUser = 'adminDeleteUser';
  static const sendAnnouncement = 'sendAnnouncement';
  static const cancelAnnouncement = 'cancelAnnouncement';
  static const appSettingsGet = 'appSettingsGet';
  static const appSettingsPublish = 'appSettingsPublish';
  static const appSettingsHistory = 'appSettingsHistory';
  static const dashboardRange = 'dashboardRange';
  static const dashboardRefresh = 'dashboardRefresh';
  static const dashboardBilling = 'dashboardBilling';
}
