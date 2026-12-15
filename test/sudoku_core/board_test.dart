import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/sudoku_core/board.dart';
import 'package:sudoku/sudoku_core/dig.dart';
import 'package:sudoku/sudoku_core/rng.dart';

const _puzzle =
    '530070000600195000098000060800060003400803001'
    '700020006060000280000419005000080079';
const _solution =
    '534678912672195348198342567859761423426853791'
    '713924856961537284287419635345286179';

List<int> _parse(String s) => [for (final ch in s.split('')) int.parse(ch)];

/// Dolu ızgara geçerli mi: her satır, sütun ve kutuda 1..9 birer kez.
bool _valid(List<int> g) {
  for (var k = 0; k < 9; k++) {
    var r = 0, c = 0, b = 0;
    for (var j = 0; j < 9; j++) {
      r |= 1 << g[k * 9 + j];
      c |= 1 << g[j * 9 + k];
      b |= 1 << g[((k ~/ 3) * 3 + j ~/ 3) * 9 + (k % 3) * 3 + j % 3];
    }
    if (r != 0x3FE || c != 0x3FE || b != 0x3FE) return false;
  }
  return true;
}

void main() {
  test('Rng: sabit tohum sabit dizi verir (altın liste)', () {
    final r = Rng(42);
    expect(
      [for (var i = 0; i < 5; i++) r.nextUint32()],
      [3411182454, 4240298984, 2665406856, 521658143, 2055070149],
    );
    final z = Rng(0);
    expect(z.nextUint32(), 1359758873);
  });

  test('Rng.shuffle bir permütasyon üretir ve tohuma bağlıdır', () {
    List<int> mixed(int seed) {
      final l = List<int>.generate(20, (i) => i);
      Rng(seed).shuffle(l);
      return l;
    }

    expect(mixed(7)..sort(), List<int>.generate(20, (i) => i));
    expect(mixed(7), mixed(7));
    expect(mixed(7), isNot(mixed(8)));
  });

  test('countSolutions: tek çözümlü bulmaca 1, boş ızgara limitte durur', () {
    expect(countSolutions(_parse(_puzzle)), 1);
    expect(countSolutions(List.filled(81, 0)), 2);
    expect(countSolutions(List.filled(81, 0), limit: 5), 5);
  });

  test('countSolutions: çakışan ipucu 0', () {
    final g = _parse(_puzzle)..[1] = 5; // satırda iki 5
    expect(countSolutions(g), 0);
  });

  test('solve bilinen çözümü bulur', () {
    expect(solve(_parse(_puzzle)), _parse(_solution));
  });

  test('generateFullGrid geçerli ve tohuma göre tekrarlanabilir', () {
    final a = generateFullGrid(Rng(1));
    expect(_valid(a), isTrue);
    expect(generateFullGrid(Rng(1)), a);
    expect(generateFullGrid(Rng(2)), isNot(a));
  });

  test('digHoles tek çözümlü, simetrik ve çözümle uyumlu', () {
    final rng = Rng(3);
    final sol = generateFullGrid(rng);
    final p = digHoles(sol, rng);
    expect(countSolutions(p), 1);
    for (var i = 0; i < 81; i++) {
      expect(p[i] == 0, p[80 - i] == 0, reason: 'simetri $i');
      if (p[i] != 0) expect(p[i], sol[i]);
    }
  });

  test('singles ile tam minimal: herhangi bir ipucu silinince 2 çözüm', () {
    final rng = Rng(4);
    final p = digHoles(generateFullGrid(rng), rng, singles: true);
    expect(countSolutions(p), 1);
    for (var i = 0; i < 81; i++) {
      if (p[i] == 0) continue;
      final q = List.of(p)..[i] = 0;
      expect(countSolutions(q), 2, reason: 'hücre $i');
    }
  });

  test('addClues hedefe kadar çözümden ipucu ekler', () {
    final rng = Rng(5);
    final sol = generateFullGrid(rng);
    final p = digHoles(sol, rng);
    final q = addClues(p, sol, rng, 40);
    final clues = q.where((v) => v != 0).length;
    expect(clues, inInclusiveRange(40, 41));
    for (var i = 0; i < 81; i++) {
      if (p[i] != 0) expect(q[i], p[i]);
      if (q[i] != 0) expect(q[i], sol[i]);
    }
  });
}
