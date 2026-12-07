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
