import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/stage_samples.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../exercises/presentation/widgets/exercise_stage_motion.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/presentation/settings_cubit.dart';
import 'onboarding_info.dart';
import 'profile_cubit.dart';
import 'profile_form_cubit.dart';
import 'profile_questions.dart';

/// A welcome, then the first-run questions, one per screen, some answers
/// followed by a page about them. The router
/// shows it until the profile records completion, and moves on by itself
/// once it does; this page never navigates away.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    // The form belongs to whoever is signed in: a user change starts it over
    // for the new user, once their profile has loaded. A user already past
    // onboarding (signed in from it) gets no form: the router moves them on,
    // and a form would log an onboarding start for them.
    final uid = context.select(
      (ProfileCubit cubit) =>
          cubit.state.status == ProfileStatus.loaded &&
              !cubit.state.pastOnboarding
          ? cubit.state.uid
          : null,
    );
    if (uid == null) return const Scaffold(body: LoadingView());
    return BlocProvider(
      key: ValueKey(uid),
      create: (context) => ProfileFormCubit.onboarding(
        uid: uid,
        initial: context.read<ProfileCubit>().state.profile,
        completeOnboarding: sl(),
        analytics: sl(),
        obstacle: sl(),
      ),
      child: const _OnboardingView(),
    );
  }
}

class _OnboardingView extends StatelessWidget {
  const _OnboardingView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ProfileFormCubit>();
    return BlocConsumer<ProfileFormCubit, ProfileFormState>(
      listenWhen: (previous, current) =>
          current.status != previous.status ||
          (current.failure != null && current.failure != previous.failure),
      listener: (context, state) {
        if (state.failure != null) {
          showForgeSnackbar(
            context,
            message: l10n.profileSaveFailed,
            error: true,
          );
        } else if (state.status == ProfileFormStatus.submitted) {
          // If the profile stream is down, the completion would never show
          // up and the user would stay here.
          context.read<ProfileCubit>().resume();
          unawaited(context.read<SettingsCubit>().keepUnits());
        }
      },
      builder: (context, state) {
        if (state.welcome) return const _Welcome();
        final submitted = state.status == ProfileFormStatus.submitted;
        final counter = l10n.questionCounter(
          state.step + 1,
          state.questions.length,
        );
        final onAction = state.canContinue ? cubit.next : null;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) cubit.back();
          },
          // A page about an answer comes in as a page of its own; questions
          // between two of them change only their body.
          child: _StepSlide(
            step: state.info ? state.step * 2 + 1 : _afterInfo(state) * 2,
            child: state.info
                ? OnboardingInfo(
                    state.question,
                    page: (slide) => OnboardingQuestion.staged(
                      step: state.step,
                      count: state.questions.length,
                      onBack: submitted ? null : cubit.back,
                      backLabel: l10n.onboardingQuestionBack,
                      counterLabel: counter,
                      slide: slide,
                      actionLabel: l10n.onboardingContinue,
                      loading: submitted,
                      onAction: onAction,
                    ),
                  )
                : OnboardingQuestion(
                    step: state.step,
                    count: state.questions.length,
                    onBack: submitted ? null : cubit.back,
                    backLabel: l10n.onboardingQuestionBack,
                    counterLabel: counter,
                    body: _StepSlide(
                      step: state.step,
                      child: switch (state) {
                        ProfileFormState(:final field?) => ProfileQuestion(
                          field,
                          key: ValueKey(field),
                          onboarding: true,
                        ),
                        _ => const ObstacleQuestionBody(),
                      },
                    ),
                    actionLabel: l10n.onboardingContinue,
                    loading: submitted,
                    onAction: onAction,
                  ),
          ),
        );
      },
    );
  }

  /// One past the last step before the current question that has an info
  /// page; 0 when none has.
  static int _afterInfo(ProfileFormState state) {
    for (var step = state.step - 1; step >= 0; step--) {
      if (state.copyWith(step: step).hasInfo) return step + 1;
    }
    return 0;
  }
}

