import 'dart:async';

import 'package:forge_purchases/forge_purchases.dart';

import '../../exercises/domain/vocabulary.dart';
import '../../profile/presentation/profile_cubit.dart';
import '../../programs/presentation/program_list_cubit.dart';
import '../../settings/presentation/app_language.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/analytics.dart';

/// Keeps the user properties in step with their sources, each set when it
/// changes. `account` is forge_analytics' `AccountAnalytics`; `acquisition`
/// comes from the purchaser session, which applies the ad attribution.
class AnalyticsSession {
  AnalyticsSession({
    required ProfileCubit profile,
    required EntitlementCubit entitlement,
    required ProgramListCubit programs,
    required SettingsCubit settings,
    required this._analytics,
  }) {
    _subscriptions = [
      _follow<ProfileState>(profile.state, profile.stream, _profileChanged),
      _follow<EntitlementState>(
        entitlement.state,
        entitlement.stream,
        _entitlementChanged,
      ),
      _follow<ProgramListState>(
        programs.state,
        programs.stream,
        _programsChanged,
      ),
      _follow<SettingsState>(settings.state, settings.stream, _settingsChanged),
    ];
  }

  final Analytics _analytics;
  late final List<StreamSubscription<Object?>> _subscriptions;

  ({Level? level, Goal? goal, int? days})? _profile;
  PremiumTier? _tier;
  bool? _hasProgram;
  String? _language;

  static StreamSubscription<S> _follow<S>(
    S current,
    Stream<S> changes,
    void Function(S state) onState,
  ) {
    onState(current);
    return changes.listen(onState);
  }

  void _profileChanged(ProfileState state) {
    if (state.status != ProfileStatus.loaded) return;
    final profile = state.profile;
    final next = (
      level: profile.level,
      goal: profile.goal,
      days: profile.daysPerWeek,
    );
    final previous = _profile;
    _profile = next;
    if (previous?.level != next.level) {
      unawaited(_analytics.level(profile.level));
    }
    if (previous?.goal != next.goal) unawaited(_analytics.goal(profile.goal));
    if (previous?.days != next.days) {
      unawaited(_analytics.daysPerWeek(profile.daysPerWeek));
    }
  }

  void _entitlementChanged(EntitlementState state) {
    final tier = switch (state) {
      EntitlementUnknown() => null,
      EntitlementInactive() => PremiumTier.free,
      EntitlementActive(:final entitlement) =>
        entitlement.isInTrial ? PremiumTier.trial : PremiumTier.premium,
    };
    if (tier == null || tier == _tier) return;
    _tier = tier;
    unawaited(_analytics.premium(tier));
  }

  void _programsChanged(ProgramListState state) {
    if (state.status != ProgramListStatus.ready) return;
    final hasProgram = state.activeProgram != null;
    if (hasProgram == _hasProgram) return;
    _hasProgram = hasProgram;
    unawaited(_analytics.hasProgram(hasProgram));
  }

  /// The language the app shows, as `MaterialApp` is given it: automatic
  /// resolved to the phone's; once the user's settings are loaded, not the
  /// device defaults shown meanwhile.
  void _settingsChanged(SettingsState state) {
    if (!state.loaded) return;
    final language = languageCodeIn(state.settings.language);
    if (language == _language) return;
    _language = language;
    unawaited(_analytics.appLanguage(language));
  }

  Future<void> cancel() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
  }
}
