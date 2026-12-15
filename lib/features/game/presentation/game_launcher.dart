import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/tr_date.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../application/game_controller.dart';
import '../application/game_state.dart';
import '../data/puzzle_repository.dart';
import '../domain/difficulty.dart';
import '../domain/puzzle.dart';
import 'game_screen.dart';

/// Oyun başlatma/devam ettirme ve oyun ekranını açma.
///
/// Günlük bulmaca ve "Yeni oyun" ayrı yerlerde tutulur, birbirinin yerine
/// geçmez ([GameKind]). Aynı türden başka bir oyun başlatılacaksa o türün
/// yarım oyununun silineceği söylenir ve onay istenir.
abstract final class GameLauncher {
  static String dailyId(DateTime date) => 'daily-${TrDate.key(date)}';

  /// Bu güne ait yarım kalmış bir oyun varsa ona döner, yoksa yenisini başlatır.
  static Future<void> openDaily(
    BuildContext context,
    WidgetRef ref,
    DateTime date,
  ) async {
    final id = dailyId(date);
    // Açık bir "Yeni oyun" varsa kenara alınır, silinmez.
    ref.read(gameControllerProvider.notifier).activate(GameKind.daily);
    final current = ref.read(gameControllerProvider);
    if (current == null || current.session.id != id || current.over) {
      if (!await _confirmReplace(context, ref, GameKind.daily, keepId: id)) {
        return;
      }
      if (!context.mounted) return;
      final puzzle = await _wait(
        context,
        ref.read(dailyPuzzleProvider(date).future),
      );
      if (puzzle == null || !context.mounted) return;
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
    if (!replaceConfirmed &&
        !await _confirmReplace(context, ref, GameKind.free)) {
      return;
    }
    if (!context.mounted) return;
    if (!await startNew(context, ref, difficulty, zen: zen)) return;
    if (!context.mounted) return;
    return _push(context);
  }

  /// Ekran açmadan yeni oyun başlatır (oyun ekranındaki "Yeni oyun" için).
  /// Bulmaca hazırlanamadıysa, onay verilmediyse ya da ekran kapandıysa false
  /// döner. [confirm]: kenarda yarım bir "Yeni oyun" varsa silmeden önce sor.
  static Future<bool> startNew(
    BuildContext context,
    WidgetRef ref,
    Difficulty difficulty, {
    bool zen = false,
    bool confirm = false,
  }) async {
    if (confirm && !await _confirmReplace(context, ref, GameKind.free)) {
      return false;
    }
    if (!context.mounted) return false;
    // Kâbus'ta Zen modu yok: yanlış hakkı Kâbus'un parçası.
    if (difficulty == Difficulty.nightmare) zen = false;
    final puzzle = await _wait(
      context,
      ref.read(puzzleRepositoryProvider).random(difficulty),
    );
    if (puzzle == null || !context.mounted) return false;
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
    return true;
  }

  static bool _waiting = false;

  /// Bulmacayı bekler. Kısa sürmezse "hazırlanıyor" penceresi gösterilir
  /// (zor seviyeler birkaç yüz deneme gerektirebilir). Bu arada gelen ikinci
  /// istekler yok sayılır; hata olursa ya da beklenirken başka istek
  /// sürerken null döner.
  static Future<Puzzle?> _wait(
    BuildContext context,
    Future<Puzzle> puzzle,
  ) async {
    if (_waiting) return null;
    _waiting = true;
    var dialogOpen = false;
    final navigator = Navigator.of(context);
    final timer = Timer(const Duration(milliseconds: 250), () {
      if (!context.mounted) return;
      dialogOpen = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const _PreparingDialog(),
      ).whenComplete(() => dialogOpen = false);
    });
    try {
      return await puzzle;
    } catch (_) {
      return null;
    } finally {
      timer.cancel();
      _waiting = false;
      if (dialogOpen) navigator.pop();
    }
  }

  /// Bellekteki açık oyunu olduğu gibi açar.
  static Future<void> resume(BuildContext context) => _push(context);

  /// [kind] türünün yarım oyununu açar ("Devam et").
  static Future<void> resumeKind(
    BuildContext context,
    WidgetRef ref,
    GameKind kind,
  ) {
    ref.read(gameControllerProvider.notifier).activate(kind);
    return _push(context);
  }

  /// [kind] türünün bitmemiş başka bir oyunu varsa silinmeden önce sorar.
  /// [keepId] o oyunun kendisiyse (ona dönülüyorsa) sormaz. Diğer türün oyunu
  /// hiç sorulmaz: o silinmez.
  static Future<bool> _confirmReplace(
    BuildContext context,
    WidgetRef ref,
    GameKind kind, {
    String? keepId,
  }) async {
    final current = ref.read(unfinishedGameProvider(kind));
    if (current == null || current.session.id == keepId) return true;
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

class _PreparingDialog extends StatelessWidget {
  const _PreparingDialog();

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Dialog(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: 16),
            Flexible(
              child: Text('Bulmaca hazırlanıyor…', style: AppText.body(15.5)),
            ),
          ],
        ),
      ),
    ),
  );
}
