import 'sudoku.dart';

/// Açıklamalı ipucu: hangi hücreye hangi rakam ve neden.
class HintStep {
  const HintStep({
    required this.cell,
    required this.digit,
    required this.reason,
  });

  final int cell;
  final int digit;
  final String reason;
}

const _unitNames = ['satırda', 'sütunda', 'kutuda'];

/// Sıradaki ipucunu bulur.
///
/// Yalnızca doğru yerleşmiş rakamlar hesaba katılır; yanlış girişler adayları
/// bozmasın. Seçili hücre çözülmemişse ona ipucu verilir, değilse tahtada
/// basit tekniklerle (tek aday, tek yer) çözülebilen ilk hücre aranır.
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
    if (values[selected] != 0) {
      return HintStep(
        cell: selected,
        digit: d,
        reason: 'Buradaki ${values[selected]} yanlış; doğrusu $d.',
      );
    }
    return _explain(board, selected, d) ??
        HintStep(
          cell: selected,
          digit: d,
          reason: 'Bu hücre için ileri bir teknik gerekiyor; doğrusu $d.',
        );
  }

  // Yanlış girilmiş bir rakam varsa önce o düzeltilir.
  for (var i = 0; i < 81; i++) {
    if (values[i] != 0 && unsolved(i)) {
      return HintStep(
        cell: i,
        digit: solution[i],
        reason: 'Buradaki ${values[i]} yanlış; doğrusu ${solution[i]}.',
      );
    }
  }

  // Önce tek yer (daha kolay görülür), sonra tek aday.
  for (final hidden in [true, false]) {
    for (var i = 0; i < 81; i++) {
      if (board[i] != 0) continue;
      final step = _explain(board, i, solution[i], hiddenOnly: hidden);
      if (step != null) return step;
    }
  }

  final i = List.generate(81, (i) => i).firstWhere(unsolved);
  return HintStep(
    cell: i,
    digit: solution[i],
    reason: 'Bu hücre için ileri bir teknik gerekiyor; doğrusu ${solution[i]}.',
  );
}

/// [cell]'e [digit] neden gelir? Tek yer ya da tek aday ise açıklar.
HintStep? _explain(List<int> board, int cell, int digit, {bool? hiddenOnly}) {
  if (hiddenOnly != false) {
    final units = unitsOf(cell);
    for (var u = 0; u < 3; u++) {
      final spots = [
        for (final j in units[u])
          if (board[j] == 0 && _candidates(board, j).contains(digit)) j,
      ];
      if (spots.length == 1) {
        return HintStep(
          cell: cell,
          digit: digit,
          reason: 'Bu ${_unitNames[u]} $digit yalnızca buraya girebilir.',
        );
      }
    }
    if (hiddenOnly == true) return null;
  }
  final candidates = _candidates(board, cell);
  if (candidates.length == 1 && candidates.first == digit) {
    return HintStep(
      cell: cell,
      digit: digit,
      reason: 'Satırı, sütunu ve kutusu bu hücreye yalnızca $digit bırakıyor.',
    );
  }
  return null;
}

List<int> _candidates(List<int> board, int i) {
  var used = 0;
  for (final j in Sudoku.peers[i]) {
    used |= 1 << board[j];
  }
  return [
    for (var d = 1; d <= 9; d++)
      if (used & (1 << d) == 0) d,
  ];
}
