import 'board.dart';
import 'dig.dart';
import 'rating.dart';
import 'rng.dart';

/// Üretim seviyeleri; uygulamadaki `Difficulty` ile aynı sırada.
enum Level { veryEasy, easy, medium, hard, expert, nightmare }

class _Spec {
  const _Spec(
    this.tier,
    this.attempts, {
    this.singles = false,
    this.addBackTo,
    this.maxClues = 81,
  });

  /// İstenen teknik grubu (bkz. [Rating.tier]).
  final int tier;

  /// En fazla denenecek tahta. Süreye değil sayıya bağlı: aynı tohum her
  /// cihazda aynı bulmacayı verir.
  final int attempts;

  /// Simetrik silmeden sonra tek tek hücreler de silinsin mi?
  final bool singles;

  /// Kolay seviyelerde minimal bulmacaya çözümden geri eklenecek ipucu hedefi.
  final int? addBackTo;

  /// Bu sayıdan fazla ipuçlu adaylar ancak daha iyisi yoksa seçilir.
  final int maxClues;
}

// Ölçüm (1000 tohum, simetrik silme): %64 tekliler, %10 kesişim/çift,
// %0,5 üçlü/dörtlü/balık, %12 kanat/desen/UR, %13 setin ötesi. Zor seviye bu
// yüzden ortalama ~300 deneme ister (masaüstünde ~0,3 sn); depo bu yüzden
// bir sonrakini önceden üretir.
const _specs = {
  Level.veryEasy: _Spec(0, 20, addBackTo: 45),
  Level.easy: _Spec(0, 20, addBackTo: 36),
  Level.medium: _Spec(1, 80),
  Level.hard: _Spec(2, 1500),
  Level.expert: _Spec(3, 80, singles: true),
  Level.nightmare: _Spec(4, 80, singles: true, maxClues: 24),
};

class GeneratedPuzzle {
  const GeneratedPuzzle({
    required this.givens,
    required this.solution,
    required this.rating,
    required this.attempts,
  });

  final List<int> givens;
  final List<int> solution;
  final Rating rating;

  /// Kaç tahta denendi (ölçüm için).
  final int attempts;

  int get clues => givens.where((v) => v != 0).length;
}

/// [seed] aynı kaldıkça aynı bulmacayı üretir ("üret ve filtrele").
///
/// Rastgele dolu ızgara kurulur, simetrik silinir ve teknik tabanlı
/// derecelendirilir; istenen gruba uyan ilk bulmaca döner. Deneme sınırı
/// dolarsa en yakın aday döner (eşitlikte çözülebilir ve az ipuçlu olan).
GeneratedPuzzle generate(Level level, int seed) {
  final spec = _specs[level]!;
  final rng = Rng(seed);

  GeneratedPuzzle? best;
  var bestCost = 1 << 30;
  for (var attempt = 1; attempt <= spec.attempts; attempt++) {
    final solution = generateFullGrid(rng);
    var givens = digHoles(solution, rng, singles: spec.singles);
    // Hedefin bir üstüne kadar derecelendirmek yeter: isabetler aynı kalır,
    // yedek seçim için de "bir üst grup" ile "daha zor"u ayırmak yeterli.
    final rating = rate(givens, maxTier: spec.tier + 1);
    if (spec.addBackTo != null && rating.tier == spec.tier) {
      givens = addClues(givens, solution, rng, spec.addBackTo!);
    }
    final candidate = GeneratedPuzzle(
      givens: givens,
      solution: solution,
      rating: rating,
      attempts: attempt,
    );
    final tooMany = candidate.clues > spec.maxClues;
    if (rating.tier == spec.tier && !tooMany) return candidate;

    final cost =
        (rating.tier - spec.tier).abs() * 1000 +
        (rating.solved ? 0 : 500) +
        (tooMany ? 100 : 0) +
        candidate.clues;
    if (cost < bestCost) {
      bestCost = cost;
      best = candidate;
    }
  }
  return GeneratedPuzzle(
    givens: best!.givens,
    solution: best.solution,
    rating: best.rating,
    attempts: spec.attempts,
  );
}
