import '../../../sudoku_core/board.dart' show digitsOf;
import '../../../sudoku_core/logic/logic_solver.dart';
import '../../../sudoku_core/logic/techniques.dart';

/// Açıklamalı ipucu: hangi hücreye hangi rakam ve neden.
class HintStep {
  const HintStep({
    required this.cell,
    required this.digit,
    required this.reason,
    this.technique,
    this.support,
  });

  final int cell;
  final int digit;
  final String reason;

  /// Hücreyi çözen teknik; yanlış giriş düzeltmesi ya da mantıkla
  /// açıklanamayan ipucunda null.
  final Technique? technique;

  /// Yerleştirmeden önce gereken son eleme tekniği (Pointing, çift…); yoksa
  /// null. İpucunun asıl öğrettiği teknik budur.
  final Technique? support;
}

/// Bir yerleştirmeye ulaşmak için en fazla bu kadar eleme adımı denenir.
const _maxEliminations = 150;

/// Sıradaki ipucunu bulur.
///
/// Yalnızca doğru yerleşmiş rakamlar hesaba katılır; adaylar oyuncunun
/// notlarından değil bunlardan hesaplanır, yanlış girişler ve notlar ipucunu
/// bozmasın. Seçili hücre çözülmemişse ona ipucu verilir, değilse mantıksal
/// çözücünün bulduğu ilk yerleştirme; gerekiyorsa önce yapılan elemeler
/// (Pointing, çiftler, X-Wing…) gerekçede anılır.
HintStep findHint({
  required List<int> values,
  required List<int> solution,
  required List<int> givens,
  required int selected,
}) {
  final board = [
    for (var i = 0; i < 81; i++) values[i] == solution[i] ? values[i] : 0,
  ];
  bool unsolved(int i) => values[i] != solution[i];

  if (selected >= 0 && givens[selected] == 0 && unsolved(selected)) {
    final d = solution[selected];
    if (values[selected] != 0) return _wrong(selected, values[selected], d);
    final reference = _reference(givens);
    final here = _logical(board, solution, selected, reference: reference);
    if (here != null) return here;
    // Mantıkla şu an çözülebilen bir hücre varsa sorun teknik değil sıradır.
    final later = _logical(board, solution, null, reference: reference) != null;
    return HintStep(
      cell: selected,
      digit: d,
      reason: later
          ? 'Bu hücre için önce başka hücreler çözülmeli; doğrusu $d.'
          : 'Bu hücre için ileri bir teknik gerekiyor; doğrusu $d.',
    );
  }

  // Yanlış girilmiş bir rakam varsa önce o düzeltilir.
  for (var i = 0; i < 81; i++) {
    if (values[i] != 0 && unsolved(i)) return _wrong(i, values[i], solution[i]);
  }

  final step =
      _logical(board, solution, null) ??
      _logical(board, solution, null, reference: _reference(givens));
  if (step != null) return step;
  final i = List.generate(81, (i) => i).firstWhere(unsolved);
  return _advanced(i, solution[i]);
}

HintStep _wrong(int cell, int value, int digit) => HintStep(
  cell: cell,
  digit: digit,
  reason: 'Buradaki $value yanlış; doğrusu $digit.',
);

HintStep _advanced(int cell, int digit) => HintStep(
  cell: cell,
  digit: digit,
  reason: 'Bu hücre için ileri bir teknik gerekiyor; doğrusu $digit.',
);

/// Tekliyle bir yerleştirme bulunana kadar eleme adımları uygulanır.
/// [target] verilirse yerleştirme o hücrede olmalıdır.
///
/// Desenler tahtanın doluluğuna bağlı olduğundan (ör. benzersiz dikdörtgenin
/// bir köşesi oyuncu tarafından doldurulunca desen kaybolur), oyuncunun
/// tahtası verililerden mantıkla çözülebilen bir bulmacada bile takılabilir.
/// O durumda [reference] (verililerden yapılan çözümün eleme adımları) yedek
/// olarak kullanılır; bunlar çözüm için her zaman doğrudur.
HintStep? _logical(
  List<int> board,
  List<int> solution,
  int? target, {
  List<Step> reference = const [],
}) {
  final g = Grid(board);
  final eliminations = <Step>[];
  var next = 0;
  for (var k = 0; k <= _maxEliminations; k++) {
    final single = target != null ? singleAt(g, target) : _firstSingle(g);
    if (single != null) {
      // Doğru tahtadan hesaplandığı için çözümle çelişmemeli; yine de emin ol.
      if (single.digit != solution[single.cell!]) return null;
      final needed = _prune(board, eliminations, single.cell!);
      final step = singleAt(_replay(board, needed), single.cell!)!;
      return HintStep(
        cell: step.cell!,
        digit: step.digit!,
        reason: _reason(step, needed),
        technique: step.technique,
        support: needed.isEmpty ? null : needed.last.technique,
      );
    }
    Step? elimination;
    for (final find in eliminationFinders) {
      elimination = find(g);
      if (elimination != null) break;
    }
    // Takıldıysa, verililerden yapılan çözümün elemeleri sırayla denenir.
    while (elimination == null && next < reference.length) {
      final r = reference[next++];
      if (r.eliminations.any((e) => g.has(e.$1, e.$2))) elimination = r;
    }
    if (elimination == null) return null;
    elimination.applyTo(g);
    eliminations.add(elimination);
  }
  return null;
}

