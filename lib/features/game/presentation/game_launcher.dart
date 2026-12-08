import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/tr_date.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../application/game_controller.dart';
import '../application/game_state.dart';
import '../data/puzzle_repository.dart';
import '../domain/difficulty.dart';
import 'game_screen.dart';

/// Oyun başlatma/devam ettirme ve oyun ekranını açma.
///
/// Aynı anda tek bir yarım oyun tutulur. Başka bir oyun başlatılacaksa yarım
/// oyunun silineceği söylenir ve onay istenir.
abstract final class GameLauncher {
  static String dailyId(DateTime date) => 'daily-${TrDate.key(date)}';

  /// Bu güne ait yarım kalmış bir oyun varsa ona döner, yoksa yenisini başlatır.
  static Future<void> openDaily(
    BuildContext context,
    WidgetRef ref,
    DateTime date,
  ) async {
    final id = dailyId(date);
    final current = ref.read(gameControllerProvider);
    if (current == null || current.session.id != id || current.completed) {
      if (!await _confirmReplace(context, ref, keepId: id)) return;
      if (!context.mounted) return;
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
    bool replaceConfirmed = false,
  }) async {
    if (!replaceConfirmed && !await _confirmReplace(context, ref)) return;
    if (!context.mounted) return;
    startNew(ref, difficulty, zen: zen);
    return _push(context);
  }

  /// Ekran açmadan yeni oyun başlatır (oyun ekranındaki "Yeni oyun" için).
  static void startNew(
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
  }

  /// Bellekteki yarım kalmış oyunu olduğu gibi açar.
  static Future<void> resume(BuildContext context) => _push(context);

  /// Bitmemiş başka bir oyun varsa silinmeden önce sorar. [keepId] o oyunun
  /// kendisiyse (ona dönülüyorsa) sormaz.
  static Future<bool> _confirmReplace(
    BuildContext context,
    WidgetRef ref, {
    String? keepId,
  }) async {
    final current = ref.read(gameControllerProvider);
    if (current == null || current.completed || current.session.id == keepId) {
      return true;
    }
    final s = current.session;
    final name = s.title == s.subtitle ? s.title : '${s.title} (${s.subtitle})';
    return showConfirmDialog(
      context,
      title: 'Yarım oyun silinsin mi?',
      message:
          'Devam eden bir oyunun var: $name, '
          '${current.filledCount}/81 dolu. Yeni oyunu başlatırsan bu '
          'oyun silinir.',
      cancelLabel: 'Vazgeç',
      confirmLabel: 'Başlat',
      destructive: true,
    );
  }

  static Future<void> _push(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const GameScreen()));
}
