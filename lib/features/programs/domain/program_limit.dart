/// How many saved programs a user without Premium keeps.
const freeProgramLimit = 3;

/// Whether [count] saved programs leave no room for another one.
bool programLimitReached(int count) => count >= freeProgramLimit;

/// Whether a user is held to the limit and has met it. [premium] is null
/// while unknown, which never limits.
bool programLimited({required int count, required bool? premium}) =>
    premium == false && programLimitReached(count);
