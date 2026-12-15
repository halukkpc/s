import 'package:flutter_test/flutter_test.dart';

import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/domain/hints.dart';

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
}
