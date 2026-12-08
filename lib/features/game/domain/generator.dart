import 'dart:math';

import 'difficulty.dart';
import 'puzzle.dart';

/// Zorluğa göre hedeflenen ipucu (verili rakam) sayısı. Daha az ipucu daha
/// zor bulmaca demektir; tek çözüm koşulu her seviyede korunur.
const _targetClues = {
  Difficulty.veryEasy: 45,
  Difficulty.easy: 38,
  Difficulty.medium: 32,
  Difficulty.hard: 28,
  Difficulty.expert: 26,
  Difficulty.nightmare: 24,
};

/// Hedefe inilemezse denenecek en fazla tahta sayısı. Üretim arayüz iş
/// parçacığında çalıştığı için hedefler de hızlı ulaşılabilir seçildi: 23 ve
/// altı ipucu en kötü durumda 5 kat daha uzun sürüyordu.
const _maxAttempts = 12;

/// [seed] aynı kaldıkça aynı bulmacayı üretir.
///
/// Rastgele dolu bir tahta kurulur ve hücreler boşaltılır (bkz. [_dig]).
/// Zor seviyelerde hedef ipucu sayısına inilemezse yeni tahtalar denenir;
/// en az ipuçlu olanı seçilir.
Puzzle generatePuzzle({
  required String id,
  required int seed,
  required Difficulty difficulty,
}) {
  final random = Random(seed);
  final target = _targetClues[difficulty]!;

  late List<int> bestGivens, bestSolution;
  var bestClues = 82;
  for (var attempt = 0; attempt < _maxAttempts; attempt++) {
    final solution = List<int>.filled(81, 0);
    _Solver(solution, random: random).solve();
    final givens = _dig(solution, target, random);
    final clues = givens.where((v) => v != 0).length;
    if (clues < bestClues) {
      bestClues = clues;
      bestGivens = givens;
      bestSolution = solution;
    }
    if (bestClues <= target) break;
  }

  return Puzzle(
    id: id,
    difficulty: difficulty,
    givens: bestGivens,
    solution: bestSolution,
  );
}

/// Önce merkeze göre simetrik çiftler (göze hoş gelen düzen), hedefe
/// ulaşılamazsa tek tek hücreler boşaltılır. Tek çözüm bozulursa geri konur.
List<int> _dig(List<int> solution, int target, Random random) {
  final givens = List<int>.of(solution);
  var clues = 81;

  final pairs = List<int>.generate(41, (i) => i)..shuffle(random);
  for (final i in pairs) {
    if (clues <= target) return givens;
    final j = 80 - i; // 40 kendisiyle eş.
    final a = givens[i], b = givens[j];
    givens[i] = 0;
    givens[j] = 0;
    if (countSolutions(givens) == 1) {
      clues -= i == j ? 1 : 2;
    } else {
      givens[i] = a;
      givens[j] = b;
    }
  }

  final cells = List<int>.generate(81, (i) => i)..shuffle(random);
  for (final i in cells) {
    if (clues <= target) break;
    if (givens[i] == 0) continue;
    final v = givens[i];
    givens[i] = 0;
    if (countSolutions(givens) == 1) {
      clues--;
    } else {
      givens[i] = v;
    }
  }
  return givens;
}

/// [grid]'in çözüm sayısı; [limit]'e ulaşınca saymayı bırakır.
int countSolutions(List<int> grid, {int limit = 2}) =>
    _Solver(List<int>.of(grid), limit: limit).solve();

/// Bit maskeli geri izlemeli çözücü. Her adımda en az adayı olan boş hücreyi
/// seçer; [random] verilirse adayları karıştırarak rastgele bir çözüm bulur.
class _Solver {
  _Solver(this.grid, {this.random, this.limit = 1});

  final List<int> grid;
  final Random? random;
  final int limit;

  final _rows = List<int>.filled(9, 0);
  final _cols = List<int>.filled(9, 0);
  final _boxes = List<int>.filled(9, 0);
  var _count = 0;

  static int _box(int i) => (i ~/ 27) * 3 + (i % 9) ~/ 3;

  /// Bulunan çözüm sayısı (en çok [limit]). limit 1 ise [grid] çözümle dolar.
  int solve() {
    for (var i = 0; i < 81; i++) {
      final v = grid[i];
      if (v == 0) continue;
      final bit = 1 << v;
      final r = i ~/ 9, c = i % 9, b = _box(i);
      if ((_rows[r] | _cols[c] | _boxes[b]) & bit != 0) return 0;
      _rows[r] |= bit;
      _cols[c] |= bit;
      _boxes[b] |= bit;
    }
    _search();
    return _count;
  }

  /// Sayma bitince true döner (çözüm tahtada kalır).
  bool _search() {
    var best = -1, bestMask = 0, bestCount = 10;
    for (var i = 0; i < 81; i++) {
      if (grid[i] != 0) continue;
      final mask = ~(_rows[i ~/ 9] | _cols[i % 9] | _boxes[_box(i)]) & 0x3FE;
      final n = _bitCount(mask);
      if (n == 0) return false;
      if (n < bestCount) {
        best = i;
        bestMask = mask;
        bestCount = n;
        if (n == 1) break;
      }
    }
    if (best == -1) {
      _count++;
      return _count >= limit;
    }

    final candidates = [
      for (var v = 1; v <= 9; v++)
        if (bestMask & (1 << v) != 0) v,
    ];
    if (random != null) candidates.shuffle(random);

    final r = best ~/ 9, c = best % 9, b = _box(best);
    for (final v in candidates) {
      final bit = 1 << v;
      grid[best] = v;
      _rows[r] |= bit;
      _cols[c] |= bit;
      _boxes[b] |= bit;
      if (_search()) return true;
      grid[best] = 0;
      _rows[r] &= ~bit;
      _cols[c] &= ~bit;
      _boxes[b] &= ~bit;
    }
    return false;
  }

  static int _bitCount(int x) {
    var n = 0;
    while (x != 0) {
      x &= x - 1;
      n++;
    }
    return n;
  }
}
