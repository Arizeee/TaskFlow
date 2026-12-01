import 'package:flutter_riverpod/flutter_riverpod.dart';

/// User-controlled app preferences — pure front-end state.
///
/// Values live in memory only (no repository behind them yet): flipping a
/// toggle is instant and survives navigation, but resets on a fresh app
/// start, consistent with the mock-data phase.
class AppPreferences {
  const AppPreferences({
    required this.dailyReminder,
    required this.weeklySummary,
  });

  /// Morning nudge to review today's tasks and agenda.
  final bool dailyReminder;

  /// Sunday-evening recap of the week's tasks, sessions and habits.
  final bool weeklySummary;

  AppPreferences copyWith({bool? dailyReminder, bool? weeklySummary}) =>
      AppPreferences(
        dailyReminder: dailyReminder ?? this.dailyReminder,
        weeklySummary: weeklySummary ?? this.weeklySummary,
      );
}

/// In-memory preferences store. Defaults mirror the onboarding promise:
/// reminders on, weekly summary off until the user opts in.
class PreferencesNotifier extends Notifier<AppPreferences> {
  @override
  AppPreferences build() =>
      const AppPreferences(dailyReminder: true, weeklySummary: false);

  void setDailyReminder(bool value) =>
      state = state.copyWith(dailyReminder: value);

  void setWeeklySummary(bool value) =>
      state = state.copyWith(weeklySummary: value);
}

final preferencesProvider =
    NotifierProvider<PreferencesNotifier, AppPreferences>(
      PreferencesNotifier.new,
    );
