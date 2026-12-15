import {
  AccountData,
  AdminUsersConfig,
  AnnouncementsConfig,
  AppSettingsConfig,
  DashboardConfig,
  DeleteAccountConfig,
  GuestCleanupConfig,
  RevenueCatProject,
  RevenueCatWebhookConfig,
  SupportReplyConfig,
} from "forge_functions";

import { workoutMetrics } from "./dashboard/metrics";
import { workoutExtras } from "./users/extras";

/**
 * The one region every function is deployed to, next to Firestore's `eur3`.
 * The app calls callables in the same region
 * (`functionsRegion`, `lib/app/functions_region.dart`).
 */
export const REGION = "europe-west1";

/**
 * The owner's zone: the nightly runs' clock, and the days revenue events
 * and crashes are counted in (Analytics counts in its property's zone).
 */
export const TIME_ZONE = "Europe/Istanbul";

/**
 * GetWorkout's RevenueCat project. Every Premium product is attached to
 * the `premium` entitlement. The secret is an API v2 key with
 * `charts_metrics:overview:read`, `customer_information:customers:read_write`
 * and `customer_information:subscriptions:read`.
 */
const revenueCat: RevenueCatProject = {
  projectId: "proj994e814e",
  entitlement: "premium",
  entitlementId: "entl0606b46fbd",
  apiKeySecret: "REVENUECAT_API_KEY",
};

/** Everything of a user's, as `deleteAccount` deletes it. */
const account: AccountData = {
  userDocument: (uid) => `users/${uid}`,
  userFiles: (uid) => `users/${uid}/`,
  entitlements: "entitlements",
  revenueEvents: "revenueEvents",
};

const devices = (uid: string) => `users/${uid}/devices`;

export const deleteAccountConfig: DeleteAccountConfig = {
  region: REGION,
  account,
  // The .p8 of key W3KP8AP8K2 is the secret.
  apple: {
    teamId: "A8J42TV74R",
    keyId: "W3KP8AP8K2",
    clientId: "com.getworkout.app",
    keySecret: "APPLE_SIGN_IN_KEY",
  },
};

/** A guest unused 90 days is deleted (owner's pick), every night. */
export const guestCleanupConfig: GuestCleanupConfig = {
  region: REGION,
  account,
  retentionDays: 90,
  schedule: "30 3 * * *",
  timeZone: TIME_ZONE,
};

export const revenueCatWebhookConfig: RevenueCatWebhookConfig = {
  region: REGION,
  revenueCat,
  data: account,
  authorizationSecret: "REVENUECAT_WEBHOOK_AUTHORIZATION",
};

/**
 * The app follows `announcements_<locale>` and its Premium state's topic
 * (FollowAnnouncements); its languages are `languages`.
 */
export const announcementsConfig: AnnouncementsConfig = {
  region: REGION,
  locales: [
    "en", "tr", "es", "de", "fr", "pt", "it", "ja", "ko",
    "zh-Hant", "pl", "nl", "ar", "he", "id", "vi", "th",
    "sv", "da", "nb", "cs", "ro", "uk", "hu", "zh-Hans", "ru",
    "ca", "hr", "sk", "el", "fi", "hi", "ms",
  ],
  topicPrefix: "announcements",
  androidChannel: "workout",
  collection: "announcements",
  devices,
  taskFunction: "sendScheduledAnnouncement",
};

/** The subject is the T1 board's. */
export const supportReplyConfig: SupportReplyConfig = {
  region: REGION,
  from: "getworkout.support@gmail.com",
  subject: "Re: Your message to GetWorkout",
  quoteIntro: "You wrote:",
  threads: { parent: "users", collection: "feedback" },
  passwordSecret: "SUPPORT_GMAIL_APP_PASSWORD",
};

/**
 * The keys the panel edits: the app's Remote Config defaults
 * (`SubscriptionModule.remoteConfigDefaults`,
 * `AppGateModule.remoteConfigDefaults`).
 */
export const appSettingsConfig: AppSettingsConfig = {
  region: REGION,
  keys: {
    paywall_layout: {
      kind: "choice",
      valueType: "STRING",
      choices: ["a", "b", "c"],
    },
    paywall_benefits: {
      kind: "choice",
      valueType: "STRING",
      choices: ["rows", "table"],
    },
    maintenance: { kind: "boolean", valueType: "BOOLEAN" },
    maintenance_message: { kind: "text", valueType: "STRING" },
    min_version_ios: { kind: "version", valueType: "STRING" },
    min_version_android: { kind: "version", valueType: "STRING" },
    recommended_version_ios: { kind: "version", valueType: "STRING" },
    recommended_version_android: { kind: "version", valueType: "STRING" },
  },
};

export const adminUsersConfig: AdminUsersConfig = {
  region: REGION,
  revenueCat,
  account,
  devices,
  extras: workoutExtras,
};

/**
 * RevenueCat has one project, so only prod takes its overview; dev's
 * panel would otherwise show production revenue as its own. The nightly
 * refresh runs after the night's Analytics export.
 */
export const dashboardConfig: DashboardConfig = {
  region: REGION,
  timeZone: TIME_ZONE,
  schedule: "0 9 * * *",
  projects: {
    "getworkout-dev": {
      analytics: "analytics_565325900",
      environments: ["PRODUCTION", "SANDBOX"],
      revenue: false,
    },
    "getworkout-prod": {
      analytics: "analytics_565341735",
      environments: ["PRODUCTION"],
      revenue: true,
    },
  },
  location: "EU",
  crashlyticsTables: ["com_getworkout_app_IOS", "com_getworkout_app_ANDROID"],
  funnel: [
    {
      field: "onboardingComplete",
      event: "onboarding_complete",
      tile: "onboardingCompleted",
    },
    {
      field: "firstWorkout",
      event: "first_workout_complete",
      tile: "firstWorkout",
    },
    { field: "paywallSeen", event: "paywall_view" },
  ],
  // The paywall A/B test on Remote Config's paywall_layout, as the app
  // logs it (`lib/features/analytics/domain/analytics.dart`).
  paywallTest: {
    viewEvent: "paywall_view",
    purchaseEvent: "paywall_purchase",
    armParam: "layout",
    planParam: "plan",
    arms: ["a", "b", "c"],
    plans: ["yearly", "monthly"],
  },
  metrics: workoutMetrics,
  revenueCat,
  revenueEvents: account.revenueEvents,
  collections: { dashboard: "dashboard", revenueSnapshots: "dashboardRevenue" },
};
