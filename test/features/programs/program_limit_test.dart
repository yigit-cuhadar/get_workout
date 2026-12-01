import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/programs/domain/program_limit.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';

import 'fixtures.dart';

void main() {
  test('the limit is reached at three programs', () {
    expect(freeProgramLimit, 3);
    expect(programLimitReached(2), isFalse);
    expect(programLimitReached(3), isTrue);
    expect(programLimitReached(5), isTrue);
  });

  group('programLimited', () {
    test('holds a free user at the limit', () {
      expect(programLimited(count: 3, premium: false), isTrue);
      expect(programLimited(count: 5, premium: false), isTrue);
    });

    test('lets a free user under the limit add', () {
      expect(programLimited(count: 0, premium: false), isFalse);
      expect(programLimited(count: 2, premium: false), isFalse);
    });

    test('never limits Premium or an unknown status', () {
      expect(programLimited(count: 9, premium: true), isFalse);
      expect(programLimited(count: 9, premium: null), isFalse);
    });
  });

  group('requireProgramSlot', () {
    Future<(bool, int)> ask(
      int count,
      bool? premium, {
      bool bought = false,
    }) async {
      var paywalls = 0;
      final allowed = await requireProgramSlot(
        count: count,
        premium: premium,
        paywall: () async {
          paywalls++;
          return bought;
        },
      );
      return (allowed, paywalls);
    }

    test('is true without the paywall under the limit', () async {
      expect(await ask(2, false), (true, 0));
    });

    test('opens the paywall for a free user at the limit', () async {
      expect(await ask(3, false), (false, 1));
      expect(await ask(3, false, bought: true), (true, 1));
    });

    test('never limits Premium or an unknown status', () async {
      expect(await ask(9, true), (true, 0));
      expect(await ask(9, null), (true, 0));
    });
  });

  group('ProgramListState', () {
    ProgramListState listOf(int count, {bool? premium}) => ProgramListState(
      status: ProgramListStatus.ready,
      programs: [for (var i = 0; i < count; i++) program(id: 'p$i')],
      premium: premium,
    );

    test('is at the limit with three programs and no Premium', () {
      expect(listOf(3, premium: false).atProgramLimit, isTrue);
      expect(listOf(2, premium: false).atProgramLimit, isFalse);
      expect(listOf(3, premium: true).atProgramLimit, isFalse);
      expect(listOf(3).atProgramLimit, isFalse);
    });

    test('is over the limit only beyond three programs without Premium', () {
      expect(listOf(3, premium: false).overProgramLimit, isFalse);
      expect(listOf(5, premium: false).overProgramLimit, isTrue);
      expect(listOf(5, premium: true).overProgramLimit, isFalse);
      expect(listOf(5).overProgramLimit, isFalse);
    });
  });
}
