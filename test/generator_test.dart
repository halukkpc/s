import 'package:flutter_test/flutter_test.dart';

import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/domain/generator.dart';
import 'package:sudoku/features/game/domain/puzzle.dart';

/// Çözüm geçerli bir Sudoku mu, verililer çözümle uyumlu mu?
void _expectValid(Puzzle p) {
  for (var k = 0; k < 9; k++) {
    final row = {for (var c = 0; c < 9; c++) p.solution[k * 9 + c]};
    final col = {for (var r = 0; r < 9; r++) p.solution[r * 9 + k]};
    final box = {
      for (var i = 0; i < 9; i++)
        p.solution[((k ~/ 3) * 3 + i ~/ 3) * 9 + (k % 3) * 3 + i % 3],
    };
    for (final unit in [row, col, box]) {
      expect(unit, {1, 2, 3, 4, 5, 6, 7, 8, 9});
    }
  }
  for (var i = 0; i < 81; i++) {
    if (p.givens[i] != 0) expect(p.givens[i], p.solution[i]);
  }
  expect(countSolutions(p.givens), 1, reason: 'tek çözüm olmalı');
}

int _clues(Puzzle p) => p.givens.where((v) => v != 0).length;

void main() {
  test('her zorlukta geçerli, tek çözümlü ve zorlaştıkça daha az ipucu', () {
    var previous = 82;
    for (final d in Difficulty.values) {
      final p = generatePuzzle(id: 't', seed: 42, difficulty: d);
      _expectValid(p);
      final clues = _clues(p);
      expect(clues, lessThanOrEqualTo(previous), reason: d.name);
      previous = clues;
    }
  });

  test('günlük bulmaca: aynı gün aynı, farklı gün farklı', () {
    final repo = GeneratedPuzzleRepository();
    final other = GeneratedPuzzleRepository();
    final mon = repo.daily(DateTime(2026, 12, 7));
    final tue = repo.daily(DateTime(2026, 12, 8));

    expect(other.daily(DateTime(2026, 12, 8)).givens, tue.givens);
    expect(tue.givens, isNot(mon.givens));
    expect(tue.id, 'daily-2026-12-08');
    _expectValid(mon);
    _expectValid(tue);
  });

  test('günlük zorluk hafta boyunca artar', () {
    Difficulty on(int day) =>
        GeneratedPuzzleRepository.dailyDifficulty(DateTime(2026, 12, day));
    expect(on(7), Difficulty.easy); // pazartesi
    expect(on(9), Difficulty.medium); // çarşamba
    expect(on(11), Difficulty.hard); // cuma
    expect(on(13), Difficulty.expert); // pazar
  });

  test('yeni oyunlar her seferinde farklı', () {
    final repo = GeneratedPuzzleRepository();
    final a = repo.random(Difficulty.hard);
    final b = repo.random(Difficulty.hard);
    expect(a.givens, isNot(b.givens));
    expect(a.difficulty, Difficulty.hard);
  });

  test('en zor seviye de hızlı üretilir', () {
    final watch = Stopwatch()..start();
    for (var seed = 0; seed < 10; seed++) {
      generatePuzzle(id: 't', seed: seed, difficulty: Difficulty.nightmare);
    }
    // Ortalama 100 ms'nin altında (test makinesinde çok daha hızlı).
    expect(watch.elapsedMilliseconds, lessThan(1000));
  });
}
