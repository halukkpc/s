import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/tr_date.dart';
import '../archive/daily_records.dart';
import '../game/domain/difficulty.dart';
import 'game_history.dart';

class LevelStats {
  const LevelStats({
    required this.solved,
    this.bestSeconds,
    this.averageSeconds,
  });

  final int solved;
  final int? bestSeconds;
  final int? averageSeconds;
}

class StatsSnapshot {
  const StatsSnapshot({
    required this.solved,
    required this.streak,
    required this.flawlessPercent,
    required this.longestStreak,
    required this.lastSevenDaysMinutes,
    required this.levels,
  });

  final int solved;
  final int streak;

  /// Hatasız bitirilen (Zen dışı) oyunların yüzdesi; oyun yoksa null.
  final int? flawlessPercent;
  final int longestStreak;

  /// En eskiden bugüne 7 değer: o gün çözülen oyunların toplam süresi
  /// (dakika, yukarı yuvarlanır); null = o gün süreli oyun bitirilmedi.
  final List<int?> lastSevenDaysMinutes;
  final Map<Difficulty, LevelStats> levels;
}

/// Kayıtlı oyun geçmişi ve günlük kayıtlardan hesaplanan istatistikler.
final statsProvider = Provider<StatsSnapshot>((ref) {
  final games = ref.watch(gameHistoryProvider);
  final records = ref.watch(dailyRecordsProvider);
  final today = ref.watch(todayProvider);
  return computeStats(games: games, records: records, today: today);
});

StatsSnapshot computeStats({
  required List<FinishedGame> games,
  required Map<String, int> records,
  required DateTime today,
}) {
  final timed = games.where((g) => !g.zen).toList();

  final lastSeven = [
    for (var i = 6; i >= 0; i--)
      () {
        final day = DateTime(today.year, today.month, today.day - i);
        final seconds = timed
            .where((g) => TrDate.sameDay(g.date, day))
            .fold<int?>(null, (sum, g) => (sum ?? 0) + g.seconds);
        return seconds == null ? null : (seconds / 60).ceil().clamp(1, 999);
      }(),
  ];

  final levels = {
    for (final d in Difficulty.values)
      d: () {
        final times = [
          for (final g in timed)
            if (g.difficulty == d) g.seconds,
        ];
        return LevelStats(
          solved: games.where((g) => g.difficulty == d).length,
          bestSeconds: times.isEmpty
              ? null
              : times.reduce((a, b) => a < b ? a : b),
          averageSeconds: times.isEmpty
              ? null
              : (times.reduce((a, b) => a + b) / times.length).round(),
        );
      }(),
  };

  return StatsSnapshot(
    solved: games.length,
    streak: currentStreak(records, today),
    flawlessPercent: timed.isEmpty
        ? null
        : (100 * timed.where((g) => g.mistakes == 0).length / timed.length)
              .round(),
    longestStreak: longestStreak(records),
    lastSevenDaysMinutes: lastSeven,
    levels: levels,
  );
}
