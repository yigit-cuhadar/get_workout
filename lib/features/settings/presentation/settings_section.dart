import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../programs/presentation/program_text.dart';
import '../domain/user_settings.dart';
import 'app_language.dart';
import 'first_weekday.dart';
import 'settings_cubit.dart';
import 'warmup_settings_page.dart';

/// The Units and Workout groups of the settings. Needs [SettingsCubit]
/// above it.
class WorkoutSettingsGroups extends StatelessWidget {
  const WorkoutSettingsGroups({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.select(
      (SettingsCubit cubit) => cubit.state.settings,
    );
    final cubit = context.read<SettingsCubit>();
    final rest = settings.restTimer;
    return SettingsColumn(
      children: [
        SettingsGroup(
          title: l10n.settingsUnits,
          rows: [
            ChoiceSettingRow(
              title: l10n.settingsWeight,
              values: WeightUnit.values,
              selected: settings.weightUnit,
              labelOf: l10n.weightUnitLabel,
              onChanged: (unit) =>
                  cubit.update(settings.copyWith(weightUnit: unit)),
            ),
            ChoiceSettingRow(
              title: l10n.settingsLength,
              values: LengthUnit.values,
              selected: settings.lengthUnit,
              labelOf: (unit) => switch (unit) {
                LengthUnit.cm => l10n.unitCm,
                LengthUnit.inch => l10n.unitIn,
              },
              onChanged: (unit) =>
                  cubit.update(settings.copyWith(lengthUnit: unit)),
            ),
          ],
        ),
        SettingsGroup(
          title: l10n.settingsWorkout,
          rows: [
            ChoiceSettingRow(
              title: l10n.settingsEffort,
              subtitle: l10n.settingsEffortInfo,
              values: _EffortChoice.values,
              selected: settings.askEffort
                  ? _EffortChoice.values.byName(settings.effortScale.name)
                  : _EffortChoice.off,
              labelOf: (choice) => switch (choice) {
                _EffortChoice.off => l10n.effortOff,
                _EffortChoice.byFeel => l10n.settingDefault(l10n.effortByFeel),
                _EffortChoice.rir => l10n.effortRir,
                _EffortChoice.rpe => l10n.effortRpe,
              },
              detailOf: (choice) => switch (choice) {
                _EffortChoice.off => null,
                _EffortChoice.byFeel => l10n.effortByFeelInfo,
                _EffortChoice.rir => l10n.effortRirInfo,
                _EffortChoice.rpe => l10n.effortRpeInfo,
              },
              // Off keeps the scale efforts are shown and picked in.
              onChanged: (choice) => cubit.update(
                choice == _EffortChoice.off
                    ? settings.copyWith(askEffort: false)
                    : settings.copyWith(
                        askEffort: true,
                        effortScale: EffortScale.values.byName(choice.name),
                      ),
              ),
            ),
            ChoiceSettingRow(
              title: l10n.settingsProgression,
              subtitle: l10n.settingsProgressionInfo,
              values: ProgressionMode.values,
              selected: settings.progression,
              labelOf: (mode) => switch (mode) {
                ProgressionMode.off => l10n.progressionOff,
                ProgressionMode.suggest => l10n.settingDefault(
                  l10n.progressionSuggest,
                ),
                ProgressionMode.autofill => l10n.progressionAutofill,
              },
              detailOf: (mode) => switch (mode) {
                ProgressionMode.off => l10n.progressionOffInfo,
                ProgressionMode.suggest => l10n.progressionSuggestInfo,
                ProgressionMode.autofill => l10n.progressionAutofillInfo,
              },
              onChanged: (mode) =>
                  cubit.update(settings.copyWith(progression: mode)),
            ),
            ListRow(
              title: l10n.settingsAutoWarmups,
              detail: l10n.warmupSettingsSummary(settings.warmups),
              end: ListRowEnd.chevron,
              onTap: () => context.push(Routes.warmupSettings),
            ),
            ListRow(
              title: l10n.settingsRestTimer,
              detail: rest.enabled
                  ? l10n.settingsRestTimerSummary(
                      l10n.restClock(rest.defaultS),
                      l10n.restAlertLabel(rest.alert),
                    )
                  : l10n.settingsRestTimerOff,
              end: ListRowEnd.chevron,
              onTap: () => context.push(Routes.restTimerSettings),
            ),
            ListRow(
              title: l10n.settingsBarPlates,
              detail: l10n.barPlatesSummary(settings),
              end: ListRowEnd.chevron,
              onTap: () => context.push(Routes.barPlates),
            ),
            ListRow(
              title: l10n.settingsKeepScreenOn,
              detail: l10n.settingsKeepScreenOnInfo,
              trailing: ForgeSwitch(
                value: settings.keepScreenOn,
                onChanged: (on) =>
                    cubit.update(settings.copyWith(keepScreenOn: on)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The effort setting's choices: a scale the question asks in, or no
/// question.
enum _EffortChoice { off, byFeel, rir, rpe }

/// The Appearance group: light, dark or the system's, the first day of
/// the week and the app's language. Needs [SettingsCubit] above it.
class AppearanceGroup extends StatelessWidget {
  const AppearanceGroup({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.select(
      (SettingsCubit cubit) => cubit.state.settings,
    );
    final cubit = context.read<SettingsCubit>();
    final phoneFirstWeekday = context.watchDeviceFirstWeekday();
    final devicePicked = devicePickedLocale();
    return SettingsGroup(
      title: l10n.settingsAppearance,
      rows: [
        AppearanceSetting(
          label: l10n.settingsAppearance,
          lightLabel: l10n.themeLight,
          darkLabel: l10n.themeDark,
          systemLabel: l10n.themeSystem,
          value: switch (settings.themePreference) {
            ThemePreference.system => ThemeMode.system,
            ThemePreference.light => ThemeMode.light,
            ThemePreference.dark => ThemeMode.dark,
          },
          onChanged: (mode) => cubit.update(
            settings.copyWith(
              themePreference: switch (mode) {
                ThemeMode.system => ThemePreference.system,
                ThemeMode.light => ThemePreference.light,
                ThemeMode.dark => ThemePreference.dark,
              },
            ),
          ),
        ),
        ChoiceSettingRow(
          title: l10n.settingsWeekStart,
          values: WeekStart.values,
          selected: settings.weekStart,
          labelOf: (start) => switch (start) {
            WeekStart.automatic => l10n.weekStartAutomatic(
              l10n.weekdayLong(phoneFirstWeekday),
            ),
            WeekStart.monday => l10n.weekdayLong(DateTime.monday),
            WeekStart.sunday => l10n.weekdayLong(DateTime.sunday),
            WeekStart.saturday => l10n.weekdayLong(DateTime.saturday),
          },
          onChanged: (start) =>
              cubit.update(settings.copyWith(weekStart: start)),
        ),
        ListRow(
          title: l10n.settingsLanguage,
          value: switch (settings.language) {
            AppLanguage.automatic => l10n.languageAutomatic(
              languageOwnName(AppLanguage.automatic, devicePicked),
            ),
            final language => languageOwnName(language, devicePicked),
          },
          end: ListRowEnd.chevron,
          onTap: () async {
            final picked = await showChoiceSheet(
              context,
              title: l10n.settingsLanguage,
              values: AppLanguage.values,
              selected: settings.language,
              labelOf: (language) => language == AppLanguage.automatic
                  ? l10n.settingAutomatic
                  : languageOwnName(language, devicePicked),
              detailOf: (language) => language == AppLanguage.automatic
                  ? '(${languageOwnName(language, devicePicked)})'
                  : null,
              form: ChoiceListForm.inline,
            );
            if (picked != null) {
              await cubit.update(settings.copyWith(language: picked));
            }
          },
        ),
      ],
    );
  }
}

extension SettingsText on AppLocalizations {
  String restAlertLabel(RestAlert alert) => switch (alert) {
    RestAlert.chimeVibrate => restAlertChimeVibrate,
    RestAlert.chime => restAlertChime,
    RestAlert.vibrate => restAlertVibrate,
    RestAlert.off => restAlertOff,
  };

  /// `20 kg bar · 25, 20, 15, 10, 5, 2.5, 1.25`: the barbell and the plate
  /// sizes, largest first.
  String barPlatesSummary(UserSettings settings) {
    final unit = settings.weightUnit;
    final number = NumberFormat.decimalPattern(localeName)
      ..maximumFractionDigits = 2;
    return settingsBarPlatesSummary(
      liftedWeightText(settings.barWeightKg, unit),
      settings.plates
          .map((plate) => number.format(unit.fromKg(plate.weightKg)))
          .join(', '),
    );
  }
}
