import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/sudoku_core/board.dart';
import 'package:sudoku/sudoku_core/dig.dart';
import 'package:sudoku/sudoku_core/logic/logic_solver.dart';
import 'package:sudoku/sudoku_core/logic/techniques.dart';
import 'package:sudoku/sudoku_core/rng.dart';

void main() {
  test('combinations', () {
    expect(combinations(4, 2).toList(), [
      [0, 1],
      [0, 2],
      [0, 3],
      [1, 2],
      [1, 3],
      [2, 3],
    ]);
    expect(combinations(2, 3), isEmpty);
  });

  test('houses ve peers', () {
    expect(houses.length, 27);
    for (final h in houses) {
      expect(h.toSet().length, 9);
    }
    expect(peers.every((p) => p.length == 20), isTrue);
    expect(housesOf(40), [4, 13, 22]);
  });

  test('her teknik doğru: hiçbir adım çözümle çelişmez', () {
    final used = <Technique>{};
    var solved = 0;
    const n = 600;
    for (var seed = 0; seed < n; seed++) {
      final rng = Rng(seed);
      final solution = generateFullGrid(rng);
      final givens = digHoles(solution, rng, singles: seed.isOdd);
      final g = Grid(givens);
      while (!g.solved) {
        final step = nextStep(g);
        if (step == null) break;
        used.add(step.technique);
        if (step.isPlacement) {
          expect(step.digit, solution[step.cell!], reason: '$seed $step');
        } else {
          expect(step.eliminations, isNotEmpty);
          for (final (i, d) in step.eliminations) {
            expect(d, isNot(solution[i]), reason: '$seed $step');
            expect(g.has(i, d), isTrue, reason: 'zaten yok: $seed $step');
          }
        }
        step.applyTo(g);
        expect(g.broken, isFalse, reason: '$seed $step');
      }
      if (g.solved) {
        solved++;
        expect(g.values, solution);
      }
    }
    // Örneklem teknikleri kapsamalı ki test bir şey kanıtlasın. Dörtlüler
    // rastgele bulmacalarda çok nadir (2000'de 2 ve 0); aşağıda ayrıca sınanır.
    expect(
      used,
      containsAll(
        Technique.values.where(
          (t) => t != Technique.nakedQuad && t != Technique.hiddenQuad,
        ),
      ),
      reason: '$used',
    );
    expect(solved, greaterThan(n ~/ 2));
  });

  test('yalnızca teklilerle çözülen bulmaca yalnızca tekli kullanır', () {
    const puzzle =
        '530070000600195000098000060800060003400803001'
        '700020006060000280000419005000080079';
    final r = solveLogically([for (final c in puzzle.split('')) int.parse(c)]);
    expect(r.solved, isTrue);
    expect(r.steps.every((s) => s.technique.isSingle), isTrue);
  });

  test('bulucular Technique sırasıyla', () {
    expect(finderTiers.length, finders.length);
    // Zincir bulucusu üç tekniği (X-Chain, XY-Chain, AIC) birlikte arar.
    expect(finders.length, Technique.values.length - 2);
    for (final t in Technique.values.take(finders.length - 1)) {
      expect(finderTiers[t.index], t.tier, reason: t.name);
    }
  });

  // 1. satır: ilk dört hücre {1..6}, kalan beşi {5..9} adaylı.
  Grid quadRow() {
    final g = Grid(List.filled(81, 0));
    for (var c = 0; c < 9; c++) {
      g.cand[c] = c < 4 ? 0x3F : 0x1F0;
    }
    return g;
  }

  test('gizli dörtlü: 1-4 yalnızca ilk dört hücrede, 5 ve 6 silinir', () {
    final s = finders[Technique.hiddenQuad.index](quadRow())!;
    expect(s.technique, Technique.hiddenQuad);
    expect(s.houses, [0]);
    expect(s.eliminations.toSet(), {
      for (var c = 0; c < 4; c++) ...[(c, 5), (c, 6)],
    });
  });

  test('açık dörtlü: dört hücre yalnızca 1-4, birimin kalanından silinir', () {
    final g = Grid(List.filled(81, 0));
    for (var c = 0; c < 4; c++) {
      g.cand[c] = 0xF;
    }
    final s = finders[Technique.nakedQuad.index](g)!;
    expect(s.technique, Technique.nakedQuad);
    expect(s.cells, [0, 1, 2, 3]);
    expect(s.eliminations, contains((4, 1)));
    expect(s.eliminations.every((e) => e.$1 > 3 && e.$2 <= 4), isTrue);
  });
}
