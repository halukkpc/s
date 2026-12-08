/// 9x9 tahta için indeks yardımcıları.
abstract final class Sudoku {
  static int row(int i) => i ~/ 9;
  static int col(int i) => i % 9;
  static int box(int i) => (row(i) ~/ 3) * 3 + col(i) ~/ 3;

  static bool isPeer(int a, int b) =>
      a != b && (row(a) == row(b) || col(a) == col(b) || box(a) == box(b));

  /// Her hücre için aynı satır, sütun veya kutudaki diğer 20 hücre.
  static final List<List<int>> peers = List.generate(
    81,
    (i) => [
      for (var j = 0; j < 81; j++)
        if (isPeer(i, j)) j,
    ],
    growable: false,
  );
}

/// Bir hücrenin satır, sütun ve kutusundaki hücreler (kendisi dahil).
List<List<int>> unitsOf(int i) {
  final r = Sudoku.row(i), c = Sudoku.col(i);
  final br = r ~/ 3 * 3, bc = c ~/ 3 * 3;
  return [
    [for (var k = 0; k < 9; k++) r * 9 + k],
    [for (var k = 0; k < 9; k++) k * 9 + c],
    [
      for (var dr = 0; dr < 3; dr++)
        for (var dc = 0; dc < 3; dc++) (br + dr) * 9 + bc + dc,
    ],
  ];
}
