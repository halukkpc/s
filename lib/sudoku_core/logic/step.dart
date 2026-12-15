import 'grid.dart';

/// İnsan çözme teknikleri, çözücünün deneme sırasıyla.
///
/// [tier] seviye grubudur: 0 tekliler, 1 kesişimler ve çiftler, 2 üçlü/dörtlüler
/// ve balıklar, 3 kanatlar, tek rakamlı desenler ve benzersiz dikdörtgen,
/// 4 zincirler.
/// [se] Sudoku Explainer puanı (SE'de karşılığı olmayanlar yaklaşık),
/// [weight] toplam puana katkıdır (HoDoKu mantığı; başlangıç değerleri).
enum Technique {
  fullHouse('Son boş hücre', 1.0, 4, 0),
  hiddenSingleBox('Tek yer (kutu)', 1.2, 14, 0),
  hiddenSingleLine('Tek yer (satır/sütun)', 1.5, 14, 0),
  nakedSingle('Tek aday', 2.3, 4, 0),
  pointing('Pointing', 2.6, 50, 1),
  claiming('Claiming', 2.8, 50, 1),
  nakedPair('Açık çift', 3.0, 60, 1),
  hiddenPair('Gizli çift', 3.4, 70, 1),
  nakedTriple('Açık üçlü', 3.6, 80, 2),
  hiddenTriple('Gizli üçlü', 4.0, 100, 2),
  xWing('X-Wing', 3.2, 140, 2),
  swordfish('Swordfish', 3.8, 150, 2),
  nakedQuad('Açık dörtlü', 5.0, 120, 2),
  hiddenQuad('Gizli dörtlü', 5.4, 150, 2),
  skyscraper('Skyscraper', 4.0, 130, 3),
  twoStringKite('2-String Kite', 4.1, 150, 3),
  xyWing('XY-Wing', 4.2, 160, 3),
  xyzWing('XYZ-Wing', 4.4, 180, 3),
  uniqueRectangle('Benzersiz dikdörtgen', 4.5, 100, 3),
  simpleColoring('Basit boyama', 4.5, 150, 3),
  xChain('X-Chain', 6.6, 260, 4),
  xyChain('XY-Chain', 6.6, 260, 4),
  aic('Zincir (AIC)', 7.0, 280, 4);

  const Technique(this.label, this.se, this.weight, this.tier);

  final String label;
  final double se;
  final int weight;
  final int tier;

  bool get isSingle => tier == 0;
}

/// Mantıksal çözücünün bir adımı: ya bir yerleştirme ya da aday elemeleri.
class Step {
  const Step.place(
    this.technique, {
    required int this.cell,
    required int this.digit,
    this.houses = const [],
  }) : eliminations = const [],
       digits = 0,
       cells = const [];

  const Step.eliminate(
    this.technique, {
    required this.eliminations,
    required this.digits,
    required this.cells,
    required this.houses,
  }) : cell = null,
       digit = null;

  final Technique technique;

  /// Yerleştirme adımında hücre ve rakam.
  final int? cell;
  final int? digit;

  /// Eleme adımında silinen (hücre, rakam) çiftleri.
  final List<(int, int)> eliminations;

  /// Desende yer alan rakamlar (maske) ve hücreler.
  final int digits;
  final List<int> cells;

  /// İlgili birimler (bkz. [houses] listesi): tek yerde birimin kendisi,
  /// Pointing'de [kutu, çizgi], balıklarda taban çizgileri.
  final List<int> houses;

  bool get isPlacement => cell != null;

  void applyTo(Grid g) {
    if (cell != null) {
      g.place(cell!, digit!);
    } else {
      for (final (i, d) in eliminations) {
        g.eliminate(i, d);
      }
    }
  }

  @override
  String toString() => isPlacement
      ? '${technique.name}: r${cell! ~/ 9 + 1}c${cell! % 9 + 1}=$digit'
      : '${technique.name}: -${[for (final (i, d) in eliminations) 'r${i ~/ 9 + 1}c${i % 9 + 1}#$d'].join(' ')}';
}
