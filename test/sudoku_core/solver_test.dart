// Uygulamanın çözücüsünün testleri (lib/sudoku_core/board.dart → solve).
//
// solve(tablo) bir çözüm döndürür; çözüm yoksa null döndürür. Girdi
// tablosunu değiştirmez (kendi kopyası üzerinde çalışır).
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/sudoku_core/board.dart' as core;

import '../helpers/known_puzzles.dart';
import '../helpers/sudoku_checks.dart';

/// "Çözüm yok" ve boş tablo testlerinde izin verilen en uzun süre.
const solveTimeLimit = Duration(seconds: 1);

/// Çözücü donarsa test sonsuza kadar beklemesin.
const hangGuard = Timeout(Duration(seconds: 10));

/// Çözümün geçerli ve başlangıç ipuçlarıyla uyumlu olduğunu kontrol eder.
void expectGoodSolution(List<int> puzzle, List<int>? solution) {
  expect(solution, isNotNull, reason: 'çözüm bulunamadı');
  expect(solution!.length, 81);
  expect(solution.contains(0), isFalse, reason: 'tablo tamamen dolu olmalı');
  expect(isValidSolution(solution), isTrue, reason: formatGrid(solution));
  for (var i = 0; i < 81; i++) {
    if (puzzle[i] != 0) {
      expect(solution[i], puzzle[i], reason: '$i. hücredeki ipucu değişmiş');
    }
  }
}

void main() {
  test('bilinen bulmacalar gerçekten tek çözümlü ve çözümleri geçerli', () {
    // Test verisinin kendisini doğrular (bulmaca yanlış yazılmışsa burada yakalanır).
    for (final k in knownPuzzles) {
      final puzzle = parseGrid(k.puzzle);
      final solution = parseGrid(k.solution);
      expect(isValidPartial(puzzle), isTrue, reason: k.name);
      expect(countSolutions(puzzle), 1, reason: k.name);
      expect(isValidSolution(solution), isTrue, reason: k.name);
    }
  });

  for (final k in knownPuzzles) {
    test('çözücü bilinen çözümü birebir bulur: ${k.name}', () {
      final puzzle = parseGrid(k.puzzle);
      final result = core.solve(puzzle);
      expectGoodSolution(puzzle, result);
      expect(result, parseGrid(k.solution));
    });
  }

  test('zaten çözülmüş tablo aynen geri döner', () {
    final solved = parseGrid(knownPuzzles.first.solution);
    expect(core.solve(solved), solved);
  });

  test('boş tablo → geçerli bir çözüm, süre sınırı içinde', () {
    final empty = List.filled(81, 0);
    final watch = Stopwatch()..start();
    final result = core.solve(empty);
    watch.stop();
    expectGoodSolution(empty, result);
    expect(watch.elapsed, lessThan(solveTimeLimit));
  }, timeout: hangGuard);

  test('aynı satırda iki 5 → çözüm yok (null), çökmeden ve donmadan', () {
    final g = List.filled(81, 0)
      ..[0] = 5
      ..[4] = 5;
    final watch = Stopwatch()..start();
    expect(core.solve(g), isNull);
    expect(watch.elapsed, lessThan(solveTimeLimit));
  }, timeout: hangGuard);

  test('tekrarsız ama çözümsüz tablo → 1 saniye içinde çözüm yok (null)', () {
    // Son satırın ilk 8 hücresi 1..8, son sütunun en üstü 9, gerisi boş.
    // Sağ alt hücre (80): satırında 1..8, sütununda 9 var → hiçbir rakam girmez.
    final g = List.filled(81, 0);
    for (var c = 0; c < 8; c++) {
      g[72 + c] = c + 1;
    }
    g[8] = 9;
    expect(isValidPartial(g), isTrue, reason: 'tabloda tekrar olmamalı');
    expect(
      optionsFor(g, 80),
      isEmpty,
      reason: 'sağ alt hücreye rakam girmemeli',
    );

    final watch = Stopwatch()..start();
    expect(core.solve(g), isNull);
    expect(watch.elapsed, lessThan(solveTimeLimit));
  }, timeout: hangGuard);

  test('çözücü girdi tablosunu değiştirmez', () {
    for (final k in knownPuzzles) {
      final puzzle = parseGrid(k.puzzle);
      final before = List.of(puzzle);
      core.solve(puzzle);
      expect(puzzle, before, reason: k.name);
    }
  });

  test("uygulamanın countSolutions'ı da girdiyi değiştirmez ve yardımcıyla aynı sonucu verir", () {
    for (final k in knownPuzzles) {
      final puzzle = parseGrid(k.puzzle);
      final before = List.of(puzzle);
      expect(
        core.countSolutions(puzzle),
        countSolutions(puzzle),
        reason: k.name,
      );
      expect(puzzle, before, reason: k.name);
    }
    expect(core.countSolutions(List.filled(81, 0)), 2);
  });
}
