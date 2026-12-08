import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/tr_date.dart';
import '../domain/difficulty.dart';
import '../domain/generator.dart';
import '../domain/puzzle.dart';

/// Bulmaca kaynağı; ekranlar bu arayüzü kullanır.
abstract interface class PuzzleRepository {
  Puzzle daily(DateTime date);
  Puzzle random(Difficulty difficulty);
}

final puzzleRepositoryProvider = Provider<PuzzleRepository>(
  (ref) => GeneratedPuzzleRepository(),
);

/// Cihazda üretilen bulmacalar. Günlük bulmaca tarihten türetilen tohumla
/// üretilir: aynı gün herkes için ve her açılışta aynı, günden güne farklı.
class GeneratedPuzzleRepository implements PuzzleRepository {
  GeneratedPuzzleRepository({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Ana ekran her karede sorduğu için günlükler bir kez üretilir.
  final _daily = <String, Puzzle>{};

  /// Hafta boyunca zorluk artar: pazartesi kolay, pazar uzman.
  static Difficulty dailyDifficulty(DateTime date) => switch (date.weekday) {
    DateTime.monday || DateTime.tuesday => Difficulty.easy,
    DateTime.wednesday || DateTime.thursday => Difficulty.medium,
    DateTime.friday || DateTime.saturday => Difficulty.hard,
    _ => Difficulty.expert,
  };

  @override
  Puzzle daily(DateTime date) {
    final key = TrDate.key(date);
    return _daily.putIfAbsent(
      key,
      () => generatePuzzle(
        id: 'daily-$key',
        seed: date.year * 10000 + date.month * 100 + date.day,
        difficulty: dailyDifficulty(date),
      ),
    );
  }

  @override
  Puzzle random(Difficulty difficulty) {
    final seed = _random.nextInt(1 << 31);
    return generatePuzzle(
      id: 'gen-${difficulty.name}-$seed',
      seed: seed,
      difficulty: difficulty,
    );
  }
}

/// Testler için sabit kaynak: her istekte aynı örnek bulmacayı döndürür.
class SamplePuzzleRepository implements PuzzleRepository {
  const SamplePuzzleRepository();

  static const _givens =
      '530070000'
      '600195000'
      '098000060'
      '800060003'
      '400803001'
      '700020006'
      '060000280'
      '000419005'
      '000080079';

  static const _solution =
      '534678912'
      '672195348'
      '198342567'
      '859761423'
      '426853791'
      '713924856'
      '961537284'
      '287419635'
      '345286179';

  @override
  Puzzle daily(DateTime date) => Puzzle.fromStrings(
    id: 'sample-daily',
    difficulty: Difficulty.medium,
    givens: _givens,
    solution: _solution,
  );

  @override
  Puzzle random(Difficulty difficulty) => Puzzle.fromStrings(
    id: 'sample-${difficulty.name}',
    difficulty: difficulty,
    givens: _givens,
    solution: _solution,
  );
}