/// Çözücü bulduğu ilk elemeyi uygular; bunların bir kısmı hücreyle ilgisiz
/// olabilir. Atıldığında hücre yine tekliyle çözülebilen elemeler atılır.
List<Step> _prune(List<int> board, List<Step> eliminations, int cell) {
  final kept = List.of(eliminations);
  for (var j = kept.length - 1; j >= 0; j--) {
    final without = [...kept.take(j), ...kept.skip(j + 1)];
    if (singleAt(_replay(board, without), cell) != null) kept.removeAt(j);
  }
  return kept;
}

/// Verililerden yapılan mantıksal çözümün eleme adımları.
List<Step> _reference(List<int> givens) => [
  for (final s in solveLogically(givens).steps)
    if (!s.isPlacement) s,
];

Grid _replay(List<int> board, List<Step> eliminations) {
  final g = Grid(board);
  for (final s in eliminations) {
    s.applyTo(g);
  }
  return g;
}

Step? _firstSingle(Grid g) {
  for (final find in singleFinders) {
    final step = find(g);
    if (step != null) return step;
  }
  return null;
}

// --- Gerekçe metinleri (ipucu paneli en fazla üç satır) ---

const _unitWords = ['satır', 'sütun', 'kutu'];

int _kind(int house) => house ~/ 9;
String _name(int house) => '${house % 9 + 1}. ${_unitWords[_kind(house)]}';
String _in(int house) => '${_name(house)}da';

String _digits(int mask) => digitsOf(mask).join('-');

String _reason(Step single, List<Step> eliminations) {
  final d = single.digit!;
  final h = single.houses.isEmpty ? null : single.houses.first;
  final placed = switch (single.technique) {
    Technique.fullHouse =>
      'Bu ${_unitWords[_kind(h!)]}da boş kalan tek hücre; eksik rakam $d.',
    Technique.hiddenSingleBox || Technique.hiddenSingleLine =>
      'Bu ${_unitWords[_kind(h!)]}da $d yalnızca buraya girebilir.',
    _ => 'Satırı, sütunu ve kutusu bu hücreye yalnızca $d bırakıyor.',
  };
  if (eliminations.isEmpty) return placed;
  final last = _elimination(eliminations.last);
  final prefix = eliminations.length == 1
      ? last
      : 'Önce ${eliminations.length} eleme; sonuncusu $last';
  return '$prefix. Böylece ${placed[0].toLowerCase()}${placed.substring(1)}';
}

String _elimination(Step s) {
  final t = s.technique;
  final label = t.label;
  return switch (t) {
    Technique.pointing =>
      '$label: ${_name(s.houses[0])}daki ${_digits(s.digits)} adayları ${_in(s.houses[1])}',
    Technique.claiming =>
      '$label: ${_name(s.houses[0])}daki ${_digits(s.digits)} adayları ${_in(s.houses[1])}',
    Technique.nakedPair ||
    Technique.nakedTriple ||
    Technique.nakedQuad ||
    Technique.hiddenPair ||
    Technique.hiddenTriple ||
    Technique.hiddenQuad => '$label ${_digits(s.digits)}, ${_in(s.houses[0])}',
    Technique.xWing || Technique.swordfish =>
      '$label: ${_digits(s.digits)} adayları '
          '${s.houses.map((h) => h % 9 + 1).join(', ')}. '
          '${_unitWords[_kind(s.houses[0])]}larda',
    Technique.uniqueRectangle =>
      '$label: ${_digits(s.digits)} ikilisi dört köşede tekrar edemez',
    Technique.skyscraper ||
    Technique.twoStringKite ||
    Technique.simpleColoring ||
    Technique.xyWing ||
    Technique.xyzWing ||
    Technique.xChain ||
    Technique.xyChain ||
    Technique.aic => '$label ile ${_digits(s.digits)} adayı elendi',
    _ => label,
  };
}
