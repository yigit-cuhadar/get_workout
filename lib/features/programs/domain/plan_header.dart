import 'catalogue_program.dart';
import 'program.dart';
import 'program_editing.dart';
import 'program_schedule.dart';

/// What the plan page's header shows of a recommended program: each
/// training weekday with the short name of the day done on it, as the
/// training days sheet would place them first, and three figures, each
/// null while unknown.
typedef PlanHeader = ({
  Map<int, String> week,
  SessionMinutes? minutes,
  int? weeks,
  int? weeklySets,
});

/// [card]'s header, from its [days] once read (else from the card's own
/// list). The weekly sets count each day once, as Weekly volume counts a
/// program's week; [defaultName] names a day without a name by its index.
PlanHeader planHeader(
  CatalogueProgram card, {
  List<ProgramDay>? days,
  required String Function(int index) defaultName,
}) {
  final names = [
    if (days != null)
      for (final day in days) day.name
    else
      for (final day in card.dayList ?? const <CatalogueDay>[]) day.name,
  ];
  return (
    week: names.isEmpty
        ? const {}
        : {
            for (final MapEntry(key: weekday, value: index)
                in ProgramSchedule.suggestedSchedule(names.length).entries)
              weekday: dayShortName(names[index], defaultName(index)),
          },
    minutes: card.minutes,
    weeks: card.lengthWeeks,
    weeklySets: days?.fold<int>(
      0,
      (total, day) =>
          total + day.items.fold(0, (sets, item) => sets + item.sets),
    ),
  );
}

/// A day's name shortened to fit a weekday's tile: the first letter of
/// each word and every number whole ("Upper 1" is "U1", "Push A" is "PA"),
/// at most [_shortLength] characters; a blank name shortens [fallback].
String dayShortName(String name, String fallback) {
  final words = (name.trim().isEmpty ? fallback : name).trim().split(
    RegExp(r'\s+'),
  );
  final short = StringBuffer();
  for (final word in words) {
    if (word.isEmpty) continue;
    short.write(
      RegExp(r'^\d+$').hasMatch(word)
          ? word
          : String.fromCharCode(word.runes.first).toUpperCase(),
    );
  }
  final text = short.toString();
  return text.runes.length <= _shortLength
      ? text
      : String.fromCharCodes(text.runes.take(_shortLength));
}

const _shortLength = 3;
