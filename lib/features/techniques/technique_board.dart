import 'package:material_ui/material_ui.dart' hide Step;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/painters.dart';
import '../../sudoku_core/board.dart' show rowOf, colOf;
import '../../sudoku_core/logic/logic_solver.dart';

/// Ders ve öğretici tahtası. Adım [stage] ile aşama aşama işaretlenir:
///
/// 1. nereye bakılacağı: ilgili birimler açık renkle boyanır, dersin
///    rakamları dışındaki adaylar soluklaşır;
/// 2. desen: önemli hücreler boyanır ve daire içine alınır;
/// 3. sonuç: yerleşecek rakam yazılır, silinecek adaylar kırmızı ve üstü
///    çizili görünür.
///
/// [onTapCell] verilirse hücrelere dokunulabilir ("Sen bul" ve öğretici):
/// [marked] hücreler kırmızı halkayla, [selected] hücre koyu tonla görünür.
class TechniqueBoard extends StatelessWidget {
  const TechniqueBoard({
    super.key,
    required this.size,
    required this.grid,
    required this.step,
    required this.stage,
    required this.showCandidates,
    this.marked = const {},
    this.selected,
    this.notes = const {},
    this.onTapCell,
  });

  final double size;
  final Grid grid;
  final Step step;

  /// 0: işaret yok, 1: birimler, 2: desen, 3: sonuç.
  final int stage;
  final bool showCandidates;

  /// Oyuncunun işaretlediği hücreler.
  final Set<int> marked;

  /// Oyuncunun seçtiği hücre.
  final int? selected;

  /// Oyuncunun yazdığı notlar: hücre → rakam maskesi (bit 0 = 1).
  final Map<int, int> notes;

  final ValueChanged<int>? onTapCell;

  static const _border = 2.0;

  bool get _hiddenSingle =>
      step.technique == Technique.hiddenSingleBox ||
      step.technique == Technique.hiddenSingleLine;

  /// Daire içine alınacak hücre grupları (2. aşamadan itibaren).
  List<List<int>> get _ringGroups {
    if (stage < 2) return const [];
    if (step.isPlacement) {
      return [
        [step.cell!],
      ];
    }
    return ringGroups(step.cells);
  }

