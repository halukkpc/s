import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// main() içinde gerçek örnekle override edilir.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider override edilmeli'),
);

enum DigitSize {
  normal('Normal', 1.0),
  large('Büyük', 1.2);

  const DigitSize(this.label, this.scale);

  final String label;
  final double scale;
}

class AppSettings {
  const AppSettings({
    this.showErrors = true,
    this.highlightSameDigits = true,
    this.autoClearNotes = true,
    this.showTimer = false,
    this.dailyReminder = false,
    this.digitSize = DigitSize.normal,
  });

  final bool showErrors;
  final bool highlightSameDigits;
  final bool autoClearNotes;
  final bool showTimer;
  final bool dailyReminder;
  final DigitSize digitSize;

  AppSettings copyWith({
    bool? showErrors,
    bool? highlightSameDigits,
    bool? autoClearNotes,
    bool? showTimer,
    bool? dailyReminder,
    DigitSize? digitSize,
  }) => AppSettings(
    showErrors: showErrors ?? this.showErrors,
    highlightSameDigits: highlightSameDigits ?? this.highlightSameDigits,
    autoClearNotes: autoClearNotes ?? this.autoClearNotes,
    showTimer: showTimer ?? this.showTimer,
    dailyReminder: dailyReminder ?? this.dailyReminder,
    digitSize: digitSize ?? this.digitSize,
  );
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends Notifier<AppSettings> {
  static const _showErrors = 'settings.showErrors';
  static const _highlightSame = 'settings.highlightSameDigits';
  static const _autoClearNotes = 'settings.autoClearNotes';
  static const _showTimer = 'settings.showTimer';
  static const _dailyReminder = 'settings.dailyReminder';
  static const _digitSize = 'settings.digitSize';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    const d = AppSettings();
    return AppSettings(
      showErrors: p.getBool(_showErrors) ?? d.showErrors,
      highlightSameDigits: p.getBool(_highlightSame) ?? d.highlightSameDigits,
      autoClearNotes: p.getBool(_autoClearNotes) ?? d.autoClearNotes,
      showTimer: p.getBool(_showTimer) ?? d.showTimer,
      dailyReminder: p.getBool(_dailyReminder) ?? d.dailyReminder,
      digitSize:
          DigitSize.values.asNameMap()[p.getString(_digitSize)] ?? d.digitSize,
    );
  }

  void setShowErrors(bool v) {
    _prefs.setBool(_showErrors, v);
    state = state.copyWith(showErrors: v);
  }

  void setHighlightSameDigits(bool v) {
    _prefs.setBool(_highlightSame, v);
    state = state.copyWith(highlightSameDigits: v);
  }

  void setAutoClearNotes(bool v) {
    _prefs.setBool(_autoClearNotes, v);
    state = state.copyWith(autoClearNotes: v);
  }

  void setShowTimer(bool v) {
    _prefs.setBool(_showTimer, v);
    state = state.copyWith(showTimer: v);
  }

  // TODO: Bildirim altyapısı eklenince burada günlük bildirim planlanacak.
  void setDailyReminder(bool v) {
    _prefs.setBool(_dailyReminder, v);
    state = state.copyWith(dailyReminder: v);
  }

  void setDigitSize(DigitSize v) {
    _prefs.setString(_digitSize, v.name);
    state = state.copyWith(digitSize: v);
  }
}
