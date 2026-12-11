import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/profile/domain/obstacle.dart';

void main() {
  test('unknown, the tour is the fallback order', () {
    expect(tourFeatures(null), [
      TourFeature.form,
      TourFeature.progress,
      TourFeature.tools,
    ]);
  });

  test('the page answering the obstacle comes first, then the first two '
      'of the fallback that are not it', () {
    expect(tourFeatures(Obstacle.dontKnowWhat), [
      TourFeature.plan,
      TourFeature.form,
      TourFeature.progress,
    ]);
    expect(tourFeatures(Obstacle.motivation), [
      TourFeature.motivation,
      TourFeature.form,
      TourFeature.progress,
    ]);
    expect(tourFeatures(Obstacle.progress), [
      TourFeature.progress,
      TourFeature.form,
      TourFeature.tools,
    ]);
    expect(tourFeatures(Obstacle.time), [
      TourFeature.tools,
      TourFeature.form,
      TourFeature.progress,
    ]);
    expect(tourFeatures(Obstacle.form), [
      TourFeature.form,
      TourFeature.progress,
      TourFeature.tools,
    ]);
  });

  test('every tour has three different pages', () {
    for (final obstacle in [null, ...Obstacle.values]) {
      final tour = tourFeatures(obstacle);
      expect(tour, hasLength(tourLength));
      expect(tour.toSet(), hasLength(tourLength));
    }
  });

  test('codes are stable', () {
    expect(Obstacle.values.map((obstacle) => obstacle.code), [
      'dont_know_what',
      'form',
      'motivation',
      'progress',
      'time',
    ]);
  });
}
