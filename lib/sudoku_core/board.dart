import 'dart:typed_data';

import 'rng.dart';

/// 9 bit: bit 0 = rakam 1 … bit 8 = rakam 9.
const int allDigits = 0x1FF;

// Çözüm sayacı üretimde binlerce kez çağrıldığı için indeks ve bit sayısı
// tablolardan okunur. Tablolar ve tahta dizileri typed data: derlenmiş
// (AOT, telefondaki) kodda sıradan List'e göre belirgin şekilde hızlı.
final Uint8List _rowT = Uint8List.fromList([
  for (var i = 0; i < 81; i++) i ~/ 9,
]);
final Uint8List _colT = Uint8List.fromList([
  for (var i = 0; i < 81; i++) i % 9,
]);
final Uint8List _boxT = Uint8List.fromList([
  for (var i = 0; i < 81; i++) (i ~/ 27) * 3 + (i % 9) ~/ 3,
]);
final Uint8List _bitsT = Uint8List.fromList([
  for (var x = 0; x < 512; x++) _countBits(x),
]);

int rowOf(int i) => _rowT[i];
int colOf(int i) => _colT[i];
int boxOf(int i) => _boxT[i];

int _countBits(int x) {
  var c = 0;
  while (x != 0) {
    x &= x - 1;
    c++;
  }
  return c;
}

/// Bir sayıda kaç bit 1? (Dart'ta hazır fonksiyon yok.)
int popCount(int x) => x >= 0 && x < 512 ? _bitsT[x] : _countBits(x);

/// En düşük 1 bitinin indeksi (0 → rakam 1).
int lowestBit(int x) => (x & -x).bitLength - 1;

/// Maskedeki rakamlar, küçükten büyüğe.
List<int> digitsOf(int mask) => [
  for (var d = 1; d <= 9; d++)
    if (mask & (1 << (d - 1)) != 0) d,
];

/// Bit maskeli tahta: her satır, sütun ve kutu için kullanılan rakamlar.
class Board {
  /// [start] 81 hücre, 0 = boş. Çakışan ipucu varsa [ok] false olur.
  Board(List<int> start) : cells = Uint8List(81) {
    for (var i = 0; i < 81; i++) {
      final d = start[i];
      if (d == 0) continue;
      if (candidates(i) & (1 << (d - 1)) == 0) ok = false;
      place(i, d);
    }
  }

  final Uint8List cells;
  final _rows = Uint16List(9);
  final _cols = Uint16List(9);
  final _boxes = Uint16List(9);
  bool ok = true;

  /// Hücreye girebilecek rakamlar (dolu hücre için anlamsız).
  int candidates(int i) =>
      allDigits & ~(_rows[_rowT[i]] | _cols[_colT[i]] | _boxes[_boxT[i]]);

  void place(int i, int d) {
    final b = 1 << (d - 1);
    cells[i] = d;
    _rows[_rowT[i]] |= b;
    _cols[_colT[i]] |= b;
    _boxes[_boxT[i]] |= b;
  }

  void remove(int i) {
    final b = ~(1 << (cells[i] - 1));
    _rows[_rowT[i]] &= b;
    _cols[_colT[i]] &= b;
    _boxes[_boxT[i]] &= b;
    cells[i] = 0;
  }

  /// Son [pickCell] çağrısının seçtiği hücrenin adayları.
  int pickedMask = 0;

  /// [pickCell]'in taradığı boş hücrelerin adayları. Tarama erken bitmediyse
  /// (seçilen hücrenin birden çok adayı varsa) tüm boş hücreler günceldir.
  final _scan = Uint16List(81);

  /// En az adaylı boş hücre (MRV); adayları [pickedMask]'e yazılır.
  /// -1: tahta dolu; -2: adayı kalmamış bir hücre var (çıkmaz).
  /// (Kayıt (record) döndürmek derlenmiş kodda her çağrıda nesne yaratıyor.)
  int pickCell() {
    var best = -1, bestCount = 10, bestMask = 0;
    for (var i = 0; i < 81; i++) {
      if (cells[i] != 0) continue;
      final m = candidates(i);
      _scan[i] = m;
      final c = _bitsT[m];
      if (c == 0) return -2;
      if (c < bestCount) {
        best = i;
        bestCount = c;
        bestMask = m;
        if (c == 1) break;
      }
    }
    pickedMask = bestMask;
    return best;
  }
}

/// [grid]'in çözüm sayısı; [limit]'e ulaşınca saymayı bırakır.
/// Tek çözüm kontrolü: `countSolutions(grid) == 1`.
int countSolutions(List<int> grid, {int limit = 2}) {
  final b = Board(grid);
  return b.ok ? _count(b, limit) : 0;
}

/// 27 birimin hücreleri art arda (birim u: [u*9, u*9+9)): 0–8 satırlar,
/// 9–17 sütunlar, 18–26 kutular.
final Uint8List _unitCells = Uint8List.fromList([
  for (var r = 0; r < 9; r++)
    for (var c = 0; c < 9; c++) r * 9 + c,
  for (var c = 0; c < 9; c++)
    for (var r = 0; r < 9; r++) r * 9 + c,
  for (var x = 0; x < 9; x++)
    for (var k = 0; k < 9; k++)
      ((x ~/ 3) * 3 + k ~/ 3) * 9 + (x % 3) * 3 + k % 3,
]);

