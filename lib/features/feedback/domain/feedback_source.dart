/// Where the user opened the feedback form, stored by its name; the names
/// are the ones `firestore.rules` accepts.
enum FeedbackSource {
  /// Profile › Help & feedback.
  profile,

  /// "Write to us" after answering "Not really" to the review prompt.
  rating,
}
