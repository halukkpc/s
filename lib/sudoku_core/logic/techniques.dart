import '../board.dart';
import 'grid.dart';
import 'step.dart';

typedef Finder = Step? Function(Grid g);

/// Teknik bulucular, kolaydan zora ([Technique] sırasıyla).
final List<Finder> finders = [
  _fullHouse,
  (g) => _hiddenSingle(g, Technique.hiddenSingleBox, 18, 27),
  (g) => _hiddenSingle(g, Technique.hiddenSingleLine, 0, 18),
  _nakedSingle,
  _pointing,
  _claiming,
  (g) => _nakedSubset(g, 2, Technique.nakedPair),
  (g) => _hiddenSubset(g, 2, Technique.hiddenPair),
  (g) => _nakedSubset(g, 3, Technique.nakedTriple),
  (g) => _hiddenSubset(g, 3, Technique.hiddenTriple),
  (g) => _fish(g, 2, Technique.xWing),
  (g) => _fish(g, 3, Technique.swordfish),
];

/// Yalnızca yerleştirme yapan teknikler (tekliler) ve eleme yapanlar.
final List<Finder> singleFinders = finders.sublist(0, 4);
final List<Finder> eliminationFinders = finders.sublist(4);

/// [cell] şu anki adaylarla bir tekli teknikle çözülebiliyorsa o adım.
Step? singleAt(Grid g, int cell) {
  if (g.values[cell] != 0) return null;
  final hs = housesOf(cell);
  for (final h in hs) {
    if (houses[h].where((i) => g.values[i] == 0).length == 1 &&
        popCount(g.cand[cell]) == 1) {
      return Step.place(
        Technique.fullHouse,
        cell: cell,
        digit: lowestBit(g.cand[cell]) + 1,
        houses: [h],
      );
    }
  }
  // Önce kutu, sonra satır/sütun (deneme sırasıyla aynı).
  for (final h in [hs[2], hs[0], hs[1]]) {
    for (final d in digitsOf(g.cand[cell])) {
      if (houses[h].where((i) => g.has(i, d)).length == 1) {
        return Step.place(
          h >= 18 ? Technique.hiddenSingleBox : Technique.hiddenSingleLine,
          cell: cell,
          digit: d,
          houses: [h],
        );
      }
    }
  }
  if (popCount(g.cand[cell]) == 1) {
    return Step.place(
      Technique.nakedSingle,
      cell: cell,
      digit: lowestBit(g.cand[cell]) + 1,
      houses: hs,
    );
  }
  return null;
}

Step? _fullHouse(Grid g) {
  for (var h = 0; h < 27; h++) {
    var empty = -1, count = 0;
    for (final i in houses[h]) {
      if (g.values[i] == 0) {
        empty = i;
        count++;
      }
    }
    if (count == 1 && popCount(g.cand[empty]) == 1) {
      return Step.place(
        Technique.fullHouse,
        cell: empty,
        digit: lowestBit(g.cand[empty]) + 1,
        houses: [h],
      );
    }
  }
  return null;
}

Step? _hiddenSingle(Grid g, Technique t, int from, int to) {
  for (var h = from; h < to; h++) {
    for (var d = 1; d <= 9; d++) {
      var spot = -1, count = 0;
      for (final i in houses[h]) {
        if (g.has(i, d)) {
          spot = i;
          if (++count > 1) break;
        }
      }
      if (count == 1) {
        return Step.place(t, cell: spot, digit: d, houses: [h]);
      }
    }
  }
  return null;
}

Step? _nakedSingle(Grid g) {
  for (var i = 0; i < 81; i++) {
    if (g.values[i] == 0 && popCount(g.cand[i]) == 1) {
      return Step.place(
        Technique.nakedSingle,
        cell: i,
        digit: lowestBit(g.cand[i]) + 1,
        houses: housesOf(i),
      );
    }
  }
  return null;
}

/// Kutudaki d adayları tek bir satır/sütundaysa, o çizginin kutu dışındaki
/// d'leri silinir.
Step? _pointing(Grid g) {
  for (var b = 18; b < 27; b++) {
    for (var d = 1; d <= 9; d++) {
      final cells = [
        for (final i in houses[b])
          if (g.has(i, d)) i,
      ];
      if (cells.length < 2) continue;
      for (final line in [rowOf(cells.first), 9 + colOf(cells.first)]) {
        if (!cells.every((i) => houses[line].contains(i))) continue;
        final elims = [
          for (final i in houses[line])
            if (!houses[b].contains(i) && g.has(i, d)) (i, d),
        ];
        if (elims.isNotEmpty) {
          return Step.eliminate(
            Technique.pointing,
            eliminations: elims,
            digits: 1 << (d - 1),
            cells: cells,
            houses: [b, line],
          );
        }
      }
    }
  }
  return null;
}

/// Satır/sütundaki d adayları tek bir kutudaysa, kutunun çizgi dışındaki
/// d'leri silinir.
Step? _claiming(Grid g) {
  for (var line = 0; line < 18; line++) {
    for (var d = 1; d <= 9; d++) {
      final cells = [
        for (final i in houses[line])
          if (g.has(i, d)) i,
      ];
      if (cells.length < 2) continue;
      final b = 18 + boxOf(cells.first);
      if (!cells.every((i) => 18 + boxOf(i) == b)) continue;
      final elims = [
        for (final i in houses[b])
          if (!houses[line].contains(i) && g.has(i, d)) (i, d),
      ];
      if (elims.isNotEmpty) {
        return Step.eliminate(
          Technique.claiming,
          eliminations: elims,
          digits: 1 << (d - 1),
          cells: cells,
          houses: [line, b],
        );
      }
    }
  }
  return null;
}

