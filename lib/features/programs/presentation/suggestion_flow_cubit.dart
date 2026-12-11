import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';

import '../domain/catalogue_queries.dart';

/// Where the pages after onboarding's questions are.
enum SuggestionPhase {
  /// "Plan being prepared", until it has run and the suggestion is known.
  preparing,

  /// The suggested program, to continue with or pass.
  plan,

  /// The pages shown once between the choice and leaving (the tour and
  /// the permissions).
  interlude,

  /// Going where [SuggestionFlowState.exit] leads.
  leaving,
}

/// How the suggestion is left.
enum SuggestionExit {
  /// Save the suggested program and start it.
  start,

  /// The catalogue.
  others,

  /// Nothing was suggested: Today.
  nothing,
}

class SuggestionFlowState extends Equatable {
  const SuggestionFlowState({
    this.phase = SuggestionPhase.preparing,
    this.prepared = false,
    this.known = false,
    this.suggestion,
    this.exit,
    this.interludeShown = false,
  });

  final SuggestionPhase phase;

  /// "Plan being prepared" has run its course.
  final bool prepared;

  /// Whether there is a [suggestion] or none is known.
  final bool known;

  /// Kept once known, so later profile or catalogue changes never swap it.
  final Recommendation? suggestion;
  final SuggestionExit? exit;
  final bool interludeShown;

  SuggestionFlowState copyWith({
    SuggestionPhase? phase,
    bool? prepared,
    bool? known,
    Recommendation? suggestion,
    SuggestionExit? Function()? exit,
    bool? interludeShown,
  }) => SuggestionFlowState(
    phase: phase ?? this.phase,
    prepared: prepared ?? this.prepared,
    known: known ?? this.known,
    suggestion: suggestion ?? this.suggestion,
    exit: exit == null ? this.exit : exit(),
    interludeShown: interludeShown ?? this.interludeShown,
  );

  @override
  List<Object?> get props => [
    phase,
    prepared,
    known,
    suggestion,
    exit,
    interludeShown,
  ];
}

/// The order of the pages after onboarding's questions: "plan being
/// prepared" until it has run and the suggestion is known, then the plan,
/// or with nothing to suggest straight on; the first choice goes through
/// the interlude before leaving, a later one leaves at once. The page does
/// what [SuggestionFlowState.exit] says when [SuggestionPhase.leaving]
/// starts, and calls [stay] when that ends back on the plan.
class SuggestionFlowCubit extends Cubit<SuggestionFlowState> {
  SuggestionFlowCubit() : super(const SuggestionFlowState());

  void prepared() {
    if (state.prepared) return;
    emit(state.copyWith(prepared: true));
    _ready();
  }

  /// The best recommendation, or null for none; only the first answer
  /// counts.
  void suggested(Recommendation? suggestion) {
    if (state.known) return;
    emit(state.copyWith(known: true, suggestion: suggestion));
    _ready();
  }

  void _ready() {
    if (state.phase != SuggestionPhase.preparing ||
        !state.prepared ||
        !state.known) {
      return;
    }
    if (state.suggestion == null) return _leave(SuggestionExit.nothing);
    emit(state.copyWith(phase: SuggestionPhase.plan));
  }

  /// From the plan.
  void choose(SuggestionExit exit) {
    if (state.phase != SuggestionPhase.plan) return;
    _leave(exit);
  }

  void _leave(SuggestionExit exit) => emit(
    state.copyWith(
      phase: state.interludeShown
          ? SuggestionPhase.leaving
          : SuggestionPhase.interlude,
      exit: () => exit,
    ),
  );

  void interludeDone() {
    if (state.phase != SuggestionPhase.interlude) return;
    emit(state.copyWith(phase: SuggestionPhase.leaving, interludeShown: true));
  }

  /// Leaving ended back on the plan: a sheet closed, a save failed.
  void stay() {
    if (state.phase != SuggestionPhase.leaving || state.suggestion == null) {
      return;
    }
    emit(state.copyWith(phase: SuggestionPhase.plan, exit: () => null));
  }
}
