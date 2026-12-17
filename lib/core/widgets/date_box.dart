import 'package:forge_ui/forge_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// The weekday a [DateBox] shows on [date] in [localeName]: the short name,
/// or the narrow one in languages whose short names do not fit the box with
/// the room English leaves.
String dateBoxWeekday(String localeName, DateTime date) => DateFormat(
  _narrow.contains(localeName.split('_').first) ? 'EEEEE' : 'E',
  localeName,
).format(date);

/// Their short names reach the box's edges, or today's ring, at the box's
/// text size. Polish's longest ("niedz.") is wide too, but stays: its
/// narrow letters repeat.
const _narrow = {'ar', 'he', 'th', 'vi'};

/// A row's leading [date]: [dateBoxWeekday] over the day of the month,
/// read out as the full date, since the narrow weekday is a single letter.
// It extends the box rather than wrapping it because ListRow styles its
// title by `leading is ListRowDateBox`.
class DateBox extends ListRowDateBox {
  DateBox(AppLocalizations l10n, DateTime date, {super.key, super.state})
    : _label = DateFormat.MMMMEEEEd(l10n.localeName).format(date),
      super(weekday: dateBoxWeekday(l10n.localeName, date), day: '${date.day}');

  final String _label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: _label,
    excludeSemantics: true,
    child: super.build(context),
  );
}
