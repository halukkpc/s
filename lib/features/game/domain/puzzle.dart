import 'difficulty.dart';

/// 81 hücrelik bulmaca. Hücreler satır satır sıralanır; 0 = boş.
class Puzzle {
  Puzzle({
    required this.id,
    required this.difficulty,
    required List<int> givens,
    required List<int> solution,
  }) : assert(givens.length == 81),
       assert(solution.length == 81),
       givens = List.unmodifiable(givens),
       solution = List.unmodifiable(solution);

  factory Puzzle.fromStrings({
    required String id,
    required Difficulty difficulty,
    required String givens,
    required String solution,
  }) => Puzzle(
    id: id,
    difficulty: difficulty,
    givens: _parse(givens),
    solution: _parse(solution),
  );

  final String id;
  final Difficulty difficulty;
  final List<int> givens;
  final List<int> solution;

  int get clueCount => givens.where((v) => v != 0).length;

  static List<int> _parse(String s) => s.split('').map(int.parse).toList();
}