  @override
  Widget build(BuildContext context) {
    final cell = (size - _border * 2) / 9;
    final inHouse = <int>{
      if (stage >= 1)
        for (final h in step.houses) ...houses[h],
    };
    final pattern = <int>{
      if (stage >= 2) ...step.cells,
      if (stage >= 2 && step.isPlacement) step.cell!,
    };
    final eliminated = <int, Set<int>>{};
    if (stage >= 3) {
      for (final (i, d) in step.eliminations) {
        (eliminated[i] ??= {}).add(d);
      }
    }
    // "Tek yer"de rakamı birimin öbür boş hücrelerinden uzak tutan, aynı
    // rakamı taşıyan hücreler. Birimle ilgisi olmayanlar boyanmaz.
    final blockers = <int>{
      if (stage >= 2 && _hiddenSingle)
        for (final i in houses[step.houses.first])
          if (i != step.cell && grid.values[i] == 0)
            for (final p in peers[i])
              if (grid.values[p] == step.digit) p,
    };

    Color fill(int i) {
      if (selected == i) return AppColors.selected;
      if (marked.contains(i)) return AppColors.accentSoft;
      if (pattern.contains(i)) return AppColors.selected;
      if (blockers.contains(i)) return AppColors.sameDigit;
      if (inHouse.contains(i)) return AppColors.highlight;
      return AppColors.card;
    }

    final board = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.boardFrame, width: _border),
      ),
      child: CustomPaint(
        // Daireler çizgilerin de üstünde.
        foregroundPainter: _RingPainter(
          groups: _ringGroups,
          marked: marked.toList(),
          color: AppColors.navy,
          markColor: AppColors.accent,
          // Adaylar köşelerde durur; yuvarlak halka onları örtmesin.
          square: showCandidates,
        ),
        child: CustomPaint(
          foregroundPainter: GridLinesPainter(
            divisions: 9,
            thinColor: AppColors.gridLine,
            thickColor: AppColors.boardFrame,
            thinWidth: 0.8,
            thickWidth: 2,
          ),
          child: Column(
            children: [
              for (var r = 0; r < 9; r++)
                Row(
                  children: [
                    for (var c = 0; c < 9; c++)
                      _cell(r * 9 + c, cell, fill(r * 9 + c), eliminated),
                  ],
                ),
            ],
          ),
        ),
      ),
    );

    if (onTapCell != null) return board;
    return Semantics(
      image: true,
      label: 'Örnek tahta',
      excludeSemantics: true,
      child: board,
    );
  }

  Widget _cell(int i, double size, Color fill, Map<int, Set<int>> eliminated) {
    final value = grid.values[i];
    Widget? child;
    if (value != 0) {
      child = Text('$value', style: AppText.digit(size * 0.55));
    } else if (stage >= 3 && step.cell == i) {
      child = Text(
        '${step.digit}',
        style: AppText.digit(size * 0.55, color: AppColors.navy),
      );
    } else if (notes[i] case final mask? when mask != 0) {
      child = _candidates(i, size, const {}, mask: mask);
    } else if (showCandidates) {
      child = _candidates(i, size, eliminated[i] ?? const {});
    }
    final box = Container(
      width: size,
      height: size,
      color: fill,
      alignment: Alignment.center,
      child: child,
    );
    if (onTapCell == null) return box;
    final r = i ~/ 9 + 1, c = i % 9 + 1;
    return Semantics(
      button: true,
      selected: selected == i || marked.contains(i),
      label: '$r. satır, $c. sütun, ${value == 0 ? 'boş' : '$value'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTapCell!(i),
        child: box,
      ),
    );
  }

  Widget _candidates(int i, double size, Set<int> gone, {int? mask}) {
    final inPattern = stage >= 2 && step.cells.contains(i);
    final small = size / 3;
    return Padding(
      padding: EdgeInsets.all(size * 0.04),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var r = 0; r < 3; r++)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var c = 0; c < 3; c++)
                  SizedBox(
                    width: small * 0.92,
                    height: small * 0.92,
                    child: Center(
                      child: mask != null
                          ? _note(r * 3 + c + 1, mask, small)
                          : _candidate(
                              r * 3 + c + 1,
                              i,
                              small,
                              gone,
                              inPattern,
                            ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget? _note(int d, int mask, double small) {
    if (mask & (1 << (d - 1)) == 0) return null;
    return Text(
      '$d',
      style: AppText.digit(
        small * 0.78,
        weight: FontWeight.w600,
        color: AppColors.navy,
      ),
    );
  }

  Widget? _candidate(
    int d,
    int i,
    double small,
    Set<int> gone,
    bool inPattern,
  ) {
    if (!grid.has(i, d)) return null;
    final removed = gone.contains(d);
    final bit = 1 << (d - 1);
    final key = inPattern && step.digits & bit != 0;
    // Odak: 1. aşamadan sonra dersin rakamları dışındakiler soluklaşır
    // (silinecek olanlar 3. aşamada yeniden belirginleşir).
    final dim =
        stage >= 1 &&
        !removed &&
        step.digits != 0 &&
        step.digits & bit == 0 &&
        !step.eliminations.any((e) => e.$1 == i && e.$2 == d);
    final color = removed
        ? AppColors.accent
        : key
        ? AppColors.navy
        : dim
        ? AppColors.muted.withValues(alpha: 0.35)
        : AppColors.muted;
    return Text(
      '$d',
      style:
          AppText.digit(
            small * 0.78,
            weight: removed || key ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ).copyWith(
            decoration: removed ? TextDecoration.lineThrough : null,
            decorationColor: AppColors.accent,
            decorationThickness: 2,
          ),
    );
  }
}

/// Hücreleri daire içine alınacak gruplara ayırır: aynı satır ya da sütunda
/// yan yana duranlar tek bir uzun halkada, diğerleri ayrı ayrı.
List<List<int>> ringGroups(List<int> cells) {
  if (cells.length > 1) {
    final sorted = [...cells]..sort();
    final sameRow = sorted.every((i) => rowOf(i) == rowOf(sorted.first));
    final sameCol = sorted.every((i) => colOf(i) == colOf(sorted.first));
    final step = sameRow ? 1 : 9;
    var contiguous = sameRow || sameCol;
    for (var k = 1; contiguous && k < sorted.length; k++) {
      if (sorted[k] - sorted[k - 1] != step) contiguous = false;
    }
    if (contiguous) return [sorted];
  }
  return [
    for (final i in cells) [i],
  ];
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.groups,
    required this.marked,
    required this.color,
    required this.markColor,
    required this.square,
  });

  /// Köşeleri az yuvarlatılmış, hücre kenarına yakın halka (adaylı tahta).
  final bool square;

  final List<List<int>> groups;
  final List<int> marked;
  final Color color;
  final Color markColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 9;
    Rect rectOf(List<int> cells) {
      var rect = Rect.zero;
      for (final (k, i) in cells.indexed) {
        final r = Rect.fromLTWH((i % 9) * cell, (i ~/ 9) * cell, cell, cell);
        rect = k == 0 ? r : rect.expandToInclude(r);
      }
      return rect.deflate(cell * (square ? 0.035 : 0.07));
    }

    void ring(Rect rect, Color c, double width) {
      final radius = Radius.circular(
        square ? cell * 0.22 : rect.shortestSide / 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = c,
      );
    }

    for (final g in groups) {
      ring(rectOf(g), color, cell * (square ? 0.06 : 0.075));
    }
    for (final i in marked) {
      ring(rectOf([i]), markColor, cell * 0.06);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.color != color ||
      old.markColor != markColor ||
      old.square != square ||
      old.groups.toString() != groups.toString() ||
      old.marked.toString() != marked.toString();
}
