// İpucu ve hata analizinin uç ve çelişki durumları (findHint).
import 'package:flutter_test/flutter_test.dart';

import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/domain/hints.dart';

void main() {
  final puzzle = const SamplePuzzleRepository().sample(Difficulty.medium);
  final givens = puzzle.givens;
  final solution = puzzle.solution;
  final empties = [
    for (var i = 0; i < 81; i++)
      if (givens[i] == 0) i,
  ];

  HintStep hint(List<int> values, {int selected = -1}) => findHint(
    values: values,
    solution: solution,
    givens: givens,
    selected: selected,
  );

  test('tek boş hücre kaldığında o hücreyi, doğru rakamla gösterir', () {
    final last = empties.last;
    final values = List.of(solution)..[last] = 0;
    final h = hint(values);
    expect(h.cell, last);
    expect(h.digit, solution[last]);
    expect(h.technique, isNotNull, reason: 'tek boş hücre mantıkla çözülür');
  });

  test('tahta dolu ama bir hücre yanlışsa o hücre gösterilir', () {
    final cell = empties[5];
    final wrong = solution[cell] % 9 + 1;
    final values = List.of(solution)..[cell] = wrong;
    final h = hint(values);
    expect(h.cell, cell);
    expect(h.digit, solution[cell]);
    expect(h.reason, contains('$wrong yanlış'));
  });

  test('birden çok yanlışta ilk yanlış (en küçük indeks) önce düzeltilir', () {
    final a = empties[3], b = empties[10];
    final values = List.of(givens)
      ..[b] = solution[b] % 9 + 1
      ..[a] = solution[a] % 9 + 1;
    expect(hint(values).cell, a);
  });

  test('satırda tekrar yaratan (çelişkili) giriş yanlış olarak bildirilir', () {
    // Boş bir hücreye, aynı satırdaki verilen rakamı yaz.
    final cell = empties.firstWhere(
      (i) => givens.sublist(i ~/ 9 * 9, i ~/ 9 * 9 + 9).any((v) => v != 0),
    );
    final row = givens.sublist(cell ~/ 9 * 9, cell ~/ 9 * 9 + 9);
    final dup = row.firstWhere((v) => v != 0);
    final values = List.of(givens)..[cell] = dup;
    final h = hint(values);
    expect(h.cell, cell);
    expect(h.digit, solution[cell]);
  });

  test('seçili hücre yanlışsa, başka yanlışlar olsa da önce o', () {
    final a = empties[0], b = empties[7];
    final values = List.of(givens)
      ..[a] = solution[a] % 9 + 1
      ..[b] = solution[b] % 9 + 1;
    expect(hint(values, selected: b).cell, b);
  });

  test('seçili hücre verilen ya da zaten doğruysa genel ipucu verilir', () {
    final given = givens.indexWhere((v) => v != 0);
    final h1 = hint(List.of(givens), selected: given);
    expect(givens[h1.cell], 0);

    final done = empties.first;
    final values = List.of(givens)..[done] = solution[done];
    final h2 = hint(values, selected: done);
    expect(h2.cell, isNot(done));
    expect(values[h2.cell], 0);
  });

  test(
    'yanlış girişler ipucunun mantığını bozmaz (adaylar onlardan hesaplanmaz)',
    () {
      // Her boş hücreye yanlış rakam: ipucu yine çözümle tutarlı olmalı.
      final values = List.of(givens);
      for (final i in empties) {
        values[i] = solution[i] % 9 + 1;
      }
      for (final sel in [-1, empties[4], empties[20]]) {
        final h = hint(values, selected: sel);
        expect(h.digit, solution[h.cell]);
        expect(givens[h.cell], 0);
      }
    },
  );

  test('ipucu girdi listelerini değiştirmez', () {
    final values = List.of(givens)..[empties[2]] = solution[empties[2]] % 9 + 1;
    final before = List.of(values);
    hint(values, selected: empties[9]);
    hint(values);
    expect(values, before);
    expect(givens, puzzle.givens);
  });

  test('boş tahtadan çözüme kadar her ipucu doğru ve ilerleme sağlar', () {
    final values = List.of(givens);
    var steps = 0;
    while (values.contains(0)) {
      final h = hint(values);
      expect(values[h.cell], 0);
      expect(h.digit, solution[h.cell]);
      values[h.cell] = h.digit;
      expect(++steps, lessThanOrEqualTo(81));
    }
    expect(values, solution);
  });
}
