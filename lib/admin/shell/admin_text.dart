import 'package:forge_admin/forge_admin.dart';
import 'package:forge_core/forge_core.dart';

import '../../features/exercises/domain/vocabulary.dart';

/// A stored code as a label: `front_delt` → "Front delt". The app has no
/// localized vocabulary names yet; the codes are the vocabulary.
String codeLabel(Coded value) {
  // A code its words alone misread.
  if (value == SensitiveArea.elbowsWrists) return 'Elbows and wrists';
  return codeWords(value.code);
}

/// A stored code as words: `build_muscle` → "Build muscle".
String codeWords(String code) {
  final words = code.replaceAll('_', ' ');
  return words.isEmpty ? words : words[0].toUpperCase() + words.substring(1);
}

String codeLabels(Iterable<Coded> values) => values.map(codeLabel).join(', ');

/// What the panel says about a failed load or save; a missing document is
/// an exercise, the content most edited.
String failureMessage(Failure failure) => switch (failure) {
  NotFoundFailure() => 'This exercise does not exist.',
  _ => adminFailureMessage(failure),
};
