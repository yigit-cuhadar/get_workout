import assert from "node:assert/strict";
import { describe, test } from "node:test";

import {
  announcementsConfig,
  appSettingsConfig,
  dashboardConfig,
  deleteAccountConfig,
  guestCleanupConfig,
  supportReplyConfig,
} from "./config";

// The values the app, the panel and the stores already depend on; a change
// here is a change of behaviour, not of configuration.
describe("config", () => {
  test("announcements reach the app's topics and channel", () => {
    assert.equal(announcementsConfig.topicPrefix, "announcements");
    assert.equal(announcementsConfig.androidChannel, "workout");
    assert.equal(announcementsConfig.taskFunction, "sendScheduledAnnouncement");
  });

  test("support replies come from the support address", () => {
    assert.equal(supportReplyConfig.from, "getworkout.support@gmail.com");
    assert.equal(supportReplyConfig.subject, "Re: Your message to GetWorkout");
  });

  test("Apple revocation uses the app's team, key and client", () => {
    const { teamId, keyId, clientId } = deleteAccountConfig.apple;
    assert.deepEqual(
      { teamId, keyId, clientId },
      {
        teamId: "A8J42TV74R",
        keyId: "W3KP8AP8K2",
        clientId: "com.getworkout.app",
      },
    );
  });

  test("guests are kept 90 days", () => {
    assert.equal(guestCleanupConfig.retentionDays, 90);
  });

  test("the panel edits exactly the app's Remote Config defaults", () => {
    assert.deepEqual(appSettingsConfig.keys, {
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
    });
  });

  test("the dashboard counts the paywall test's arms as the app logs them", () => {
    assert.deepEqual(dashboardConfig.paywallTest, {
      viewEvent: "paywall_view",
      purchaseEvent: "paywall_purchase",
      armParam: "layout",
      planParam: "plan",
      arms: ["a", "b", "c"],
      plans: ["yearly", "monthly"],
    });
  });
});
