/// What stopped the user training before: onboarding's single choice after
/// the goal. Never stored in the profile; analytics gets its [code].
enum Obstacle {
  dontKnowWhat('dont_know_what'),
  form('form'),
  motivation('motivation'),
  progress('progress'),
  time('time');

  const Obstacle(this.code);
  final String code;

  /// The tour page that answers it.
  TourFeature get answer => switch (this) {
    Obstacle.dontKnowWhat => TourFeature.plan,
    Obstacle.form => TourFeature.form,
    Obstacle.motivation => TourFeature.motivation,
    Obstacle.progress => TourFeature.progress,
    Obstacle.time => TourFeature.tools,
  };
}

/// A page of the tour after the plan: what the app does about one
/// obstacle.
enum TourFeature { plan, form, motivation, progress, tools }

/// How many pages the tour shows.
const tourLength = 3;

/// The tour's pages when no obstacle answers first, the most general
/// first.
const tourFallback = [
  TourFeature.form,
  TourFeature.progress,
  TourFeature.tools,
];

/// The tour for [obstacle]: the page answering it, then the first of
/// [tourFallback] that are not it; [tourFallback] alone while it is
/// unknown.
List<TourFeature> tourFeatures(Obstacle? obstacle) {
  final first = obstacle?.answer;
  return [
    ?first,
    ...tourFallback.where((feature) => feature != first),
  ].take(tourLength).toList();
}

/// The obstacle answered in this run of the app, for the pages after the
/// questions. Unknown after a restart, as nothing stores it.
class OnboardingObstacle {
  Obstacle? value;
}