/// Çözüm sayacı. En az adaylı hücreden dallanır; ondan önce "tek yer"
/// zorlamasına bakar: bir birimde bir rakamın tek yeri kaldıysa yalnızca o
/// yerleştirme denenir, hiç yeri kalmadıysa dal çıkmazdır. Zorunlu adımlar
/// çözüm sayısını değiştirmez, yalnızca aramayı kısaltır.
int _count(Board b, int limit) {
  final cell = b.pickCell();
  if (cell == -2) return 0;
  if (cell == -1) return 1;
  final mask = b.pickedMask;
  if (_bitsT[mask] > 1) {
    final forced = _hiddenSingle(b);
    if (forced == -2) return 0;
    if (forced >= 0) {
      final fc = forced >> 4;
      b.place(fc, forced & 15);
      final n = _count(b, limit);
      b.remove(fc);
      return n;
    }
  }
  var total = 0, m = mask;
  while (m != 0) {
    final d = lowestBit(m) + 1;
    m &= m - 1;
    b.place(cell, d);
    total += _count(b, limit - total);
    b.remove(cell);
    if (total >= limit) break;
  }
  return total;
}

/// İlk "tek yer": hücre * 16 + rakam. Yoksa -1; bir birimde gereken bir
/// rakamın hiç yeri yoksa -2.
int _hiddenSingle(Board b) {
  // Yalnızca tam taramadan sonra çağrılır: boş hücrelerin adayları _scan'de.
  final cells = b.cells, cand = b._scan;
  for (var u = 0; u < 243; u += 9) {
    var once = 0, twice = 0, placed = 0;
    for (var k = u; k < u + 9; k++) {
      final i = _unitCells[k];
      final v = cells[i];
      if (v != 0) {
        placed |= 1 << (v - 1);
        continue;
      }
      final c = cand[i];
      twice |= once & c;
      once |= c;
    }
    final needed = allDigits & ~placed;
    if (needed & ~once != 0) return -2;
    final single = once & ~twice & needed;
    if (single != 0) {
      final bit = single & -single;
      for (var k = u; k < u + 9; k++) {
        final i = _unitCells[k];
        if (cells[i] == 0 && cand[i] & bit != 0) {
          return i * 16 + lowestBit(bit) + 1;
        }
      }
    }
  }
  return -1;
}

/// Tek çözümlü bir bulmacadan [removed] hücreleri silindikten sonra ([grid]
/// bu silinmiş hali) bulmaca hâlâ tek çözümlü mü? [solution] bilinen çözüm.
///
/// `countSolutions(grid) == 1` ile aynı sonucu verir ama çok daha hızlıdır:
/// silmeden önce tek çözüm olduğu için, ikinci bir çözüm ancak silinen
/// hücrelerden birinde farklı bir rakam taşıyabilir. Bu yüzden yalnızca o
/// dallar aranır: ilk silinen hücre farklıysa, ya da o aynı ve ikincisi
/// farklıysa, ... Silmeden önceki bulmaca tek çözümlü olmalıdır.
bool stillUnique(List<int> grid, List<int> solution, List<int> removed) {
  final b = Board(grid);
  return b.ok && stillUniqueOn(b, solution, removed);
}

/// [stillUnique]'in tahtayı yeniden kurmayan hali: [b] silinmiş bulmacadır
/// ve dönüşte aynı durumda bırakılır (silme döngüsünde tek tahta kullanılır).
bool stillUniqueOn(Board b, List<int> solution, List<int> removed) {
  var unique = true;
  var placed = 0;
  for (final cell in removed) {
    var m = b.candidates(cell) & ~(1 << (solution[cell] - 1));
    while (m != 0 && unique) {
      final d = lowestBit(m) + 1;
      m &= m - 1;
      b.place(cell, d);
      if (_count(b, 1) > 0) unique = false;
      b.remove(cell);
    }
    if (!unique) break;
    // Sonraki dallarda bu hücre çözümdeki rakamı taşır.
    b.place(cell, solution[cell]);
    placed++;
  }
  for (var k = 0; k < placed; k++) {
    b.remove(removed[k]);
  }
  return unique;
}

/// İlk bulunan çözüm; çözüm yoksa null.
List<int>? solve(List<int> grid) {
  final b = Board(grid);
  if (!b.ok) return null;
  return _fill(b, null) ? List.of(b.cells) : null;
}

/// Rastgele dolu, geçerli bir ızgara.
List<int> generateFullGrid(Rng rng) {
  final b = Board(List<int>.filled(81, 0));
  _fill(b, rng);
  return List.of(b.cells);
}

bool _fill(Board b, Rng? rng) {
  final cell = b.pickCell();
  if (cell == -1) return true;
  if (cell == -2) return false;
  final digits = digitsOf(b.pickedMask);
  rng?.shuffle(digits);
  for (final d in digits) {
    b.place(cell, d);
    if (_fill(b, rng)) return true;
    b.remove(cell);
  }
  return false;
}
