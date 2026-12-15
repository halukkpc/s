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
    const n = 300;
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
    // Örneklem tüm teknikleri kapsamalı ki test bir şey kanıtlasın.
    expect(used, containsAll(Technique.values), reason: '$used');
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
}
