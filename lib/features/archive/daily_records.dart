import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/tr_date.dart';
import '../settings/settings_controller.dart';

/// Çözülen günlük bulmacalar: tarih anahtarı → en iyi süre (saniye).
/// Cihazda saklanır.
final dailyRecordsProvider =
    NotifierProvider<DailyRecordsController, Map<String, int>>(
      DailyRecordsController.new,
    );

class DailyRecordsController extends Notifier<Map<String, int>> {
  static const storageKey = 'records.daily';

  @override
  Map<String, int> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    // Bozuk ya da beklenmedik biçimdeki kayıtlar atlanır; uygulama çökmez.
    try {
      final raw = prefs.getString(storageKey);
      if (raw == null) return const {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final MapEntry(:key, :value) in decoded.entries)
          if (key is String && value is num && DateTime.tryParse(key) != null)
            key: value.toInt(),
      };
    } on Object {
      return const {};
    }
  }

  void markSolved(DateTime date, int seconds) {
    final key = TrDate.key(date);
    final previous = state[key];
    if (previous != null && previous <= seconds) return;
    state = {...state, key: seconds};
    ref
        .read(sharedPreferencesProvider)
        .setString(storageKey, jsonEncode(state));
  }

  /// Tüm kayıtları siler.
  void clear() {
    ref.read(sharedPreferencesProvider).remove(storageKey);
    state = const {};
  }
}

/// Bugünden (bugün henüz çözülmediyse dünden) geriye kesintisiz çözülen gün sayısı.
int currentStreak(Map<String, int> records, DateTime today) {
  var day = records.containsKey(TrDate.key(today))
      ? today
      : DateTime(today.year, today.month, today.day - 1);
  var count = 0;
  while (records.containsKey(TrDate.key(day))) {
    count++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return count;
}

/// Kayıtlardaki en uzun kesintisiz çözülen gün dizisi.
int longestStreak(Map<String, int> records) {
  final days = records.keys.map(DateTime.tryParse).nonNulls.toList()..sort();
  var best = 0;
  var run = 0;
  DateTime? previous;
  for (final d in days) {
    final next = previous == null
        ? null
        : DateTime(previous.year, previous.month, previous.day + 1);
    run = next != null && TrDate.sameDay(d, next) ? run + 1 : 1;
    if (run > best) best = run;
    previous = d;
  }
  return best;
}
