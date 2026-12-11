import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../exercises/domain/exercise_queries.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../domain/obstacle.dart';
import 'onboarding_info.dart';
import 'onboarding_permissions_page.dart';
import 'profile_cubit.dart';

/// After the plan: three pages on what the app does, the one answering the
/// obstacle given in onboarding first ([tourFeatures]), then the
/// permission steps, then [onDone].
class OnboardingTour extends StatefulWidget {
  const OnboardingTour({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingTour> createState() => _OnboardingTourState();
}

class _OnboardingTourState extends State<OnboardingTour> {
  var _toured = false;

  /// Read once, so the order never changes under the user.
  late final _features = tourFeatures(sl<OnboardingObstacle>().value);

  static const double _iconSize = 64;

  /// Exercise pictures on the plan's page.
  static const _pictures = 3;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<Analytics>().onboardingStep(OnboardingStep.tour));
  }

  @override
  Widget build(BuildContext context) {
    if (_toured) return OnboardingPermissionsPage(onDone: widget.onDone);
    final l10n = AppLocalizations.of(context);
    final owned = context.select(
      (ProfileCubit cubit) => cubit.state.profile.equipment ?? <Equipment>{},
    );
    final exercises = context.select(
      (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
        CatalogueReady(:final exercises) => exercises,
        _ => null,
      },
    );
    // Catalogue exercises come by popularity.
    final doable = exercises == null ? null : doableExercises(exercises, owned);
    Widget icon(ForgeIconData data) => ForgeIcon(
      data,
      size: _iconSize,
      color: ForgeStyle.of(context).colors.accent,
    );
    IntroSlide slide(TourFeature feature) => switch (feature) {
      TourFeature.plan => IntroSlide(
        visual: doable == null || doable.isEmpty
            ? icon(ForgeIcons.description)
            : ExercisePictures(doable.take(_pictures).toList()),
        title: l10n.tourPlanTitle,
        body: l10n.tourPlanBody,
      ),
      TourFeature.form => IntroSlide(
        visual: switch (doable?.firstOrNull) {
          final exercise? => ExercisePictures([
            exercise,
          ], side: ExercisePictures.large),
          null => icon(ForgeIcons.fitnessCenter),
        },
        title: l10n.tourFormTitle,
        body: l10n.tourFormBody,
      ),
      TourFeature.motivation => IntroSlide(
        visual: icon(ForgeIcons.emojiEvents),
        title: l10n.tourMotivationTitle,
        body: l10n.tourMotivationBody,
      ),
      TourFeature.progress => IntroSlide(
        visual: icon(ForgeIcons.showChart),
        title: l10n.tourProgressTitle,
        body: l10n.tourProgressBody,
      ),
      TourFeature.tools => IntroSlide(
        visual: icon(ForgeIcons.timer),
        title: l10n.tourToolsTitle,
        body: l10n.tourToolsBody,
      ),
    };
    return Scaffold(
      body: SafeArea(
        child: IntroCarousel(
          slides: [for (final feature in _features) slide(feature)],
          nextLabel: l10n.tourNext,
          doneLabel: l10n.onboardingContinue,
          onDone: () => setState(() => _toured = true),
        ),
      ),
    );
  }
}
