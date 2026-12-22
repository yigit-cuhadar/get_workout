import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../l10n/app_localizations.dart';
import 'settings_cubit.dart';

/// Tells the user when a settings change was not saved. It sits around every
/// page, so it is the one place that tells it, wherever the change was made.
/// Needs [SettingsCubit] above it.
class SettingsFailureNotice extends StatelessWidget {
  const SettingsFailureNotice({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocListener<SettingsCubit, SettingsState>(
        listenWhen: (previous, current) =>
            current.failure != null && current.failure != previous.failure,
        listener: (context, _) => showForgeSnackbar(
          context,
          message: AppLocalizations.of(context).settingsSaveFailed,
          error: true,
        ),
        child: child,
      );
}
