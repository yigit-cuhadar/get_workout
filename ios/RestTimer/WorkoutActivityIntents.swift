import AppIntents
import Foundation

/// What a button on the Live Activity does, to the rest or to a timed
/// set's stopwatch; the names are Dart's (LockScreenRestAction).
enum RestAction: String {
  case shorten, extend, skip, pause, resume, stop
}

/// Where the buttons' intents go. Compiled into both targets: the
/// extension draws the buttons, and as Live Activity intents they run in
/// the app's process, where the Runner sets [handler] at launch to hand
/// them to forge_live_activity (AppDelegate.swift); the extension, which
/// cannot link the plugin, never sets it.
enum RestActions {
  @MainActor static var handler: ((RestAction) async -> Void)?

  @MainActor static func perform(_ action: RestAction) async {
    await handler?(action)
  }
}

@available(iOS 17.0, *)
struct ShortenRestIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Shorten rest"
  static let isDiscoverable = false

  func perform() async throws -> some IntentResult {
    await RestActions.perform(.shorten)
    return .result()
  }
}

@available(iOS 17.0, *)
struct ExtendRestIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Extend rest"
  static let isDiscoverable = false

  func perform() async throws -> some IntentResult {
    await RestActions.perform(.extend)
    return .result()
  }
}

@available(iOS 17.0, *)
struct SkipRestIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Skip rest"
  static let isDiscoverable = false

  func perform() async throws -> some IntentResult {
    await RestActions.perform(.skip)
    return .result()
  }
}

@available(iOS 17.0, *)
struct PauseTimerIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Pause timed set"
  static let isDiscoverable = false

  func perform() async throws -> some IntentResult {
    await RestActions.perform(.pause)
    return .result()
  }
}

@available(iOS 17.0, *)
struct ResumeTimerIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Resume timed set"
  static let isDiscoverable = false

  func perform() async throws -> some IntentResult {
    await RestActions.perform(.resume)
    return .result()
  }
}

@available(iOS 17.0, *)
struct StopTimerIntent: LiveActivityIntent {
  static let title: LocalizedStringResource = "Stop timed set"
  static let isDiscoverable = false

  func perform() async throws -> some IntentResult {
    await RestActions.perform(.stop)
    return .result()
  }
}
