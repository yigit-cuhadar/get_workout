import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/programs/domain/catalogue_queries.dart';
import 'package:get_workout/features/programs/presentation/suggestion_flow_cubit.dart';

import 'fixtures.dart';

void main() {
  final suggestion = Recommendation(card('p1'), const []);

  late SuggestionFlowCubit flow;

  setUp(() => flow = SuggestionFlowCubit());
  tearDown(() => flow.close());

  SuggestionPhase phase() => flow.state.phase;

  test('preparing lasts until it has run and the suggestion is known, '
      'in either order', () {
    flow.prepared();
    expect(phase(), SuggestionPhase.preparing);
    flow.suggested(suggestion);
    expect(phase(), SuggestionPhase.plan);

    final other = SuggestionFlowCubit()..suggested(suggestion);
    expect(other.state.phase, SuggestionPhase.preparing);
    other.prepared();
    expect(other.state.phase, SuggestionPhase.plan);
    addTearDown(other.close);
  });

  test('a catalogue arriving mid-preparing waits for it to finish', () {
    flow.suggested(suggestion);
    expect(phase(), SuggestionPhase.preparing);
    expect(flow.state.suggestion, suggestion);
    flow.prepared();
    expect(phase(), SuggestionPhase.plan);
    // Preparing has run once; a second end changes nothing.
    flow.prepared();
    expect(phase(), SuggestionPhase.plan);
  });

  test('the first suggestion is kept', () {
    flow
      ..suggested(suggestion)
      ..suggested(null)
      ..prepared();
    expect(flow.state.suggestion, suggestion);
  });

  test('nothing to suggest goes through the interlude to Today', () {
    flow
      ..suggested(null)
      ..prepared();
    expect(phase(), SuggestionPhase.interlude);
    expect(flow.state.exit, SuggestionExit.nothing);

    flow.interludeDone();
    expect(phase(), SuggestionPhase.leaving);
    expect(flow.state.exit, SuggestionExit.nothing);
  });

  test('the first choice goes through the interlude, a later one leaves '
      'at once', () {
    flow
      ..suggested(suggestion)
      ..prepared()
      ..choose(SuggestionExit.start);
    expect(phase(), SuggestionPhase.interlude);

    // A choice while the interlude shows changes nothing.
    flow.choose(SuggestionExit.others);
    expect(flow.state.exit, SuggestionExit.start);

    flow.interludeDone();
    expect(phase(), SuggestionPhase.leaving);
    expect(flow.state.exit, SuggestionExit.start);

    flow.stay();
    expect(phase(), SuggestionPhase.plan);
    expect(flow.state.exit, isNull);

    flow.choose(SuggestionExit.others);
    expect(phase(), SuggestionPhase.leaving);
    expect(flow.state.exit, SuggestionExit.others);
  });

  test('choices before the plan show are ignored', () {
    flow.choose(SuggestionExit.start);
    expect(phase(), SuggestionPhase.preparing);
    flow.interludeDone();
    expect(phase(), SuggestionPhase.preparing);
  });

  test('without a suggestion leaving never returns to a plan', () {
    flow
      ..suggested(null)
      ..prepared()
      ..interludeDone()
      ..stay();
    expect(phase(), SuggestionPhase.leaving);
  });
}