/// Bir birimde n hücrenin adayları toplam n rakamsa, bu rakamlar birimin
/// diğer hücrelerinden silinir.
Step? _nakedSubset(Grid g, int n, Technique t) {
  for (var h = 0; h < 27; h++) {
    final pool = [
      for (final i in houses[h])
        if (g.values[i] == 0 && popCount(g.cand[i]) <= n) i,
    ];
    for (final combo in combinations(pool.length, n)) {
      final cells = [for (final k in combo) pool[k]];
      var mask = 0;
      for (final i in cells) {
        mask |= g.cand[i];
      }
      if (popCount(mask) != n) continue;
      final elims = <(int, int)>[
        for (final i in houses[h])
          if (g.values[i] == 0 && !cells.contains(i))
            for (final d in digitsOf(g.cand[i] & mask)) (i, d),
      ];
      if (elims.isNotEmpty) {
        return Step.eliminate(
          t,
          eliminations: elims,
          digits: mask,
          cells: cells,
          houses: [h],
        );
      }
    }
  }
  return null;
}

/// Bir birimde n rakam yalnızca aynı n hücrede aday ise, bu hücrelerdeki
/// diğer adaylar silinir.
Step? _hiddenSubset(Grid g, int n, Technique t) {
  for (var h = 0; h < 27; h++) {
    final cellsOfHouse = houses[h];
    // Rakam başına birim içi konum maskesi (bit k = birimin k. hücresi).
    final digits = <int>[];
    final positions = <int>[];
    for (var d = 1; d <= 9; d++) {
      var pos = 0;
      for (var k = 0; k < 9; k++) {
        if (g.has(cellsOfHouse[k], d)) pos |= 1 << k;
      }
      final c = popCount(pos);
      if (c >= 2 && c <= n) {
        digits.add(d);
        positions.add(pos);
      }
    }
    for (final combo in combinations(digits.length, n)) {
      var pos = 0, mask = 0;
      for (final k in combo) {
        pos |= positions[k];
        mask |= 1 << (digits[k] - 1);
      }
      if (popCount(pos) != n) continue;
      final cells = [
        for (var k = 0; k < 9; k++)
          if (pos & (1 << k) != 0) cellsOfHouse[k],
      ];
      final elims = <(int, int)>[
        for (final i in cells)
          for (final d in digitsOf(g.cand[i] & ~mask)) (i, d),
      ];
      if (elims.isNotEmpty) {
        return Step.eliminate(
          t,
          eliminations: elims,
          digits: mask,
          cells: cells,
          houses: [h],
        );
      }
    }
  }
  return null;
}

/// X-Wing (n=2), Swordfish (n=3): d rakamı n taban çizgisinde yalnızca aynı
/// n kesen çizgide aday ise, kesen çizgilerin diğer hücrelerindeki d'ler
/// silinir.
Step? _fish(Grid g, int n, Technique t) {
  for (var d = 1; d <= 9; d++) {
    for (final rowsBase in [true, false]) {
      int cellAt(int base, int cover) =>
          rowsBase ? base * 9 + cover : cover * 9 + base;
      final lines = <int>[];
      final positions = <int>[];
      for (var base = 0; base < 9; base++) {
        var pos = 0;
        for (var cover = 0; cover < 9; cover++) {
          if (g.has(cellAt(base, cover), d)) pos |= 1 << cover;
        }
        final c = popCount(pos);
        if (c >= 2 && c <= n) {
          lines.add(base);
          positions.add(pos);
        }
      }
      for (final combo in combinations(lines.length, n)) {
        var pos = 0;
        for (final k in combo) {
          pos |= positions[k];
        }
        if (popCount(pos) != n) continue;
        final bases = [for (final k in combo) lines[k]];
        final elims = <(int, int)>[
          for (var cover = 0; cover < 9; cover++)
            if (pos & (1 << cover) != 0)
              for (var base = 0; base < 9; base++)
                if (!bases.contains(base) && g.has(cellAt(base, cover), d))
                  (cellAt(base, cover), d),
        ];
        if (elims.isNotEmpty) {
          return Step.eliminate(
            t,
            eliminations: elims,
            digits: 1 << (d - 1),
            cells: [
              for (final base in bases)
                for (var cover = 0; cover < 9; cover++)
                  if (g.has(cellAt(base, cover), d)) cellAt(base, cover),
            ],
            houses: [for (final b in bases) rowsBase ? b : 9 + b],
          );
        }
      }
    }
  }
  return null;
}

/// 0..[length]-1 arasından [n] elemanlı tüm kombinasyonlar (artan sırada).
Iterable<List<int>> combinations(int length, int n) sync* {
  if (n > length) return;
  final idx = List<int>.generate(n, (i) => i);
  while (true) {
    yield List.of(idx);
    var k = n - 1;
    while (k >= 0 && idx[k] == length - n + k) {
      k--;
    }
    if (k < 0) return;
    idx[k]++;
    for (var j = k + 1; j < n; j++) {
      idx[j] = idx[j - 1] + 1;
    }
  }
}
