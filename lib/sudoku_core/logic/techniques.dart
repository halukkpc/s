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
  (g) => _nakedSubset(g, 4, Technique.nakedQuad),
  (g) => _hiddenSubset(g, 4, Technique.hiddenQuad),
  (g) => _turbotFish(g, Technique.skyscraper),
  (g) => _turbotFish(g, Technique.twoStringKite),
  _xyWing,
  _xyzWing,
  _uniqueRectangle,
  _simpleColoring,
  _chain,
];

/// [finders] ile aynı sırada her bulucunun teknik grubu (bkz. [Technique.tier]).
const List<int> finderTiers = [
  0, 0, 0, 0, // tekliler
  1, 1, 1, 1, // kesişimler, çiftler
  2, 2, 2, 2, 2, 2, // üçlüler, balıklar, dörtlüler
  3, 3, 3, 3, 3, 3, // tek rakamlı desenler, kanatlar, UR, boyama
  4, // zincirler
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
  final cand = g.cand;
  for (var h = from; h < to; h++) {
    // Birimde bir kez ve birden çok kez görülen adaylar; tek yeri olan en
    // küçük rakam seçilir (rakam rakam taramakla aynı sonuç, daha hızlı).
    final cells = houses[h];
    var once = 0, twice = 0;
    for (var k = 0; k < 9; k++) {
      final c = cand[cells[k]];
      twice |= once & c;
      once |= c;
    }
    final single = once & ~twice;
    if (single == 0) continue;
    final bit = single & -single;
    for (var k = 0; k < 9; k++) {
      if (cand[cells[k]] & bit != 0) {
        return Step.place(
          t,
          cell: cells[k],
          digit: lowestBit(bit) + 1,
          houses: [h],
        );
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

bool _sees(int a, int b) =>
    a != b &&
    (rowOf(a) == rowOf(b) || colOf(a) == colOf(b) || boxOf(a) == boxOf(b));

/// [d] için güçlü bağlar: d'nin yalnızca iki yerde aday olduğu birimler.
/// Her bağ (birim, hücre1, hücre2).
List<(int, int, int)> _strongLinks(Grid g, int d) => [
  for (var h = 0; h < 27; h++)
    if (houses[h].where((i) => g.has(i, d)).toList() case [final a, final b])
      (h, a, b),
];

/// [a] ve [b]'nin ikisini de gören, d adayı olan hücreler ([skip] hariç).
List<(int, int)> _seeingBoth(Grid g, int d, int a, int b, List<int> skip) => [
  for (final i in peers[a])
    if (!skip.contains(i) && _sees(i, b) && g.has(i, d)) (i, d),
];

/// Skyscraper: iki paralel çizgide d'nin güçlü bağları; birer uçları aynı
/// kesen çizgide. 2-String Kite: bir satır ve bir sütun bağı; birer uçları
/// aynı kutuda. Her ikisinde de diğer iki uçtan biri d olmak zorundadır,
/// ikisini de gören hücrelerden d silinir.
Step? _turbotFish(Grid g, Technique t) {
  final kite = t == Technique.twoStringKite;
  for (var d = 1; d <= 9; d++) {
    final links = _strongLinks(g, d).where((l) => l.$1 < 18).toList();
    for (var x = 0; x < links.length; x++) {
      for (var y = x + 1; y < links.length; y++) {
        final (h1, a1, b1) = links[x];
        final (h2, a2, b2) = links[y];
        final rows1 = h1 < 9, rows2 = h2 < 9;
        if (kite ? rows1 == rows2 : rows1 != rows2) continue;
        for (final (p, q) in [(a1, b1), (b1, a1)]) {
          for (final (r, s) in [(a2, b2), (b2, a2)]) {
            // q ve r birbirini görüyor (zayıf bağ); p ve s uçlar.
            if (q == r || p == s || p == r || q == s) continue;
            final joined = kite
                ? boxOf(q) == boxOf(r) && !_sees(p, s)
                : (rows1 ? colOf(q) == colOf(r) : rowOf(q) == rowOf(r)) &&
                      (rows1 ? colOf(p) != colOf(s) : rowOf(p) != rowOf(s));
            if (!joined) continue;
            final elims = _seeingBoth(g, d, p, s, [p, q, r, s]);
            if (elims.isNotEmpty) {
              return Step.eliminate(
                t,
                eliminations: elims,
                digits: 1 << (d - 1),
                cells: [p, q, r, s],
                houses: [h1, h2],
              );
            }
          }
        }
      }
    }
  }
  return null;
}

/// XY-Wing: merkez {x,y}, kanatlar {x,z} ve {y,z} merkezi görür; iki kanadı
/// da gören hücrelerden z silinir.
Step? _xyWing(Grid g) {
  final bivalue = [
    for (var i = 0; i < 81; i++)
      if (g.values[i] == 0 && popCount(g.cand[i]) == 2) i,
  ];
  for (final p in bivalue) {
    final wings = [
      for (final w in bivalue)
        if (_sees(p, w) && popCount(g.cand[w] & g.cand[p]) == 1) w,
    ];
    for (var x = 0; x < wings.length; x++) {
      for (var y = x + 1; y < wings.length; y++) {
        final a = wings[x], b = wings[y];
        final z = g.cand[a] & g.cand[b] & ~g.cand[p];
        if (popCount(z) != 1 || g.cand[a] == g.cand[b]) continue;
        if ((g.cand[a] | g.cand[b]) & g.cand[p] != g.cand[p]) continue;
        final d = lowestBit(z) + 1;
        final elims = _seeingBoth(g, d, a, b, [p, a, b]);
        if (elims.isNotEmpty) {
          return Step.eliminate(
            Technique.xyWing,
            eliminations: elims,
            digits: z,
            cells: [p, a, b],
            houses: const [],
          );
        }
      }
    }
  }
  return null;
}

/// XYZ-Wing: merkez {x,y,z}, kanatlar {x,z} ve {y,z} merkezi görür; üçünü
/// de gören hücrelerden z silinir.
Step? _xyzWing(Grid g) {
  for (var p = 0; p < 81; p++) {
    if (g.values[p] != 0 || popCount(g.cand[p]) != 3) continue;
    final wings = [
      for (final w in peers[p])
        if (g.values[w] == 0 &&
            popCount(g.cand[w]) == 2 &&
            g.cand[w] & ~g.cand[p] == 0)
          w,
    ];
    for (var x = 0; x < wings.length; x++) {
      for (var y = x + 1; y < wings.length; y++) {
        final a = wings[x], b = wings[y];
        if (g.cand[a] == g.cand[b]) continue;
        final z = g.cand[a] & g.cand[b];
        if (popCount(z) != 1) continue;
        final d = lowestBit(z) + 1;
        final elims = [
          for (final (i, _) in _seeingBoth(g, d, a, b, [p, a, b]))
            if (_sees(i, p)) (i, d),
        ];
        if (elims.isNotEmpty) {
          return Step.eliminate(
            Technique.xyzWing,
            eliminations: elims,
            digits: z,
            cells: [p, a, b],
            houses: const [],
          );
        }
      }
    }
  }
  return null;
}

/// Benzersiz dikdörtgen (tip 1): iki satır, iki sütun ve tam iki kutuya
/// yayılan dört boş hücreden üçü yalnızca {a,b} ise, dördüncüden a ve b
/// silinir; yoksa bulmacanın iki çözümü olurdu. Yalnızca tek çözümlü
/// bulmacalarda geçerlidir (üretilenlerin hepsi öyle).
Step? _uniqueRectangle(Grid g) {
  for (var r1 = 0; r1 < 9; r1++) {
    for (var r2 = r1 + 1; r2 < 9; r2++) {
      for (var c1 = 0; c1 < 9; c1++) {
        for (var c2 = c1 + 1; c2 < 9; c2++) {
          final corners = [r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2];
          if (corners.map(boxOf).toSet().length != 2) continue;
          if (corners.any((i) => g.values[i] != 0)) continue;
          final pairs = [
            for (final i in corners)
              if (popCount(g.cand[i]) == 2) i,
          ];
          if (pairs.length != 3) continue;
          final mask = g.cand[pairs[0]];
          if (g.cand[pairs[1]] != mask || g.cand[pairs[2]] != mask) continue;
          final roof = corners.firstWhere((i) => !pairs.contains(i));
          if (g.cand[roof] & mask != mask) continue;
          return Step.eliminate(
            Technique.uniqueRectangle,
            eliminations: [for (final d in digitsOf(mask)) (roof, d)],
            digits: mask,
            cells: corners,
            houses: const [],
          );
        }
      }
    }
  }
  return null;
}

/// Basit boyama: d'nin güçlü bağları iki renkle boyanır; renklerden biri
/// doğrudur. Aynı renkte iki hücre birbirini görüyorsa o renk yanlıştır
/// (renk çakışması); iki rengi de gören hücreden d silinir (renk tuzağı).
Step? _simpleColoring(Grid g) {
  for (var d = 1; d <= 9; d++) {
    final links = _strongLinks(g, d);
    final adj = <int, List<int>>{};
    for (final (_, a, b) in links) {
      (adj[a] ??= []).add(b);
      (adj[b] ??= []).add(a);
    }
    final color = <int, int>{};
    final starts = adj.keys.toList()..sort();
    for (final start in starts) {
      if (color.containsKey(start)) continue;
      // Bileşeni iki renge boya (genişlik öncelikli).
      final comp = [start];
      color[start] = 0;
      for (var k = 0; k < comp.length; k++) {
        for (final n in adj[comp[k]]!) {
          if (!color.containsKey(n)) {
            color[n] = 1 - color[comp[k]]!;
            comp.add(n);
          }
        }
      }
      if (comp.length < 4) continue; // daha kısası daha basit tekniklerin işi
      comp.sort();
      final on = [
        for (final i in comp)
          if (color[i] == 0) i,
      ];
      final off = [
        for (final i in comp)
          if (color[i] == 1) i,
      ];
      for (final side in [on, off]) {
        final clash = side.any((a) => side.any((b) => _sees(a, b)));
        if (clash) {
          return Step.eliminate(
            Technique.simpleColoring,
            eliminations: [for (final i in side) (i, d)],
            digits: 1 << (d - 1),
            cells: comp,
            houses: const [],
          );
        }
      }
      final elims = [
        for (var i = 0; i < 81; i++)
          if (g.has(i, d) &&
              !color.containsKey(i) &&
              on.any((a) => _sees(i, a)) &&
              off.any((b) => _sees(i, b)))
            (i, d),
      ];
      if (elims.isNotEmpty) {
        return Step.eliminate(
          Technique.simpleColoring,
          eliminations: elims,
          digits: 1 << (d - 1),
          cells: comp,
          houses: const [],
        );
      }
    }
  }
  return null;
}

/// Zincirde en fazla bu kadar bağ (insanın izleyebileceği uzunluk).
const _maxChainLinks = 11;

/// Alternatif çıkarım zinciri (AIC). Düğümler (hücre, rakam) adaylarıdır.
/// Güçlü bağ: ikisinden biri kesin doğru (birimde rakamın iki yeri ya da iki
/// adaylı hücre). Zayıf bağ: ikisi birden doğru olamaz (aynı rakam, birbirini
/// gören hücreler ya da aynı hücrede iki rakam). Güçlü bağla başlayıp güçlü
/// bağla biten zincirde iki uçtan biri doğrudur; ikisiyle de çelişen adaylar
/// silinir. Yalnızca tek rakam kullanan zincir X-Chain, yalnızca iki adaylı
/// hücrelerden geçen zincir XY-Chain olarak adlandırılır. En kısa zincir seçilir.
Step? _chain(Grid g) {
  int node(int cell, int d) => cell * 9 + d - 1;
  final nodes = [
    for (var i = 0; i < 81; i++)
      for (final d in digitsOf(g.cand[i])) node(i, d),
  ];
  final strong = <int, List<int>>{};
  final weak = <int, List<int>>{};
  for (final n in nodes) {
    final i = n ~/ 9, d = n % 9 + 1;
    final st = <int>[];
    final wk = <int>[];
    for (final h in housesOf(i)) {
      final spots = [
        for (final j in houses[h])
          if (j != i && g.has(j, d)) j,
      ];
      if (spots.length == 1 && !st.contains(node(spots.first, d))) {
        st.add(node(spots.first, d));
      }
    }
    for (final j in peers[i]) {
      if (g.has(j, d)) wk.add(node(j, d));
    }
    for (final e in digitsOf(g.cand[i])) {
      if (e == d) continue;
      wk.add(node(i, e));
      if (popCount(g.cand[i]) == 2) st.add(node(i, e));
    }
    strong[n] = st;
    weak[n] = wk;
  }

  List<(int, int)> eliminationsFor(int a, int b) {
    final ia = a ~/ 9, da = a % 9 + 1, ib = b ~/ 9, db = b % 9 + 1;
    if (ia == ib) {
      return [
        for (final d in digitsOf(g.cand[ia]))
          if (d != da && d != db) (ia, d),
      ];
    }
    if (da == db) return _seeingBoth(g, da, ia, ib, [ia, ib]);
    if (!_sees(ia, ib)) return const [];
    return [if (g.has(ia, db)) (ia, db), if (g.has(ib, da)) (ib, da)];
  }

  // Her başlangıçtan genişlik öncelikli arama; durum (düğüm, son bağ güçlü mü).
  // Bağ sayısı arttıkça tüm başlangıçlar birlikte ilerlesin diye önce her
  // başlangıcın en kısa zincirleri toplanır, sonra en kısası seçilir.
  List<int>? best;
  List<(int, int)> bestElims = const [];
  for (final start in nodes) {
    final parent = <int, int>{}; // durum → önceki durum
    final depth = <int, int>{};
    int state(int n, bool strongLast) => n * 2 + (strongLast ? 1 : 0);
    var frontier = <int>[];
    for (final n in strong[start]!) {
      final s = state(n, true);
      parent[s] = -1;
      depth[s] = 1;
      frontier.add(s);
    }
    for (var len = 1; len <= _maxChainLinks && frontier.isNotEmpty; len++) {
      if (best != null && len >= best.length - 1) break;
      final next = <int>[];
      for (final s in frontier) {
        final n = s ~/ 2, strongLast = s.isOdd;
        if (strongLast && len >= 3) {
          final path = _path(start, s, parent);
          if (path != null) {
            final elims = eliminationsFor(start, n);
            if (elims.isNotEmpty &&
                (best == null || path.length < best.length)) {
              best = path;
              bestElims = elims;
            }
          }
        }
        // Güçlü bağdan sonra zayıf, zayıftan sonra güçlü bağ gelir
        // (güçlü bağ zayıf bağ olarak da kullanılabilir).
        final targets = strongLast ? [...weak[n]!, ...strong[n]!] : strong[n]!;
        for (final t in targets) {
          final ts = state(t, !strongLast);
          if (t == start || depth.containsKey(ts)) continue;
          depth[ts] = len + 1;
          parent[ts] = s;
          next.add(ts);
        }
      }
      frontier = next;
    }
  }
  if (best == null) return null;
  final digits = {for (final n in best) n % 9};
  final cells = [for (final n in best) n ~/ 9];
  final xy = [
    for (var k = 0; k + 1 < best.length; k += 2)
      best[k] ~/ 9 == best[k + 1] ~/ 9 && popCount(g.cand[best[k] ~/ 9]) == 2,
  ].every((b) => b);
  final t = digits.length == 1
      ? Technique.xChain
      : xy
      ? Technique.xyChain
      : Technique.aic;
  return Step.eliminate(
    t,
    eliminations: bestElims,
    digits: [for (final (_, d) in bestElims) 1 << (d - 1)]
        .fold(0, (a, b) => a | b),
    cells: cells,
    houses: const [],
  );
}

/// Başlangıçtan [end] durumuna zincirin düğümleri; bir düğüm iki kez
/// geçiyorsa (ya da hücre-rakam çelişkiliyse) null.
List<int>? _path(int start, int end, Map<int, int> parent) {
  final nodes = <int>[];
  for (var s = end; s != -1; s = parent[s]!) {
    nodes.add(s ~/ 2);
  }
  nodes.add(start);
  final path = nodes.reversed.toList();
  return path.toSet().length == path.length ? path : null;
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
