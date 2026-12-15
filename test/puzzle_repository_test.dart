import 'package:flutter_test/flutter_test.dart';

import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/domain/puzzle.dart';
import 'package:sudoku/sudoku_core/board.dart';

/// Verililer çözümle uyumlu ve bulmaca tek çözümlü mü?
void _expectValid(Puzzle p) {
  expect(solve(p.givens), p.solution);
  expect(countSolutions(p.givens), 1, reason: 'tek çözüm olmalı');
}

void main() {
  test(
    'günlük bulmaca: aynı gün aynı (isolate ile), farklı gün farklı',
    () async {
      final repo = GeneratedPuzzleRepository();
      final other = GeneratedPuzzleRepository.inline();
      final mon = await repo.daily(DateTime(2026, 12, 7));
      final tue = await repo.daily(DateTime(2026, 12, 8));

      expect((await other.daily(DateTime(2026, 12, 8))).givens, tue.givens);
      expect(tue.givens, isNot(mon.givens));
      expect(tue.id, 'daily-2026-12-08');
      expect(mon.difficulty, Difficulty.easy);
      _expectValid(mon);
      _expectValid(tue);
    },
  );

  test('aynı günün bulmacası bir kez üretilir', () {
    final repo = GeneratedPuzzleRepository.inline();
    final d = DateTime(2026, 12, 9);
    expect(identical(repo.daily(d), repo.daily(d)), isTrue);
  });

  test('günlük zorluk hafta boyunca artar', () {
    final repo = GeneratedPuzzleRepository.inline();
    Difficulty on(int day) => repo.dailyDifficulty(DateTime(2026, 12, day));
    expect(on(7), Difficulty.easy); // pazartesi
    expect(on(9), Difficulty.medium); // çarşamba
    expect(on(11), Difficulty.hard); // cuma
    expect(on(13), Difficulty.expert); // pazar
  });

  test('yeni oyunlar her seferinde farklı ve istenen zorlukta', () async {
    final repo = GeneratedPuzzleRepository();
    final a = await repo.random(Difficulty.hard);
    final b = await repo.random(Difficulty.hard); // önceden üretilmişti
    expect(a.givens, isNot(b.givens));
    expect(a.difficulty, Difficulty.hard);
    _expectValid(a);
    _expectValid(b);
  });

  test('üretim hatası önbellekte kalmaz', () async {
    var calls = 0;
    final repo = GeneratedPuzzleRepository(
      run: (level, seed) async {
        calls++;
        throw StateError('x');
      },
    );
    final d = DateTime(2026, 12, 10);
    await expectLater(repo.daily(d), throwsStateError);
    await expectLater(repo.daily(d), throwsStateError);
    expect(calls, 2);
  });
}
