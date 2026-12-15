import 'board.dart';
import 'rng.dart';

/// Dolu ızgaradan tek çözümü koruyarak ipucu siler.
///
/// Hücreler merkeze göre 180° simetrik çiftler halinde, rastgele sırayla
/// denenir; çözüm tekliği bozulursa çift geri konur. Sonuç simetri altında
/// minimaldir. [singles] true ise ardından tek tek hücreler de denenir
/// (simetri bozulur, bulmaca tam minimal olur ve genelde zorlaşır).
List<int> digHoles(List<int> solution, Rng rng, {bool singles = false}) {
  // Tek tahta yerinde güncellenir: hücre silinir, tek çözüm bozulursa geri konur.
  final board = Board(solution);

  final pairs = List<int>.generate(41, (i) => i); // 40 kendisiyle eş
  rng.shuffle(pairs);
  for (final i in pairs) {
    final cells = i == 80 - i ? [i] : [i, 80 - i];
    for (final c in cells) {
      board.remove(c);
    }
    if (!stillUniqueOn(board, solution, cells)) {
      for (final c in cells) {
        board.place(c, solution[c]);
      }
    }
  }

  if (singles) {
    final cells = List<int>.generate(81, (i) => i);
    rng.shuffle(cells);
    for (final i in cells) {
      if (board.cells[i] == 0) continue;
      board.remove(i);
      if (!stillUniqueOn(board, solution, [i])) board.place(i, solution[i]);
    }
  }
  return List.of(board.cells);
}

/// Çözümden rastgele simetrik çiftler geri koyarak ipucu sayısını
/// [target]'a çıkarır. İpucu eklemek bulmacayı hiçbir zaman zorlaştırmaz.
List<int> addClues(List<int> givens, List<int> solution, Rng rng, int target) {
  final p = List<int>.of(givens);
  var clues = p.where((v) => v != 0).length;
  final pairs = List<int>.generate(41, (i) => i);
  rng.shuffle(pairs);
  for (final i in pairs) {
    if (clues >= target) break;
    final j = 80 - i;
    if (p[i] != 0 && p[j] != 0) continue;
    for (final k in i == j ? [i] : [i, j]) {
      if (p[k] == 0) {
        p[k] = solution[k];
        clues++;
      }
    }
  }
  return p;
}
