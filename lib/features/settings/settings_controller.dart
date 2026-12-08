import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../reminder/reminder_service.dart';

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
    this.reminderMinutes = 9 * 60,
    this.themeMode = ThemeMode.system,
    this.haptics = true,
    this.sound = false,
  });

  final bool showErrors;
  final bool highlightSameDigits;
  final bool autoClearNotes;
  final bool showTimer;
  final bool dailyReminder;
  final DigitSize digitSize;

  /// Hatırlatma saati, gece yarısından itibaren dakika (09:00 = 540).
  final int reminderMinutes;

  /// Rakam girişi, hata ve bitişte titreşim.
  final bool haptics;

  /// Rakam girişinde sistem tıklama sesi.
  final bool sound;

  /// Sistem, açık ya da koyu tema.
  final ThemeMode themeMode;

  int get reminderHour => reminderMinutes ~/ 60;
  int get reminderMinute => reminderMinutes % 60;

  /// "09:00"
  String get reminderLabel =>
      '${reminderHour.toString().padLeft(2, '0')}:'
      '${reminderMinute.toString().padLeft(2, '0')}';

  AppSettings copyWith({
    bool? showErrors,
    bool? highlightSameDigits,
    bool? autoClearNotes,
    bool? showTimer,
    bool? dailyReminder,
    DigitSize? digitSize,
    int? reminderMinutes,
    ThemeMode? themeMode,
    bool? haptics,
    bool? sound,
  }) => AppSettings(
    showErrors: showErrors ?? this.showErrors,
    highlightSameDigits: highlightSameDigits ?? this.highlightSameDigits,
    autoClearNotes: autoClearNotes ?? this.autoClearNotes,
    showTimer: showTimer ?? this.showTimer,
    dailyReminder: dailyReminder ?? this.dailyReminder,
    digitSize: digitSize ?? this.digitSize,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    themeMode: themeMode ?? this.themeMode,
    haptics: haptics ?? this.haptics,
    sound: sound ?? this.sound,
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
  static const _reminderMinutes = 'settings.reminderMinutes';
  static const _themeMode = 'settings.themeMode';
  static const _haptics = 'settings.haptics';
  static const _sound = 'settings.sound';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  ReminderService get _reminder => ref.read(reminderServiceProvider);

  @override
  AppSettings build() {
    final p = ref.watch(sharedPreferencesProvider);
    const d = AppSettings();
    final minutes = p.getInt(_reminderMinutes);
    return AppSettings(
      showErrors: p.getBool(_showErrors) ?? d.showErrors,
      highlightSameDigits: p.getBool(_highlightSame) ?? d.highlightSameDigits,
      autoClearNotes: p.getBool(_autoClearNotes) ?? d.autoClearNotes,
      showTimer: p.getBool(_showTimer) ?? d.showTimer,
      dailyReminder: p.getBool(_dailyReminder) ?? d.dailyReminder,
      digitSize:
          DigitSize.values.asNameMap()[p.getString(_digitSize)] ?? d.digitSize,
      reminderMinutes: minutes != null && minutes >= 0 && minutes < 24 * 60
          ? minutes
          : d.reminderMinutes,
      themeMode:
          ThemeMode.values.asNameMap()[p.getString(_themeMode)] ?? d.themeMode,
      haptics: p.getBool(_haptics) ?? d.haptics,
      sound: p.getBool(_sound) ?? d.sound,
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

  /// Hatırlatmayı açar ya da kapatır. Açarken bildirim izni istenir; izin
  /// verilmezse ayar kapalı kalır ve false döner.
  Future<bool> setDailyReminder(bool v) async {
    if (v) {
      if (!await _reminder.requestPermission()) return false;
      await _reminder.scheduleDaily(
        hour: state.reminderHour,
        minute: state.reminderMinute,
      );
    } else {
      await _reminder.cancel();
    }
    await _prefs.setBool(_dailyReminder, v);
    state = state.copyWith(dailyReminder: v);
    return true;
  }

  /// Hatırlatma açıksa önce yeni saat kurulur, sonra kaydedilir; kurulum hata
  /// verirse eski saat geçerli kalır ve hata çağırana iletilir.
  Future<void> setReminderTime(int hour, int minute) async {
    if (state.dailyReminder) {
      await _reminder.scheduleDaily(hour: hour, minute: minute);
    }
    final minutes = hour * 60 + minute;
    await _prefs.setInt(_reminderMinutes, minutes);
    state = state.copyWith(reminderMinutes: minutes);
  }

  /// Açılışta çağrılır: hatırlatma açıksa planı tazeler (saat dilimi
  /// değişmiş ya da sistem planı silmiş olabilir).
  Future<void> syncReminder() async {
    if (!state.dailyReminder) return;
    await _reminder.scheduleDaily(
      hour: state.reminderHour,
      minute: state.reminderMinute,
    );
  }

  void setHaptics(bool v) {
    _prefs.setBool(_haptics, v);
    state = state.copyWith(haptics: v);
  }

  void setSound(bool v) {
    _prefs.setBool(_sound, v);
    state = state.copyWith(sound: v);
  }

  void setThemeMode(ThemeMode v) {
    _prefs.setString(_themeMode, v.name);
    state = state.copyWith(themeMode: v);
  }

  void setDigitSize(DigitSize v) {
    _prefs.setString(_digitSize, v.name);
    state = state.copyWith(digitSize: v);
  }
}

/// "1.0.0 (1)" biçiminde uygulama sürümü. main() içinde doldurulur;
/// testlerde ve önizlemelerde null kalır.
final appVersionProvider = Provider<String?>((ref) => null);
