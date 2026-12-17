import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/featured_card.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/presentation/first_weekday.dart';
import '../../workout/presentation/start_workout.dart';
import '../domain/program.dart';
import '../domain/program_schedule.dart';
import '../domain/program_usecases.dart';
import 'resolve_missed_day.dart';
import 'premium_prompt.dart';
import 'program_day_section.dart';
import 'program_detail_cubit.dart';
import 'program_list_cubit.dart';
import 'program_text.dart';
import 'program_volume_section.dart';
import 'stop_program_dialog.dart';
import 'training_days_sheet.dart';

/// One program: a header band with where it stands and what can be done
/// with it (start, the next day, a missed day, change days, stop, run it
/// again), its weekly sets, then its days, which open to their exercises;
/// Edit, Duplicate and Delete in the app bar's ⋯. Taken from the shared
/// list, so it opens at once from the list and also works from a bare link.
class ProgramDetailPage extends StatefulWidget {
  const ProgramDetailPage({
    super.key,
    required this.id,
    this.created = false,
    this.onboarding = false,
  });

  final String id;

  /// Opened from onboarding's suggestion: starting it says so.
  final bool onboarding;

  /// The program was just stored: the list may not show it yet, so the page
  /// waits for it, for up to [createdWait], before saying it does not exist.
  final bool created;

  static const createdWait = Duration(seconds: 3);

  @override
  State<ProgramDetailPage> createState() => _ProgramDetailPageState();
}

class _ProgramDetailPageState extends State<ProgramDetailPage> {
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    if (widget.created) {
      _wait = Timer(ProgramDetailPage.createdWait, () => setState(() {}));
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  bool get _waiting => _wait?.isActive ?? false;

  String get id => widget.id;

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: sl<ProgramListCubit>(),
    child: BlocBuilder<ProgramListCubit, ProgramListState>(
      // Once shown, the page keeps its program; a delete removing it from
      // the list must not swap the page out while it closes.
      buildWhen: (previous, current) =>
          previous.program(id) == null || current.program(id) != null,
      builder: (context, state) {
        final program = state.program(id);
        if (program != null) {
          return BlocProvider(
            create: (_) =>
                sl<ProgramDetailCubit>(param1: id, param2: widget.onboarding),
            child: _ProgramDetailView(
              program: program,
              list: state,
              premium: sl<PremiumPrompt>(),
            ),
          );
        }
        final l10n = AppLocalizations.of(context);
        return Scaffold(
          appBar: const ForgeAppBar(title: ''),
          body: PageBody(
            child: switch (state.status) {
              ProgramListStatus.failure => ErrorView(
                title: l10n.programsLoadFailedTitle,
                message: l10n.loadFailedDetail,
                retryLabel: l10n.retry,
                onRetry: context.read<ProgramListCubit>().retry,
              ),
              ProgramListStatus.ready when !_waiting => EmptyView(
                message: l10n.programNotFound,
              ),
              _ => const SingleChildScrollView(
                padding: EdgeInsets.all(Gap.md),
                child: LoadingView(),
              ),
            },
          ),
        );
      },
    ),
  );
}

class _ProgramDetailView extends StatelessWidget {
  const _ProgramDetailView({
    required this.program,
    required this.list,
    required this.premium,
  });

