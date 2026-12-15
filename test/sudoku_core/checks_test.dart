// Test yardımcılarının kendi testleri: "hakem" doğru çalışmıyorsa diğer
// testlerin sonucuna güvenilemez.
import 'package:flutter_test/flutter_test.dart';

import '../helpers/known_puzzles.dart';
import '../helpers/sudoku_checks.dart';

/// Geçerli, dolu bir tablo (Wikipedia örneğinin çözümü).
final _solved = parseGrid(knownPuzzles.first.solution);

void main() {
  group('isValidSolution', () {
    test('geçerli dolu tablo → true', () {
      expect(isValidSolution(_solved), isTrue);
    });

    test('aynı tabloda iki hücre yer değiştirince → false', () {
      // İlk satırın ilk iki hücresi (5 ve 3) yer değiştiriyor: satır hâlâ
      // 1–9 içerir ama sütunlarda tekrar oluşur.
      final swapped = List.of(_solved);
      final t = swapped[0];
      swapped[0] = swapped[1];
      swapped[1] = t;
      expect(isValidSolution(swapped), isFalse);
    });

    test(
      'kaydırılmış satırlar: satır ve sütunlar geçerli, kutular değil → false',
      () {
        // 123456789, 234567891, 345678912, ...: her satır bir öncekinin bir
        // adım sola kaydırılmışı.
        final shifted = [
          for (var r = 0; r < 9; r++)
            for (var c = 0; c < 9; c++) (r + c) % 9 + 1,
        ];
        // Önce gerçekten satır ve sütunların geçerli olduğundan emin ol...
        for (var i = 0; i < 9; i++) {
          expect(rowValues(shifted, i).toSet().length, 9);
          expect(colValues(shifted, i).toSet().length, 9);
        }
        // ...ama ilk kutuda tekrar var (1,2,3 / 2,3,4 / 3,4,5).
        expect(boxValues(shifted, 0).toSet().length, lessThan(9));
        expect(isValidSolution(shifted), isFalse);
      },
    );

    test('boş hücresi olan tablo → false', () {
      final withHole = List.of(_solved)..[40] = 0;
      expect(isValidSolution(withHole), isFalse);
    });
  });

  group('isValidPartial', () {
    test('boş tablo ve tekrarsız bulmaca → true', () {
      expect(isValidPartial(List.filled(81, 0)), isTrue);
      expect(isValidPartial(parseGrid(knownPuzzles.first.puzzle)), isTrue);
    });

    test('aynı satırda iki 5 → false', () {
      final g = List.filled(81, 0)
        ..[0] = 5
        ..[8] = 5;
      expect(isValidPartial(g), isFalse);
    });

    test('aynı kutuda iki 7 (farklı satır ve sütun) → false', () {
      final g = List.filled(81, 0)
        ..[0] = 7
        ..[10] = 7; // 2. satır 2. sütun, aynı kutu
      expect(isValidPartial(g), isFalse);
    });
  });

  group('countSolutions (yardımcı)', () {
    test('dolu geçerli tablo → 1', () {
      expect(countSolutions(_solved), 1);
    });

    test('boş tablo → 2 (limitte durur)', () {
      expect(countSolutions(List.filled(81, 0)), 2);
    });

    test('çözümü tek olduğu bilinen bulmaca → 1', () {
      expect(countSolutions(parseGrid(knownPuzzles.first.puzzle)), 1);
    });

    test('aynı satırda iki aynı rakam olan tablo → 0', () {
      final g = parseGrid(knownPuzzles.first.puzzle)
        ..[2] = 5; // satırda zaten 5 var
      expect(countSolutions(g), 0);
    });

    test('verilen tabloyu değiştirmez', () {
      final g = parseGrid(knownPuzzles.first.puzzle);
      final copy = List.of(g);
      countSolutions(g);
      expect(g, copy);
    });
  });
}
