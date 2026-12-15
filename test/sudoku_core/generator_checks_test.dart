// Üretecin testleri (lib/sudoku_core/generate.dart → generate).
//
// generate(seviye, tohum) bir GeneratedPuzzle döndürür: givens (bulmaca),
// solution (tam çözüm), rating (teknik tabanlı zorluk). Aynı tohum (seed)
// her zaman aynı bulmacayı verir.
//
// Not: Bu uygulamada zorluk ipucu sayısına göre değil, çözmek için gereken en
// zor tekniğe göre belirlenir. Kodda ipucu sayısı yalnızca üç seviyede geçer:
// Çok kolay en az 45, Kolay en az 36 (çözümden ipucu geri eklenir) ve Kâbus
// için "24 veya daha az tercih edilir" (garanti değil, bkz. generate.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/sudoku_core/board.dart' as core;
import 'package:sudoku/sudoku_core/generate.dart';

import '../helpers/sudoku_checks.dart';

/// Her seviyeden bu kadar tohum denenir (Zor seviye yavaş olduğu için az).
const seedsPerLevel = 3;

/// Her bulmacada yapılan ortak kontroller. Hata mesajı tohumu ve tabloyu içerir.
void expectGoodPuzzle(GeneratedPuzzle p, String label) {
  final where = '$label\n${formatGrid(p.givens)}';
  // Bulmacada tekrar yok ve tek çözümü var.
  expect(isValidPartial(p.givens), isTrue, reason: where);
  expect(countSolutions(p.givens), 1, reason: where);
  // Üretecin verdiği çözüm geçerli ve ipuçlarıyla uyumlu.
  expect(isValidSolution(p.solution), isTrue, reason: where);
  for (var i = 0; i < 81; i++) {
    if (p.givens[i] != 0) expect(p.solution[i], p.givens[i], reason: where);
  }
  // Hem bağımsız yardımcı hem uygulamanın çözücüsü aynı çözümü bulmalı.
  expect(referenceSolve(p.givens), p.solution, reason: where);
  expect(core.solve(p.givens), p.solution, reason: where);
  // 16 ipuçlu tek çözümlü sudoku yoktur (McGuire ve ark., 2012).
  expect(p.clues, greaterThanOrEqualTo(17), reason: where);
}

void main() {
  for (final level in Level.values) {
    test(
      '${level.name}: bulmaca geçerli, tek çözümlü, çözümü doğru, en az 17 ipucu',
      () {
        for (var seed = 0; seed < seedsPerLevel; seed++) {
          expectGoodPuzzle(generate(level, seed), '${level.name}, tohum $seed');
        }
      },
    );
  }

  test('ipucu sayısı koddaki seviye kurallarına uyuyor', () {
    for (var seed = 0; seed < seedsPerLevel; seed++) {
      // Çok kolay ve Kolay: çözümden ipucu geri eklenerek bu sayıya çıkarılır.
      expect(generate(Level.veryEasy, seed).clues, greaterThanOrEqualTo(45));
      expect(generate(Level.easy, seed).clues, greaterThanOrEqualTo(36));
      // Kâbus: 24 veya daha az ipuçlu bulmaca tercih edilir.
      expect(
        generate(Level.nightmare, seed).clues,
        lessThanOrEqualTo(24),
        reason: 'tohum $seed',
      );
    }
  });

  test('aynı tohumla iki kez üretim → birebir aynı bulmaca (her seviye)', () {
    for (final level in Level.values) {
      final a = generate(level, 12345);
      final b = generate(level, 12345);
      expect(a.givens, b.givens, reason: level.name);
      expect(a.solution, b.solution, reason: level.name);
    }
  });

  test('farklı tohumlarla 100 üretim → hepsi birbirinden farklı', () {
    // Orta seviye: hızlı ve eleme gerektiren gerçek bulmacalar üretir.
    final seen = <String>{};
    for (var seed = 0; seed < 100; seed++) {
      final key = generate(Level.medium, seed).givens.join();
      expect(
        seen.add(key),
        isTrue,
        reason: 'tohum $seed daha önce üretilmiş bir bulmaca verdi',
      );
    }
  });
}
