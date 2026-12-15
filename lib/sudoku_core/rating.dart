import 'logic/logic_solver.dart';

/// Bulmacanın teknik tabanlı zorluğu.
///
/// Seviye en zor adımla belirlenir (Sudoku Explainer mantığı); [score] tüm
/// adımların ağırlık toplamıdır (HoDoKu mantığı), aynı seviyedeki bulmacaları
/// sıralamak için.
class Rating {
  const Rating({
    required this.hardest,
    required this.score,
    required this.solved,
  });

  /// Kullanılan en zor teknik (çözüm takıldıysa o ana kadarki).
  final Technique? hardest;
  final int score;

  /// Teknik setimizle sonuna kadar çözülebildi mi?
  final bool solved;

  /// En zor tekniğin grubu (bkz. [Technique.tier]); teknik setimizle
  /// çözülemiyorsa [beyondTier].
  int get tier => solved ? (hardest?.tier ?? 0) : beyondTier;

  /// Setimizin ötesi: zincirler ya da tahmin gerekir.
  static const beyondTier = 4;

  @override
  String toString() => 'Rating(${hardest?.name}, $score, solved: $solved)';
}

Rating rate(List<int> givens) {
  final r = solveLogically(givens);
  Technique? hardest;
  var score = 0;
  for (final s in r.steps) {
    score += s.technique.weight;
    if (hardest == null || s.technique.index > hardest.index) {
      hardest = s.technique;
    }
  }
  return Rating(hardest: hardest, score: score, solved: r.solved);
}