  final Program program;
  final ProgramListState list;
  final PremiumPrompt premium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = list.active?.programId == program.id ? list.active : null;
    return BlocConsumer<ProgramDetailCubit, ProgramDetailState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case ProgramDetailStatus.deleted || ProgramDetailStatus.closed:
            context.go(Routes.programs);
          case ProgramDetailStatus.duplicated:
            context.go(Routes.program(state.copyId!, created: true));
          case ProgramDetailStatus.failed:
            showForgeSnackbar(
              context,
              message: state.failure is NetworkFailure
                  ? l10n.errorNetwork
                  : state.action == ProgramDetailAction.stop
                  ? l10n.programStopFailed
                  : l10n.programActionFailed,
              error: true,
            );
          default:
        }
      },
      builder: (context, state) {
        final actions = _DetailActions(context, program, list, premium);
        return Scaffold(
          appBar: ForgeAppBar(
            title: program.name,
            actions: [
              Builder(
                builder: (anchor) => ForgeAppBarAction.icon(
                  icon: ForgeIcons.moreHoriz,
                  label: l10n.programOptions,
                  onPressed: state.isBusy
                      ? null
                      : () => _DetailActions(
                          anchor,
                          program,
                          list,
                          premium,
                        ).menu(isActive: active != null),
                ),
              ),
            ],
          ),
          body: PageBody(
            child: ListView(
              padding: const EdgeInsets.all(Gap.md),
              children: [
                _Band(
                  program: program,
                  list: list,
                  busy: state.isBusy,
                  actions: actions,
                ),
                // While the premium status of a premium copy is unknown, the
                // card waits too.
                if (list.access(program) != ProgramAccess.waiting) ...[
                  const SizedBox(height: Gap.sm),
                  ProgramVolumeSection(
                    program: program,
                    daysAWeek: list.daysAWeek(program),
                    onOpen: () => context.go(Routes.programVolume(program.id!)),
                    onUnlock: list.premium == false
                        ? () => unawaited(premium.showMuscleVolume(context))
                        : null,
                  ),
                ],
                ProgramDaysHeader(l10n.programDays),
                _Days(
                  program: program,
                  // Where the user is in the program; the start of one not
                  // running.
                  open: active == null ? 0 : list.nextDayIndex,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The "Days" header over a program's day cards.
class ProgramDaysHeader extends StatelessWidget {
  const ProgramDaysHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Gap.xs, Gap.md, Gap.xs, Gap.sm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium!.copyWith(
        fontWeight: FontWeight.w600,
        color: ForgeStyle.of(context).colors.inkMuted,
      ),
    ),
  );
}

/// What the band's buttons and the app bar's ⋯ do, through the
/// [ProgramDetailCubit] above [context].
class _DetailActions {
  _DetailActions(this.context, this.program, this.list, this.premium);

  final BuildContext context;
  final Program program;
  final ProgramListState list;
  final PremiumPrompt premium;

  ProgramDetailCubit get _cubit => context.read<ProgramDetailCubit>();

  /// Running ones first, then editing, then the two that end something.
  Future<void> menu({required bool isActive}) {
    final l10n = AppLocalizations.of(context);
    final running = isActive && !list.finished;
    return showForgeMenu(
      context: context,
      items: [
        // A locked copy cannot be rescheduled.
        if (running && list.access(program) != ProgramAccess.locked)
          ForgeMenuItem(
            label: l10n.programChangeDays,
            icon: ForgeIcons.editCalendar,
            onTap: changeDays,
          ),
        ForgeMenuItem(
          label: l10n.programEdit,
          icon: ForgeIcons.edit,
          onTap: () => context.go(Routes.programEdit(program.id!)),
        ),
        ForgeMenuItem(
          label: l10n.programDuplicate,
          icon: ForgeIcons.contentCopy,
          onTap: duplicate,
        ),
        if (running)
          ForgeMenuItem(
            label: l10n.programStopConfirm,
            icon: ForgeIcons.stopCircle,
            destructive: true,
            onTap: stop,
          ),
        ForgeMenuItem(
          label: l10n.programDelete,
          icon: ForgeIcons.delete,
          destructive: true,
          onTap: () => delete(isActive: isActive),
        ),
      ],
    );
  }

  Future<void> duplicate() async {
    final cubit = _cubit;
    final copyName = AppLocalizations.of(context).programCopyName;
    if (await _slot()) await cubit.duplicate(copyName);
  }

  Future<void> newProgram() async {
    if (await _slot() && context.mounted) context.go(Routes.programNew);
  }

  Future<bool> _slot() => context.read<ProgramListCubit>().requireProgramSlot(
    () => premium.showProgramLimit(context),
  );

  /// Starts the program on the weekdays picked, after confirming that it
  /// replaces the active one; a locked one opens the paywall instead.
  Future<void> start() async {
    final l10n = AppLocalizations.of(context);
    final cubit = _cubit;
    if (_locked()) return;
    final current = list.activeProgram;
    if (current != null && current.id != program.id) {
      final replace = await showForgeDialog<bool>(
        context: context,
        builder: (context) => ForgeDialog(
          title: l10n.programReplaceTitle,
          message: l10n.programReplaceBody(current.name),
          action: ForgeButton(
            label: l10n.programReplace,
            onPressed: () => Navigator.pop(context, true),
          ),
          cancel: ForgeButton(
            label: l10n.cancel,
            variant: ForgeButtonVariant.secondary,
            onPressed: () => Navigator.pop(context, false),
          ),
        ),
      );
      if (replace != true || !context.mounted) return;
    }
    final schedule = await _pickSchedule(
      list.active?.programId == program.id
          ? list.active!.schedule
          : ProgramSchedule.suggestedSchedule(program.days.length),
      l10n.programStart,
    );
    if (schedule != null) await cubit.start(schedule);
  }

  Future<void> changeDays() async {
    final cubit = _cubit;
    final schedule = await _pickSchedule(
      list.active!.schedule,
      AppLocalizations.of(context).programSave,
    );
    if (schedule != null) await cubit.changeSchedule(schedule);
  }

  Future<void> stop() async {
    final cubit = _cubit;
    if (!await confirmStopProgram(context, program.name)) return;
    await cubit.stop();
  }

  Future<void> delete({required bool isActive}) async {
    final l10n = AppLocalizations.of(context);
    final cubit = _cubit;
    final confirmed = await showForgeDialog<bool>(
      context: context,
      builder: (context) => ForgeDialog(
        title: l10n.programDeleteTitle,
        message: isActive
            ? l10n.programDeleteActiveBody
            : l10n.programDeleteBody,
        action: ForgeButton(
          label: l10n.programDelete,
          variant: ForgeButtonVariant.danger,
          onPressed: () => Navigator.pop(context, true),
        ),
        cancel: ForgeButton(
          label: l10n.cancel,
          variant: ForgeButtonVariant.secondary,
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
    );
    if (confirmed == true) await cubit.delete();
  }

  bool _locked() {
    if (list.access(program) != ProgramAccess.locked) return false;
    unawaited(premium.show(context));
    return true;
  }

  Future<Map<int, int>?> _pickSchedule(
    Map<int, int> current,
    String confirmLabel,
  ) {
    final l10n = AppLocalizations.of(context);
    return showTrainingDays(
      context,
      dayNames: [
        for (final (index, day) in program.days.indexed)
          l10n.dayName(day, index),
      ],
      initial: current,
      confirmLabel: confirmLabel,
    );
  }
}

/// Where the program stands, in the FeaturedCard band: not active (Start
/// program), active (its training days, next day, week and this week's
/// days over a bar in weeks, Change days and Stop), a
/// missed day to answer first, finished (Run it again, New program) or a
/// locked premium copy (Start opens the paywall).
class _Band extends StatelessWidget {
  const _Band({
    required this.program,
    required this.list,
    required this.busy,
    required this.actions,
  });

  final Program program;
  final ProgramListState list;
  final bool busy;
  final _DetailActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final access = list.access(program);
    final locked = access == ProgramAccess.locked;
    final waiting = access == ProgramAccess.waiting;
    final active = list.active?.programId == program.id ? list.active : null;
    final weeks = program.lengthWeeks;
    final size = [
      if (weeks != null) l10n.programWeekCount(weeks),
      l10n.programDayCount(program.days.length),
    ];
    VoidCallback? unlessBusy(VoidCallback action) => busy ? null : action;
    final note = !locked
        ? null
        : active == null
        ? l10n.programLockedStart
        : l10n.programLockedActive;

    if (active == null) {
      // What the program is leads; that it has not been started is a tag
      // over it, as the next day is on an active one.
      return FeaturedCard(
        form: FeaturedCardForm.band,
        eyebrow: l10n.programStateInactive,
        title: size.join(l10n.partSeparator),
        locked: locked,
        note: note,
        action: FeaturedAction(
          l10n.programStart,
          unlessBusy(actions.start),
          locked: locked,
          loading: busy || waiting,
        ),
      );
    }

    final weekdays = l10n.weekdayList(
      active.weekdays,
      context.watchFirstWeekday(),
    );
    if (list.finished) {
      return FeaturedCard(
        form: FeaturedCardForm.band,
        eyebrow: [...size, weekdays].join(l10n.partSeparator),
        title: l10n.programFinished,
        locked: locked,
        note: note,
        action: FeaturedAction(
          l10n.programRunAgain,
          unlessBusy(actions.start),
          locked: locked,
          loading: busy || waiting,
        ),
        moreActions: [FeaturedAction(l10n.programNew, actions.newProgram)],
      );
    }

    final week = list.week;
    final eyebrow = [
      if (week == null)
        l10n.programStateActive
      else if (weeks == null)
        l10n.programEyebrowWeek(week)
      else
        l10n.programEyebrowWeekOf(week, weeks),
      weekdays,
    ].join(l10n.partSeparator);
    final progress = weeks != null && week != null ? week / weeks : null;
    final mismatch =
        active.schedule.values.any((day) => day >= program.days.length)
        ? l10n.programDaysMismatch(program.days.length)
        : null;

    // A locked copy keeps its next day, not a missed one.
    final missed = locked ? null : list.missed;
    if (missed != null) {
      final name = _dayName(l10n, missed.dayIndex);
      final resolving = list.resolving || busy;
      VoidCallback? resolve(MissedDayChoice choice) =>
          resolving ? null : () => resolveMissedDay(context, choice);
      return FeaturedCard(
        form: FeaturedCardForm.band,
        eyebrow: eyebrow,
        title: name,
        alert: mismatch,
        progress: progress,
        line: FeaturedLine.missed(
          l10n.programMissedTitle(name, l10n.planDate(missed.date)),
          status: l10n.programDayMissed,
        ),
        action: FeaturedAction(
          l10n.programMissedToday,
          resolve(MissedDayChoice.doToday),
        ),
        moreActions: [
          FeaturedAction(
            l10n.programMissedMove(l10n.weekdayLong(list.moveDate!.weekday)),
            resolve(MissedDayChoice.moveToNextWeekday),
          ),
          FeaturedAction(l10n.programMissedSkip, resolve(MissedDayChoice.skip)),
        ],
      );
    }

    // Today starts the day; the band says where the program stands.
    final next = list.nextDayIndex;
    final date = list.nextDate;
    final dayName = next == null ? null : _dayName(l10n, next);
    return FeaturedCard(
      form: FeaturedCardForm.band,
      eyebrow: weekdays,
      title: dayName == null
          ? l10n.programStateActive
          : l10n.programNextDay(dayName),
      when: dayName == null || date == null
          ? null
          : date == list.today
          ? l10n.programNextWhenToday
          : l10n.planDate(date),
      locked: locked,
      note: note,
      alert: mismatch,
      progress: list.runProgress,
      progressSegments: weeks,
      progressLabel: week == null
          ? null
          : weeks == null
          ? l10n.programWeekNumber(week)
          : l10n.programWeekOf(week, weeks),
      progressDetail: list.weekPlan.isEmpty
          ? null
          : l10n.programDaysThisWeek(list.weekDaysDone, list.weekPlan.length),
    );
  }

  String _dayName(AppLocalizations l10n, int index) =>
      index < program.days.length
      ? l10n.dayName(program.days[index], index)
      : l10n.programDayDefault(index + 1);
}

/// The program's days as cards that open to their exercises. Which are
/// open is this page's own view state: the [open] day at first, again once
/// the days change (an edit may have moved them), and added when [open]
/// moves on, e.g. once the program starts.
class _Days extends StatefulWidget {
  const _Days({required this.program, required this.open});

  final Program program;
  final int? open;

  @override
  State<_Days> createState() => _DaysState();
}

class _DaysState extends State<_Days> {
  late var _open = {?widget.open};

  @override
  void didUpdateWidget(_Days oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.program.days, widget.program.days)) {
      _open = {?widget.open};
    } else if (widget.open case final open? when open != oldWidget.open) {
      _open.add(open);
    }
  }

  @override
  Widget build(BuildContext context) {
    final program = widget.program;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Gap.sm,
      children: [
        for (final (index, day) in program.days.indexed)
          ProgramDayCard(
            day: day,
            index: index,
            open: _open.contains(index),
            onToggle: () => _toggle(index),
            // Locked, it opens the paywall instead.
            onStart: () => startProgramDay(context, program, index),
          ),
      ],
    );
  }

  void _toggle(int index) => setState(() {
    if (!_open.remove(index)) _open.add(index);
  });
}
