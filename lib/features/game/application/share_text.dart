import '../../../core/utils/tr_date.dart';
import 'game_state.dart';

/// Bitiş penceresindeki "Paylaş" metni, ör.:
///
///   Sudoku · Günün bulmacası, 8 Aralık
///   Kolay · 04:12 · 0 hata
///   3 gün seri
String resultShareText(GameState game, {int? streak, bool newRecord = false}) {
  final s = game.session;
  final date = s.dailyDate;
  return [
    date == null
        ? 'Sudoku · ${s.title}'
        : 'Sudoku · ${s.title}, ${TrDate.dayMonth(date)}',
    [
      game.puzzle.difficulty.label,
      formatClock(game.elapsedSeconds),
      '${game.mistakes} hata',
      if (game.hintsLeft < GameState.maxHints)
        '${GameState.maxHints - game.hintsLeft} ipucu',
    ].join(' · '),
    if (newRecord) 'Yeni rekor!',
    if (streak != null && streak > 1) '$streak gün seri',
  ].join('\n');
}
