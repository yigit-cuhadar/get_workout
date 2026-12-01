/// How many saved programs a user without Premium keeps.
const freeProgramLimit = 3;

/// Whether [count] saved programs leave no room for another one.
bool programLimitReached(int count) => count >= freeProgramLimit;

/// Whether a user is held to the limit and has met it. [premium] is null
/// while unknown, which never limits.
bool programLimited({required int count, required bool? premium}) =>
    premium == false && programLimitReached(count);

/// Whether a program may be added to the [count] saved ones. A user held to
/// the limit gets [paywall], which tells whether Premium was bought there.
Future<bool> requireProgramSlot({
  required int count,
  required bool? premium,
  required Future<bool> Function() paywall,
}) async => !programLimited(count: count, premium: premium) || await paywall();
