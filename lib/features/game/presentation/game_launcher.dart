import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/tr_date.dart';
import '../application/game_controller.dart';
import '../application/game_state.dart';
import '../data/puzzle_repository.dart';
import '../domain/difficulty.dart';
import 'game_screen.dart';

/// Oyun başlatma/devam ettirme ve oyun ekranını açma.
abstract final class GameLauncher {
  static String dailyId(DateTime date) => 'daily-${TrDate.key(date)}';

  /// Bu güne ait yarım kalmış bir oyun varsa ona döner, yoksa yenisini başlatır.
  static Future<void> openDaily(
    BuildContext context,
    WidgetRef ref,
    DateTime date,
  ) {
    final id = dailyId(date);
    final current = ref.read(gameControllerProvider);
    if (current == null || current.session.id != id || current.completed) {
      final puzzle = ref.read(puzzleRepositoryProvider).daily(date);
      final isToday = TrDate.sameDay(date, ref.read(todayProvider));
      ref
          .read(gameControllerProvider.notifier)
          .start(
            GameSession(
              id: id,
              title: isToday ? 'Günün bulmacası' : 'Arşiv bulmacası',
              subtitle: '${puzzle.difficulty.label} · ${TrDate.dayMonth(date)}',
              dailyDate: date,
            ),
            puzzle,
          );
    }
    return _push(context);
  }

  static Future<void> openNew(
    BuildContext context,
    WidgetRef ref,
    Difficulty difficulty, {
    bool zen = false,
  }) {
    final puzzle = ref.read(puzzleRepositoryProvider).random(difficulty);
    ref
        .read(gameControllerProvider.notifier)
        .start(
          GameSession(
            id: 'new-${DateTime.now().microsecondsSinceEpoch}',
            title: zen ? 'Zen' : 'Yeni oyun',
            subtitle: zen ? 'Zen modu · ${difficulty.label}' : difficulty.label,
            zen: zen,
          ),
          puzzle,
        );
    return _push(context);
  }

  /// Bellekteki yarım kalmış oyunu olduğu gibi açar.
  static Future<void> resume(BuildContext context) => _push(context);

  static Future<void> _push(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const GameScreen()));
}
