import Foundation

/// The workout in progress as the Live Activity shows it: the content of
/// forge_live_activity's activity, as JSON from
/// lib/features/workout/data/ios_workout_lock_screen.dart (dates in
/// milliseconds since the epoch). Compiled into both the Runner, which
/// moves a rest when a button is pressed (AppDelegate.swift), and the
/// RestTimer extension, which draws it. Every text comes from the app, in
/// the user's language.
struct WorkoutActivityContent: Codable, Hashable {
  /// Shown where no set is left to do.
  var name: String
  /// The elapsed time counts up from it.
  var startedAt: Date
  /// The set to do now; nil when every set is done.
  var set: SetToDo?
  /// The running rest; shown until its end only (the activity's stale
  /// date), so the workout shows again by itself when the app cannot
  /// update it then.
  var rest: Rest?
  /// The stopwatch of a timed set; shown instead of the rest and the set to
  /// do until it stops.
  var timer: SetTimer?

  struct SetToDo: Codable, Hashable {
    /// "Bench Press".
    var exercise: String
    /// "Exercise 3 of 6".
    var position: String
    /// "Set 2 of 3 · 80 kg × 8".
    var line: String
    /// One per set of the exercise, true where it is done.
    var done: [Bool]
  }

  struct Rest: Codable, Hashable {
    /// When the whole rest, time added included, began.
    var startsAt: Date
    /// The system counts down to it by itself; also the stale date.
    var endsAt: Date
    var title: String
    /// The next set; nil when none is left.
    var detail: String?
    /// The buttons' labels: −15 s, +15 s, Skip.
    var shorten: String
    var extend: String
    var skip: String
  }

  /// A timed set's stopwatch. The system counts its time up from [since],
  /// which is in the future during the wait before the count; while paused
  /// nothing counts and [frozen] is the time it stopped at.
  struct SetTimer: Codable, Hashable {
    var exercise: String
    /// "Set 2 of 3 · goal 60 s".
    var line: String
    var since: Date
    /// Milliseconds counted when paused; below zero during the wait.
    var frozen: Int?
    /// The buttons' labels: Pause, Resume, Stop.
    var pause: String
    var resume: String
    var stop: String
  }

  init(name: String, startedAt: Date, set: SetToDo?, rest: Rest?, timer: SetTimer? = nil) {
    self.name = name
    self.startedAt = startedAt
    self.set = set
    self.rest = rest
    self.timer = timer
  }

  init?(json: String) {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .millisecondsSince1970
    guard let content = try? decoder.decode(Self.self, from: Data(json.utf8)) else { return nil }
    self = content
  }

  var json: String {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .millisecondsSince1970
    return (try? encoder.encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
  }

  /// The rest while it runs; nil from its end on, when the activity is
  /// stale.
  func runningRest(isStale: Bool) -> Rest? {
    guard let rest, !isStale, rest.endsAt > Date() else { return nil }
    return rest
  }

  /// The rest or the stopwatch moved as [action] does (RestAction), the way
  /// the app moves it (lib/features/workout/domain/rest.dart,
  /// set_stopwatch.dart), so the activity shows it before the app does: a
  /// rest 15 s more, at most 30 min ahead; 15 s less, ending it when less is
  /// left; or ended. A stopwatch paused, resumed or, on Stop, gone: the app
  /// logs the set and shows what follows (a one-sided exercise's other side,
  /// the rest) as soon as it runs.
  func moved(_ action: RestAction, now: Date = Date()) -> Self {
    switch action {
    case .pause, .resume, .stop:
      return movedTimer(action, now: now)
    case .shorten, .extend, .skip:
      break
    }
    guard var rest = runningRest(isStale: false) else { return self }
    var content = self
    switch action {
    case .shorten:
      rest.endsAt -= 15
    case .extend:
      rest.endsAt = min(rest.endsAt + 15, now + 30 * 60)
    case .skip:
      rest.endsAt = now
    case .pause, .resume, .stop:
      return self
    }
    content.rest = rest.endsAt > now ? rest : nil
    return content
  }

  private func movedTimer(_ action: RestAction, now: Date) -> Self {
    guard var moved = timer else { return self }
    var content = self
    switch action {
    case .pause:
      guard moved.frozen == nil else { return self }
      moved.frozen = Int((now.timeIntervalSince(moved.since) * 1000).rounded())
    case .resume:
      guard let frozen = moved.frozen else { return self }
      moved.since = now.addingTimeInterval(-Double(frozen) / 1000)
      moved.frozen = nil
    default:
      content.timer = nil
      return content
    }
    content.timer = moved
    return content
  }
}

/// Opens the app on the workout: the activity's widgetURL, taken by
/// forge_live_activity (ForgeLiveActivityPlugin.tapURLs, set in
/// AppDelegate.swift).
enum WorkoutActivityLink {
  static let url = URL(string: "getworkout://workout")!
}
