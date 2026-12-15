import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/sudoku_core/board.dart';
import 'package:sudoku/sudoku_core/generate.dart';

const _tier = {
  Level.veryEasy: 0,
  Level.easy: 0,
  Level.medium: 1,
  Level.hard: 2,
  Level.expert: 3,
  Level.nightmare: 3,
};

void main() {
  for (final level in Level.values) {
    test('${level.name}: geçerli, tek çözümlü, istenen teknik grubunda', () {
      for (var seed = 0; seed < 3; seed++) {
        final p = generate(level, seed);
        expect(countSolutions(p.givens), 1);
        expect(solve(p.givens), p.solution);
        expect(p.rating.tier, _tier[level], reason: 'tohum $seed');
      }
    });
  }

  test('aynı tohum aynı bulmaca, farklı tohum farklı', () {
    expect(generate(Level.medium, 7).givens, generate(Level.medium, 7).givens);
    expect(
      generate(Level.medium, 7).givens,
      isNot(generate(Level.medium, 8).givens),
    );
  });

  test('kolay seviyeler daha çok ipuçlu, kâbus en az', () {
    expect(generate(Level.veryEasy, 1).clues, greaterThanOrEqualTo(45));
    expect(generate(Level.easy, 1).clues, greaterThanOrEqualTo(36));
    expect(generate(Level.nightmare, 1).clues, lessThanOrEqualTo(24));
  });
}
