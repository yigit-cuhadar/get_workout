import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../domain/obstacle.dart';
import 'onboarding_info.dart';
import 'onboarding_permissions_page.dart';
import 'profile_cubit.dart';

/// After the plan: three staged pages on what the app does, the one
/// answering the [obstacle] given in onboarding first ([tourFeatures]) and
/// naming it, then the permission steps, then [onDone].
class OnboardingTour extends StatefulWidget {
  const OnboardingTour({
    super.key,
    required this.obstacle,
    required this.onDone,
  });

  /// Unknown after a restart: the tour keeps its default order.
  final Obstacle? obstacle;
  final VoidCallback onDone;

  @override
  State<OnboardingTour> createState() => _OnboardingTourState();
}

class _OnboardingTourState extends State<OnboardingTour> {
  var _toured = false;

  /// Read once, so the order never changes under the user.
  late final _features = tourFeatures(widget.obstacle);

  @override
  void initState() {
    super.initState();
    unawaited(context.read<Analytics>().onboardingStep(OnboardingStep.tour));
  }

  @override
  Widget build(BuildContext context) {
    if (_toured) return OnboardingPermissionsPage(onDone: widget.onDone);
    final l10n = AppLocalizations.of(context);
    final profile = context.select(
      (ProfileCubit cubit) => (
        equipment: cubit.state.profile.equipment,
        days: cubit.state.profile.daysPerWeek,
      ),
    );
    final doable = watchDoable(context, profile.equipment ?? const {});
    final obstacle = widget.obstacle;
    IntroSlide slide(TourFeature feature) => IntroSlide(
      visual: obstacleVisual(feature, doable, profile.days),
      answer: obstacle != null && obstacle.answer == feature
          ? l10n.onboardingYouSaid(l10n.obstacleName(obstacle))
          : null,
      title: switch (feature) {
        TourFeature.plan => l10n.tourPlanTitle,
        TourFeature.form => l10n.tourFormTitle,
        TourFeature.motivation => l10n.tourMotivationTitle,
        TourFeature.progress => l10n.tourProgressTitle,
        TourFeature.tools => l10n.tourToolsTitle,
      },
      body: switch (feature) {
        TourFeature.plan => l10n.tourPlanBody,
        TourFeature.form => l10n.tourFormBody,
        TourFeature.motivation => l10n.tourMotivationBody,
        TourFeature.progress => l10n.tourProgressBody,
        TourFeature.tools => l10n.tourToolsBody,
      },
    );
    return Scaffold(
      body: IntroCarousel(
        slides: [for (final feature in _features) slide(feature)],
        nextLabel: l10n.tourNext,
        doneLabel: l10n.onboardingContinue,
        onDone: () => setState(() => _toured = true),
      ),
    );
  }
}
