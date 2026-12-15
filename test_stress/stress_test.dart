// Toplu (stres) test: çok sayıda bulmaca üretip her birini çözücü ve üreteç
// testlerindeki kontrollerin hepsinden geçirir, süreleri raporlar.
//
// Uzun sürdüğü için test/ dışında, ayrı klasörde: normal `flutter test`
// onu hiç çalıştırmaz (atlanan test de görünmez). Çalıştırmak için:
//   flutter test test_stress
@Tags(['stres'])
library;

// Bu dosya sonuçları ekrana yazdırır.
// ignore_for_file: avoid_print

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoku/sudoku_core/board.dart' as core;
import 'package:sudoku/sudoku_core/generate.dart';

import '../test/helpers/sudoku_checks.dart';

/// Kaç bulmaca üretilecek. Seviyeler sırayla döner (Çok kolay, Kolay, ...).
const puzzleCount = 1000;

/// Bir bulmacanın çözümü için izin verilen en uzun süre.
const solveLimit = Duration(milliseconds: 100);

/// Bir bulmacanın üretimi için izin verilen en uzun süre.
const generateLimit = Duration(seconds: 1);

/// Süre istatistiği: ortalama ve en kötü (en kötüsünün tohumu ile).
class _Timing {
  _Timing(this.name);

  final String name;
  var _total = Duration.zero;
  var _count = 0;
  var worst = Duration.zero;
  var worstLabel = '';

  void add(Duration d, String label) {
    _total += d;
    _count++;
    if (d > worst) {
      worst = d;
      worstLabel = label;
    }
  }

  @override
  String toString() {
    final avg = _count == 0 ? 0 : _total.inMicroseconds / _count / 1000;
    return '$name: ortalama ${avg.toStringAsFixed(1)} ms, '
        'en kötü ${worst.inMilliseconds} ms ($worstLabel)';
  }
}

void main() {
  test(
    '$puzzleCount bulmaca: hepsi geçerli, tek çözümlü, doğru çözülüyor ve süre sınırları içinde',
    () {
      final failures = <String>[];
      final generation = _Timing('Üretim');
      final solving = _Timing('Çözüm');
      // Seviye başına ayrı üretim istatistiği (Zor seviye belirgin şekilde yavaş).
      final perLevel = {for (final l in Level.values) l: _Timing(l.name)};

      void fail(String label, String problem, List<int> grid) {
        failures.add('$label: $problem\n${formatGrid(grid)}');
      }

      for (var seed = 0; seed < puzzleCount; seed++) {
        final level = Level.values[seed % Level.values.length];
        final label = 'tohum $seed, ${level.name}';

        // Üretim ve süresi.
        final genWatch = Stopwatch()..start();
        final p = generate(level, seed);
        genWatch.stop();
        generation.add(genWatch.elapsed, label);
        perLevel[level]!.add(genWatch.elapsed, label);
        if (genWatch.elapsed > generateLimit) {
          fail(
            label,
            'üretim ${genWatch.elapsedMilliseconds} ms sürdü',
            p.givens,
          );
        }

        // Üreteç kontrolleri.
        if (!isValidPartial(p.givens)) {
          fail(label, 'bulmacada tekrar var', p.givens);
        }
        final count = countSolutions(p.givens);
        if (count != 1) fail(label, 'çözüm sayısı $count (1 olmalı)', p.givens);
        if (p.clues < 17) {
          fail(label, 'ipucu sayısı ${p.clues} (< 17)', p.givens);
        }
        if (!isValidSolution(p.solution)) {
          fail(label, 'üretecin çözümü geçersiz', p.solution);
        }

        // Çözücü kontrolleri ve süresi.
        final before = List.of(p.givens);
        final solveWatch = Stopwatch()..start();
        final result = core.solve(p.givens);
        solveWatch.stop();
        solving.add(solveWatch.elapsed, label);
        if (solveWatch.elapsed > solveLimit) {
          fail(
            label,
            'çözüm ${solveWatch.elapsedMilliseconds} ms sürdü',
            p.givens,
          );
        }
        if (result == null) {
          fail(label, 'çözücü çözüm bulamadı', p.givens);
          continue;
        }
        if (!isValidSolution(result)) {
          fail(label, 'çözücünün çözümü geçersiz', result);
        }
        if (result.toString() != p.solution.toString()) {
          fail(label, 'çözücünün çözümü üretecinkinden farklı', result);
        }
        for (var i = 0; i < 81; i++) {
          if (p.givens[i] != 0 && result[i] != p.givens[i]) {
            fail(label, '$i. hücredeki ipucu çözümde değişmiş', result);
            break;
          }
        }
        if (p.givens.toString() != before.toString()) {
          fail(label, 'çözücü girdi tablosunu değiştirdi', p.givens);
        }
      }

      print('\n--- Stres testi: $puzzleCount bulmaca ---');
      print(generation);
      print(solving);
      for (final t in perLevel.values) {
        print('  $t');
      }
      print(
        'Sınırlar: üretim < ${generateLimit.inMilliseconds} ms, '
        'çözüm < ${solveLimit.inMilliseconds} ms',
      );
      print('Hatalı bulmaca: ${failures.length}');
      for (final f in failures.take(20)) {
        print('\n$f');
      }
      if (failures.length > 20) {
        print('\n... ve ${failures.length - 20} hata daha');
      }

      expect(
        failures,
        isEmpty,
        reason: '${failures.length} bulmacada sorun var',
      );
    },
    timeout: const Timeout(Duration(minutes: 20)),
  );
}
