import 'package:forge_admin/forge_admin.dart';
import 'package:forge_core/forge_core.dart';

import '../app/router.dart';
import 'exercises/domain/exercise_admin_usecases.dart';
import 'exercises/domain/exercise_draft.dart';
import 'programs/domain/program_admin_usecases.dart';
import 'programs/domain/program_draft.dart';

/// The screens a pushed announcement can open besides Today (the form's
/// default, sending no link); the form adds a custom path.
const announcementDestinations = [
  AnnouncementDestination('Programs', Routes.programs),
  AnnouncementDestination('Program generator', Routes.programGenerator),
  AnnouncementDestination('Premium (paywall)', Routes.paywall),
  AnnouncementDestination('Progress', Routes.progress),
  AnnouncementDestination.item(
    'An exercise',
    itemLabel: 'Exercise',
    search: searchExercises,
    path: Routes.exercise,
  ),
  AnnouncementDestination.item(
    'A catalogue program',
    itemLabel: 'Program',
    search: searchCataloguePrograms,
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

/// The library's exercises, of every status, as the panel holds them now.
Future<Result<List<AnnouncementItem>>> searchExercises(String query) =>
    _search(sl<WatchExerciseRecords>()(), exerciseItem, query);

/// The catalogue's programs, of every status, as the panel holds them now.
Future<Result<List<AnnouncementItem>>> searchCataloguePrograms(String query) =>
    _search(sl<WatchProgramCards>()(), programItem, query);

AnnouncementItem exerciseItem(ExerciseRecord record) => AnnouncementItem(
  id: record.id,
  label: record.draft.name.isEmpty ? record.id : record.draft.name,
  detail: '${record.id} · ${record.draft.status.code}',
);

AnnouncementItem programItem(ProgramRecord record) {
  final name = record.draft.textOf('en').name;
  return AnnouncementItem(
    id: record.id,
    label: name.isEmpty ? record.id : name,
    detail: '${record.id} · ${record.draft.status.code}',
  );
}

Future<Result<List<AnnouncementItem>>> _search<T>(
  Stream<List<T>> records,
  AnnouncementItem Function(T) item,
  String query,
) => guard(() async {
  final all = await records.first;
  return matchingItems(all.map(item), query);
});
