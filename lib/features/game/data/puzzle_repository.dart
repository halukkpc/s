import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/difficulty.dart';
import '../domain/puzzle.dart';

/// Bulmaca kaynağı. Üretici/sunucu hazır olduğunda yeni bir uygulamasıyla
/// [puzzleRepositoryProvider] değiştirilir; ekranlar bu arayüzü kullanır.
abstract interface class PuzzleRepository {
  Puzzle daily(DateTime date);
  Puzzle random(Difficulty difficulty);
}

final puzzleRepositoryProvider = Provider<PuzzleRepository>(
  (ref) => const SamplePuzzleRepository(),
);

/// Geçici kaynak: her istekte tasarımdaki örnek bulmacayı döndürür.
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
