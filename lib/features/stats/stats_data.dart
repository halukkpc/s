import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/domain/difficulty.dart';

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
    required this.restDaysLeft,
    required this.lastSevenDaysMinutes,
    required this.levels,
  });

  final int solved;
  final int streak;
  final int flawlessPercent;
  final int longestStreak;
  final int restDaysLeft;

  /// En eskiden bugüne 7 değer; null = o gün çözülmedi.
  final List<int?> lastSevenDaysMinutes;
  final Map<Difficulty, LevelStats> levels;
}

// TODO: Gerçek oyun kayıtlarından hesaplanacak. Şimdilik tasarımdaki örnek veri.
final statsProvider = Provider<StatsSnapshot>(
  (ref) => const StatsSnapshot(
    solved: 14,
    streak: 6,
    flawlessPercent: 92,
    longestStreak: 21,
    restDaysLeft: 2,
    lastSevenDaysMinutes: [9, null, 7, 12, 6, 8, 5],
    levels: {
      Difficulty.veryEasy: LevelStats(
        solved: 3,
        bestSeconds: 161,
        averageSeconds: 215,
      ),
      Difficulty.easy: LevelStats(
        solved: 4,
        bestSeconds: 238,
        averageSeconds: 320,
      ),
      Difficulty.medium: LevelStats(
        solved: 4,
        bestSeconds: 372,
        averageSeconds: 527,
      ),
      Difficulty.hard: LevelStats(
        solved: 2,
        bestSeconds: 690,
        averageSeconds: 912,
      ),
      Difficulty.expert: LevelStats(solved: 1, bestSeconds: 1144),
      Difficulty.nightmare: LevelStats(solved: 0),
    },
  ),
);
