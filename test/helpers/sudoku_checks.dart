// Testlerde kullanılan yardımcı fonksiyonlar.
//
// Bunlar uygulamanın koduna bilerek bağlı DEĞİL: testlerin "hakemi" olarak
// basit ve okunaklı yazıldılar. Böylece uygulamadaki çözücü yanlış çalışırsa,
// aynı hatayı yapan bir kontrolle yanlışlıkla "geçti" denmez.
//
// Tablo gösterimi: 81 elemanlı bir liste, satır satır; 0 = boş hücre.
// Örnek: grid[0] sol üst köşe, grid[8] ilk satırın son hücresi,
// grid[80] sağ alt köşe.

/// [row] satırındaki 9 hücrenin değerleri.
List<int> rowValues(List<int> grid, int row) => [
  for (var col = 0; col < 9; col++) grid[row * 9 + col],
];

/// [col] sütunundaki 9 hücrenin değerleri.
List<int> colValues(List<int> grid, int col) => [
  for (var row = 0; row < 9; row++) grid[row * 9 + col],
];

/// [box] kutusundaki 9 hücrenin değerleri. Kutular soldan sağa, yukarıdan
/// aşağıya 0..8 diye numaralanır.
List<int> boxValues(List<int> grid, int box) {
  final top = (box ~/ 3) * 3; // kutunun ilk satırı
  final left = (box % 3) * 3; // kutunun ilk sütunu
  return [
    for (var r = top; r < top + 3; r++)
      for (var c = left; c < left + 3; c++) grid[r * 9 + c],
  ];
}

/// 27 birimin (9 satır, 9 sütun, 9 kutu) değerleri.
List<List<int>> allUnits(List<int> grid) => [
  for (var i = 0; i < 9; i++) rowValues(grid, i),
  for (var i = 0; i < 9; i++) colValues(grid, i),
  for (var i = 0; i < 9; i++) boxValues(grid, i),
];

/// Tablo tamamen dolu mu ve her satır, sütun ve 3x3 kutuda 1–9 tam birer kez
/// geçiyor mu?
bool isValidSolution(List<int> grid) {
  if (grid.length != 81) return false;
  for (final unit in allUnits(grid)) {
    // Sıralanmış birim tam olarak 1,2,...,9 olmalı.
    final sorted = [...unit]..sort();
    for (var k = 0; k < 9; k++) {
      if (sorted[k] != k + 1) return false;
    }
  }
  return true;
}

/// Boş hücreler (0) hariç, dolu hücrelerde aynı birimde tekrar var mı?
/// Tekrar yoksa ve tüm değerler 0..9 arasındaysa true.
bool isValidPartial(List<int> grid) {
  if (grid.length != 81) return false;
  if (grid.any((v) => v < 0 || v > 9)) return false;
  for (final unit in allUnits(grid)) {
    final filled = unit.where((v) => v != 0).toList();
    if (filled.toSet().length != filled.length) return false; // tekrar var
  }
  return true;
}

/// [cell] hücresine konabilecek rakamlar: satırında, sütununda ve kutusunda
/// henüz olmayanlar.
List<int> optionsFor(List<int> grid, int cell) {
  final row = cell ~/ 9, col = cell % 9;
  final box = (row ~/ 3) * 3 + col ~/ 3;
  final used = {
    ...rowValues(grid, row),
    ...colValues(grid, col),
    ...boxValues(grid, box),
  };
  return [
    for (var d = 1; d <= 9; d++)
      if (!used.contains(d)) d,
  ];
}

/// Tablonun kaç çözümü olduğunu sayar; [limit]'e ulaşınca durur.
///
/// Tek çözüm kontrolü için `countSolutions(grid) == 1` yeter: ikinci çözüm
/// bulunduğu anda aramayı bırakır, bu yüzden boş tabloda bile hızlıdır.
/// Dolu hücrelerde tekrar varsa 0 döner. Verilen tablo değiştirilmez.
///
/// Yöntem: geri izleme (backtracking). Her adımda en az seçeneği olan boş
/// hücre seçilir; seçeneği hiç yoksa bu dal çıkmazdır. (En az seçenekli hücreyi
/// seçmek, zor bulmacalarda bile aramayı küçük tutar.)
int countSolutions(List<int> grid, {int limit = 2}) {
  if (!isValidPartial(grid)) return 0;
  final work = List<int>.of(grid); // girdiyi bozmamak için kopya
  return _count(work, limit);
}

int _count(List<int> grid, int limit) {
  // En az seçenekli boş hücreyi bul.
  var bestCell = -1;
  List<int> bestOptions = const [];
  for (var cell = 0; cell < 81; cell++) {
    if (grid[cell] != 0) continue;
    final options = optionsFor(grid, cell);
    if (options.isEmpty) return 0; // bu hücreye hiçbir rakam girmiyor: çıkmaz
    if (bestCell == -1 || options.length < bestOptions.length) {
      bestCell = cell;
      bestOptions = options;
    }
  }
  if (bestCell == -1) return 1; // boş hücre kalmadı: bir çözüm bulundu

  var total = 0;
  for (final d in bestOptions) {
    grid[bestCell] = d;
    total += _count(grid, limit - total);
    grid[bestCell] = 0; // geri al
    if (total >= limit) break; // yeterince çözüm bulundu, dur
  }
  return total;
}

/// Basit çözücü: ilk bulunan çözümü döndürür, yoksa null. Yalnızca test
/// verisini (bilinen bulmacaların çözümlerini) bağımsız olarak üretmek için.
List<int>? referenceSolve(List<int> grid) {
  if (!isValidPartial(grid)) return null;
  final work = List<int>.of(grid);
  return _fill(work) ? work : null;
}

bool _fill(List<int> grid) {
  var bestCell = -1;
  List<int> bestOptions = const [];
  for (var cell = 0; cell < 81; cell++) {
    if (grid[cell] != 0) continue;
    final options = optionsFor(grid, cell);
    if (options.isEmpty) return false;
    if (bestCell == -1 || options.length < bestOptions.length) {
      bestCell = cell;
      bestOptions = options;
    }
  }
  if (bestCell == -1) return true;
  for (final d in bestOptions) {
    grid[bestCell] = d;
    if (_fill(grid)) return true;
    grid[bestCell] = 0;
  }
  return false;
}

/// "53..7...." gibi 81 karakterlik metni listeye çevirir ('.' ve '0' boş).
List<int> parseGrid(String text) {
  final chars = text.replaceAll(RegExp(r'\s'), '').split('');
  assert(chars.length == 81, 'tablo 81 karakter olmalı: ${chars.length}');
  return [for (final ch in chars) ch == '.' ? 0 : int.parse(ch)];
}

/// Tabloyu hata mesajlarında okunaklı göstermek için 9 satırlık metne çevirir.
String formatGrid(List<int> grid) {
  final lines = <String>[];
  for (var r = 0; r < 9; r++) {
    if (r % 3 == 0 && r > 0) lines.add('------+-------+------');
    final row = [
      for (var c = 0; c < 9; c++)
        grid[r * 9 + c] == 0 ? '.' : '${grid[r * 9 + c]}',
    ];
    lines.add(
      '${row.sublist(0, 3).join(' ')} | ${row.sublist(3, 6).join(' ')} | '
      '${row.sublist(6, 9).join(' ')}',
    );
  }
  return lines.join('\n');
}
