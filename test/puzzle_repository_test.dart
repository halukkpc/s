// Bu dosya dağılımı ekrana yazdırır.
// ignore_for_file: avoid_print
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:sudoku/core/utils/tr_date.dart';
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
      expect(mon.difficulty, repo.dailyDifficulty(DateTime(2026, 12, 7)));
      _expectValid(mon);
      _expectValid(tue);
    },
  );

  test('aynı günün bulmacası bir kez üretilir', () {
    final repo = GeneratedPuzzleRepository.inline();
    final d = DateTime(2026, 12, 9);
    expect(identical(repo.daily(d), repo.daily(d)), isTrue);
  });

  test('günlük zorluk tarihe bağlı: aynı gün hep aynı zorluk', () {
    final a = GeneratedPuzzleRepository.inline();
    final b = GeneratedPuzzleRepository.inline();
    for (var k = 0; k < 800; k++) {
      final d = DateTime(2026, 1, 1 + k);
      final x = a.dailyDifficulty(d);
      expect(b.dailyDifficulty(d), x, reason: TrDate.key(d));
      expect(GeneratedPuzzleRepository.dailyDifficulties, contains(x));
    }
  });

  for (final year in [2026, 2027, 2028]) {
    test(
      '$year sonunda zorluklar dengeli (en fazla 1 gün fark), sıra rastgele',
      () {
        final repo = GeneratedPuzzleRepository.inline();
        final counts = <Difficulty, int>{};
        final weekdays = <int, Set<Difficulty>>{};
        var changes = 0;
        Difficulty? previous;
        final days = DateTime(year + 1).difference(DateTime(year)).inDays;
        for (var k = 0; k < days; k++) {
          final d = DateTime(year, 1, 1 + k);
          final x = repo.dailyDifficulty(d);
          counts[x] = (counts[x] ?? 0) + 1;
          (weekdays[d.weekday] ??= {}).add(x);
          if (previous != null && x != previous) changes++;
          previous = x;
        }
        print('$year ($days gün): $counts, ardışık değişim: $changes');

        // Denge: dört zorluğun her biri 91 ya da 92 gün.
        final values = counts.values.toList();
        expect(
          counts.length,
          GeneratedPuzzleRepository.dailyDifficulties.length,
        );
        expect(values.reduce((a, b) => a + b), days);
        expect(
          values.reduce(max) - values.reduce(min),
          lessThanOrEqualTo(1),
          reason: '$counts',
        );
        // Rastgelelik: haftanın günüyle bağ yok, ardışık günler çoğunlukla farklı.
        for (final set in weekdays.values) {
          expect(
            set.length,
            GeneratedPuzzleRepository.dailyDifficulties.length,
          );
        }
        expect(changes, greaterThan(days * 0.6));
      },
    );
  }

  test('yılın ortasında da dağılım dengeye yakın', () {
    final repo = GeneratedPuzzleRepository.inline();
    final counts = <Difficulty, int>{};
    for (var k = 0; k < 181; k++) {
      final x = repo.dailyDifficulty(DateTime(2027, 1, 1 + k));
      counts[x] = (counts[x] ?? 0) + 1;
    }
    // 181 günde her zorluk ~45 gün; karıştırmadan dolayı biraz sapabilir.
    for (final c in counts.values) {
      expect(c, inInclusiveRange(30, 60), reason: '$counts');
    }
  });

  test('yıllar birbirinin kopyası değil', () {
    final repo = GeneratedPuzzleRepository.inline();
    List<Difficulty> year(int y) => [
      for (var k = 0; k < 365; k++) repo.dailyDifficulty(DateTime(y, 1, 1 + k)),
    ];
    expect(year(2027), isNot(year(2026)));
  });

  test('günlük bulmaca günün zorluğunda üretilir', () async {
    final repo = GeneratedPuzzleRepository.inline();
    for (var day = 1; day <= 6; day++) {
      final d = DateTime(2027, 3, day);
      final p = await repo.daily(d);
      expect(p.difficulty, repo.dailyDifficulty(d));
    }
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
