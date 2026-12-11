import { initializeApp } from "firebase-admin/app";
import { setGlobalOptions } from "firebase-functions/v2";
import {
  adminDeleteUserFunction,
  adminFindUserFunction,
  adminGetUserFunction,
  adminGrantPremiumFunction,
  adminListUsersFunction,
  adminRevokePremiumFunction,
  adminSetAdminFunction,
  adminSyncPremiumFunction,
  appSettingsGetFunction,
  appSettingsHistoryFunction,
  appSettingsPublishFunction,
  cancelAnnouncementFunction,
  dashboardBillingFunction,
  dashboardNightlyFunction,
  dashboardRangeFunction,
  dashboardRefreshFunction,
  deleteAccountFunction,
  guestCleanupFunction,
  revenueCatWebhookFunction,
  sendAnnouncementFunction,
  sendScheduledAnnouncementFunction,
  sendSupportReplyFunction,
} from "forge_functions";

import {
  REGION,
  adminUsersConfig,
  announcementsConfig,
  appSettingsConfig,
  dashboardConfig,
  deleteAccountConfig,
  guestCleanupConfig,
  revenueCatWebhookConfig,
  supportReplyConfig,
} from "./config";

initializeApp();
setGlobalOptions({ region: REGION });

// One export per function. The shared ones are the forge's, configured in
// `config.ts`; the generator's are the app's own, each in a file.
export const appSettingsGet = appSettingsGetFunction(appSettingsConfig);
export const appSettingsHistory = appSettingsHistoryFunction(appSettingsConfig);
export const appSettingsPublish = appSettingsPublishFunction(appSettingsConfig);
export const cancelAnnouncement = cancelAnnouncementFunction(announcementsConfig);
export const dashboardBilling = dashboardBillingFunction(dashboardConfig);
export const dashboardNightly = dashboardNightlyFunction(dashboardConfig);
export const dashboardRange = dashboardRangeFunction(dashboardConfig);
export const dashboardRefresh = dashboardRefreshFunction(dashboardConfig);
export const deleteAccount = deleteAccountFunction(deleteAccountConfig);
export { generateProgram } from "./generator/generate_program";
export { generatorRulesCheck } from "./generator/generator_rules_check";
export { generatorRulesGet } from "./generator/generator_rules_get";
export { generatorRulesHistory } from "./generator/generator_rules_history";
export { generatorRulesPublish } from "./generator/generator_rules_publish";
export const guestCleanupNightly = guestCleanupFunction(guestCleanupConfig);
export const revenueCatWebhook = revenueCatWebhookFunction(
  revenueCatWebhookConfig,
);
export const sendAnnouncement = sendAnnouncementFunction(announcementsConfig);
export const sendScheduledAnnouncement =
  sendScheduledAnnouncementFunction(announcementsConfig);
export const sendSupportReply = sendSupportReplyFunction(supportReplyConfig);
export const adminDeleteUser = adminDeleteUserFunction(adminUsersConfig);
export const adminFindUser = adminFindUserFunction(adminUsersConfig);
export const adminGetUser = adminGetUserFunction(adminUsersConfig);
export const adminGrantPremium = adminGrantPremiumFunction(adminUsersConfig);
export const adminListUsers = adminListUsersFunction(adminUsersConfig);
export const adminRevokePremium = adminRevokePremiumFunction(adminUsersConfig);
export const adminSetAdmin = adminSetAdminFunction(adminUsersConfig);
export const adminSyncPremium = adminSyncPremiumFunction(adminUsersConfig);
