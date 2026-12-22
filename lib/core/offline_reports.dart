import 'package:forge_core/forge_core.dart';

/// A [Log.onError] that hands [report] everything but a [NetworkFailure]:
/// having no connection is no defect, and streams that retry log one every
/// few seconds. The developer log still has them.
void Function(Object error, StackTrace? stack, String reason) exceptOffline(
  void Function(Object error, StackTrace? stack, String reason) report,
) => (error, stack, reason) {
  if (error is! NetworkFailure) report(error, stack, reason);
};
