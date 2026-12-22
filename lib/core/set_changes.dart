/// This set with the changes a picker made of the set it [opened] with, now
/// [picked]. What was added to this one or removed from it meanwhile stays
/// so.
extension SetChanges<T> on Set<T> {
  Set<T> withChanges({required Set<T> opened, required Set<T> picked}) => {
    ...difference(opened.difference(picked)),
    ...picked.difference(opened),
  };
}