/// The welcome: the bench press moving on a stage under the status bar,
/// with notes of the app around it, then the promise, Get started and,
/// for a guest, I already have an account.
class _Welcome extends StatelessWidget {
  const _Welcome();

  /// The exercise the stage shows.
  static const _exerciseId = 'ex_barbell_bench_press';

  /// The stage's share of the screen's height.
  static const double _stageShare = 0.6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ForgeStyle.of(context).colors;
    final text = Theme.of(context).textTheme;
    final exercise = context.select(
      (ExerciseCatalogueCubit cubit) => switch (cubit.state) {
        CatalogueReady(:final exercises) =>
          exercises.where((e) => e.id == _exerciseId).firstOrNull,
        _ => null,
      },
    );
    // Someone signed in to an account (also a guest just linked to one) has
    // nothing to sign in to.
    final guest = context.select(
      (AuthCubit auth) => auth.user?.isAnonymous ?? true,
    );
    final media = MediaQuery.of(context);
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: media.size.height * _stageShare,
              child: HeroStage(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    Gap.md,
                    media.padding.top + Gap.sm,
                    Gap.md,
                    Gap.md,
                  ),
                  child: ExcludeSemantics(
                    child: Stack(
                      children: [
                        if (exercise != null)
                          Positioned.fill(child: ExerciseStageMotion(exercise)),
                        Align(
                          alignment: AlignmentDirectional.topStart,
                          child: StageNote(
                            leading: const StageIconTile(ForgeIcons.event),
                            caption: l10n.stageSampleToday(
                              l10n.weekdayShort(DateTime.monday),
                            ),
                            text: l10n.stageSampleWorkout,
                          ),
                        ),
                        const Align(
                          alignment: AlignmentDirectional(1, 0.4),
                          child: NextSetNote(),
                        ),
                        Align(
                          alignment: AlignmentDirectional.bottomStart,
                          child: StageNote(
                            leading: const StageCheck(),
                            text: l10n.stageSampleSetRest,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            PageBody(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Gap.sm + Gap.xs,
                  children: [
                    Text(
                      l10n.onboardingWelcomeTitle,
                      style: text.headlineMedium,
                    ),
                    Text(
                      l10n.onboardingWelcomeSubtitle(
                        onboardingQuestions.length,
                      ),
                      style: text.bodyLarge!.copyWith(color: colors.inkMuted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: PageBody(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Gap.sm,
              children: [
                ForgeButton(
                  label: l10n.onboardingGetStarted,
                  onPressed: context.read<ProfileFormCubit>().start,
                  size: ForgeButtonSize.large,
                ),
                // Nothing is stored before the last question, so a
                // returning user leaves no profile behind on the guest.
                if (guest)
                  ForgeButton(
                    label: l10n.accountHaveOne,
                    onPressed: () => context.go(Routes.onboardingSignIn),
                    variant: ForgeButtonVariant.text,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The question of [step]: a later one slides in from the right as the
/// one before leaves to the left, an earlier one (Back) the other way, so
/// each step reads as a new page even where two look alike.
class _StepSlide extends StatefulWidget {
  const _StepSlide({required this.step, required this.child});

  final int step;
  final Widget child;

  @override
  State<_StepSlide> createState() => _StepSlideState();
}

class _StepSlideState extends State<_StepSlide> {
  var _forward = true;

  static const _duration = Duration(milliseconds: 280);

  @override
  void didUpdateWidget(_StepSlide old) {
    super.didUpdateWidget(old);
    if (old.step != widget.step) _forward = widget.step > old.step;
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: _duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        final incoming = child.key == ValueKey(widget.step);
        // The leaving page runs its animation backwards, to this side.
        final side = incoming == _forward ? 1.0 : -1.0;
        return SlideTransition(
          position: Tween(
            begin: Offset(side, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        );
      },
      child: KeyedSubtree(key: ValueKey(widget.step), child: widget.child),
    ),
  );
}
