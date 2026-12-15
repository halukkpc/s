import 'rng.dart';

/// 9 bit: bit 0 = rakam 1 … bit 8 = rakam 9.
const int allDigits = 0x1FF;

// Çözüm sayacı üretimde binlerce kez çağrıldığı için indeks ve bit sayısı
// tablolardan okunur.
final List<int> _rowT = List.unmodifiable([
  for (var i = 0; i < 81; i++) i ~/ 9,
]);
final List<int> _colT = List.unmodifiable([for (var i = 0; i < 81; i++) i % 9]);
final List<int> _boxT = List.unmodifiable([
  for (var i = 0; i < 81; i++) (i ~/ 27) * 3 + (i % 9) ~/ 3,
]);
final List<int> _bitsT = List.unmodifiable([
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
  Board(List<int> start) : cells = List<int>.filled(81, 0) {
    for (var i = 0; i < 81; i++) {
      final d = start[i];
      if (d == 0) continue;
      if (candidates(i) & (1 << (d - 1)) == 0) ok = false;
      place(i, d);
    }
  }

  final List<int> cells;
  final _rows = List<int>.filled(9, 0);
  final _cols = List<int>.filled(9, 0);
  final _boxes = List<int>.filled(9, 0);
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

  /// En az adaylı boş hücre ve adayları (MRV). Hücre -1: tahta dolu;
  /// -2: adayı kalmamış bir hücre var (çıkmaz).
  (int, int) pickCell() {
    var best = -1, bestCount = 10, bestMask = 0;
    for (var i = 0; i < 81; i++) {
      if (cells[i] != 0) continue;
      final m = candidates(i);
      final c = _bitsT[m];
      if (c == 0) return (-2, 0);
      if (c < bestCount) {
        best = i;
        bestCount = c;
        bestMask = m;
        if (c == 1) break;
      }
    }
    return (best, bestMask);
  }
}

/// [grid]'in çözüm sayısı; [limit]'e ulaşınca saymayı bırakır.
/// Tek çözüm kontrolü: `countSolutions(grid) == 1`.
int countSolutions(List<int> grid, {int limit = 2}) {
  final b = Board(grid);
  return b.ok ? _count(b, limit) : 0;
}

int _count(Board b, int limit) {
  final (cell, mask) = b.pickCell();
  if (cell == -2) return 0;
  if (cell == -1) return 1;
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
  final (cell, mask) = b.pickCell();
  if (cell == -1) return true;
  if (cell == -2) return false;
  final digits = digitsOf(mask);
  rng?.shuffle(digits);
  for (final d in digits) {
    b.place(cell, d);
    if (_fill(b, rng)) return true;
    b.remove(cell);
  }
  return false;
}
