import 'package:forge_admin/forge_admin.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_firebase/forge_firebase.dart';

import '../app/router.dart';
import 'exercises/domain/exercise_draft.dart';
import 'programs/domain/program_draft.dart';

/// The screens a pushed announcement can open besides Today (the form's
/// default, sending no link); the form adds a custom path. [exercises] and
/// [programs] find the items.
List<AnnouncementDestination> announcementDestinations({
  required AnnouncementItemSearch exercises,
  required AnnouncementItemSearch programs,
}) => [
  const AnnouncementDestination('Programs', Routes.programs),
  const AnnouncementDestination('Program generator', Routes.programGenerator),
  const AnnouncementDestination('Premium (paywall)', Routes.paywall),
  const AnnouncementDestination('Progress', Routes.progress),
  AnnouncementDestination.item(
    'An exercise',
    itemLabel: 'Exercise',
    search: exercises,
    path: Routes.exercise,
  ),
  AnnouncementDestination.item(
    'A catalogue program',
    itemLabel: 'Program',
    search: programs,
    path: Routes.catalogueProgram,
  ),
];

/// How many items one search shows.
const announcementSearchLimit = 20;

/// The [items] whose label or id holds [query], ignoring case, by label;
/// at most [announcementSearchLimit].
List<AnnouncementItem> matchingItems(
  Iterable<AnnouncementItem> items,
  String query,
) {
  final needle = query.trim().toLowerCase();
  final matches = [
    for (final item in items)
      if (item.label.toLowerCase().contains(needle) ||
          item.id.toLowerCase().contains(needle))
        item,
  ]..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
  return matches.take(announcementSearchLimit).toList();
}

/// The [records] as they are now, as items ([item]) matching [query].
Future<Result<List<AnnouncementItem>>> searchItems<T>(
  Stream<List<T>> records,
  AnnouncementItem Function(T) item,
  String query,
) => guard(() async {
  final all = await records.first;
  return matchingItems(all.map(item), query);
}, mapper: mapFirebaseError);

/// An exercise of every status, by name.
AnnouncementItem exerciseItem(ExerciseRecord record) => AnnouncementItem(
  id: record.id,
  label: record.draft.name.isEmpty ? record.id : record.draft.name,
  detail: '${record.id} · ${record.draft.status.code}',
);

/// A catalogue program of every status, by its English name.
AnnouncementItem programItem(ProgramRecord record) {
  final name = record.draft.textOf('en').name;
  return AnnouncementItem(
    id: record.id,
    label: name.isEmpty ? record.id : name,
    detail: '${record.id} · ${record.draft.status.code}',
  );
}
