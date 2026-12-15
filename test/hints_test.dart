import 'package:flutter_test/flutter_test.dart';

import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/domain/hints.dart';
import 'package:sudoku/sudoku_core/generate.dart';

void main() {
  final p = const SamplePuzzleRepository().sample(Difficulty.medium);

  HintStep hint(List<int> values, {int selected = -1}) => findHint(
    values: values,
    solution: p.solution,
    givens: p.givens,
    selected: selected,
  );

  test('ipucu her zaman çözümdeki doğru rakamı verir', () {
    final values = List.of(p.givens);
    // Tahtayı ipuçlarıyla sonuna kadar çöz: her adım doğru ve boş bir hücre.
    for (var n = 0; n < 81; n++) {
      if (values.every((v) => v != 0)) break;
      final step = hint(values);
      expect(values[step.cell], 0);
      expect(step.digit, p.solution[step.cell]);
      values[step.cell] = step.digit;
    }
    expect(values, p.solution);
  });

  test('kolay bulmacada açıklama tek yer ya da tek aday olur', () {
    final step = hint(List.of(p.givens));
    expect(
      step.reason,
      anyOf(contains('yalnızca buraya'), contains('yalnızca ${step.digit}')),
    );
  });

  test('yanlış rakam önce düzeltilir', () {
    final values = List.of(p.givens);
    final i = values.indexOf(0);
    values[i] = p.solution[i] % 9 + 1;
    final step = hint(values);
    expect(step.cell, i);
    expect(step.reason, contains('yanlış'));
  });

  test('seçili boş hücreye ipucu verilir', () {
    final values = List.of(p.givens);
    final i = values.lastIndexOf(0);
    final step = hint(values, selected: i);
    expect(step.cell, i);
    expect(step.digit, p.solution[i]);
  });

  hintTechniqueTests();
}

void _solveWithHints(Level level, int seed, void Function(HintStep) check) {
  final p = generate(level, seed);
  final values = List.of(p.givens);
  for (var n = 0; n < 81 && values.contains(0); n++) {
    final step = findHint(
      values: values,
      solution: p.solution,
      givens: p.givens,
      selected: -1,
    );
    expect(values[step.cell], 0);
    expect(step.digit, p.solution[step.cell]);
    check(step);
    values[step.cell] = step.digit;
  }
  expect(values, p.solution);
}

void hintTechniqueTests() {
  test(
    'orta, zor ve uzman bulmacalarda ipucu elemeleri anar, hep mantıkla çözer',
    () {
      final reasons = <String>[];
      for (final level in [
        Level.medium,
        Level.hard,
        Level.expert,
        Level.nightmare,
      ]) {
        for (var seed = 0; seed < 12; seed++) {
          _solveWithHints(level, seed, (s) {
            expect(s.technique, isNotNull, reason: s.reason);
            expect(s.reason.length, lessThan(150), reason: s.reason);
            reasons.add(s.reason);
          });
        }
      }
      expect(reasons.where((r) => r.contains('Böylece')), isNotEmpty);
    },
  );

  test('seçili hücre için eleme sonrası açıklama', () {
    // Orta bulmacada ilk adımda tekliyle çözülemeyen bir hücre seçilir.
    final p = generate(Level.medium, 0);
    var explained = 0;
    for (var i = 0; i < 81; i++) {
      if (p.givens[i] != 0) continue;
      final s = findHint(
        values: p.givens,
        solution: p.solution,
        givens: p.givens,
        selected: i,
      );
      expect(s.cell, i);
      expect(s.digit, p.solution[i]);
      expect(s.reason, isNot(contains('ileri bir teknik')));
      if (s.reason.contains('Böylece')) explained++;
    }
    expect(explained, greaterThan(0));
  });
}
