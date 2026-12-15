// Çözümü bilinen bulmacalar.
//
// Hepsi gömülmeden önce test tarafındaki yardımcılarla (sudoku_checks.dart)
// doğrulandı: countSolutions == 1 (tek çözüm) ve çözüm isValidSolution.
// Çözümler de uygulamanın çözücüsüyle değil, oradaki referenceSolve ile
// bulundu; böylece çözücü testi kendi çıktısıyla karşılaştırılmıyor.
// solver_test.dart'taki ilk test bu doğrulamayı her çalıştırmada tekrarlar.

class KnownPuzzle {
  const KnownPuzzle(this.name, this.puzzle, this.solution);

  final String name;
  final String puzzle; // '.' veya '0' boş hücre
  final String solution;
}

const knownPuzzles = [
  KnownPuzzle(
    'kolay (Wikipedia örneği, 30 ipucu)',
    '530070000600195000098000060800060003400803001700020006060000280000419005000080079',
    '534678912672195348198342567859761423426853791713924856961537284287419635345286179',
  ),
  KnownPuzzle(
    'orta (Norvig grid1, 32 ipucu)',
    '003020600900305001001806400008102900700000008006708200002609500800203009005010300',
    '483921657967345821251876493548132976729564138136798245372689514814253769695417382',
  ),
  KnownPuzzle(
    'zor (Norvig grid2, 17 ipucu)',
    '4.....8.5.3..........7......2.....6.....8.4......1.......6.3.7.5..2.....1.4......',
    '417369825632158947958724316825437169791586432346912758289643571573291684164875293',
  ),
  KnownPuzzle(
    'çok zor (AI Escargot, 23 ipucu)',
    '1....7.9..3..2...8..96..5....53..9...1..8...26....4...3......1..4......7..7...3..',
    '162857493534129678789643521475312986913586742628794135356478219241935867897261354',
  ),
  KnownPuzzle(
    "Arto Inkala'nın 'dünyanın en zor sudokusu' (2012, 21 ipucu)",
    '8..........36......7..9.2...5...7.......457.....1...3...1....68..85...1..9....4..',
    '812753649943682175675491283154237896369845721287169534521974368438526917796318452',
  ),
  KnownPuzzle(
    '17 ipuçlu (Gordon Royle listesinden)',
    '000000010400000000020000000000050407008000300001090000300400200050100000000806000',
    '693784512487512936125963874932651487568247391741398625319475268856129743274836159',
  ),
];
