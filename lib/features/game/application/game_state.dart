import '../domain/difficulty.dart';
import '../domain/hints.dart';
import '../domain/puzzle.dart';

/// Oyun türü: her türden aynı anda bir yarım oyun tutulur ve türler
/// birbirinin yerine geçmez (günlük bulmaca "Yeni oyun"u silmez, tersi de).
enum GameKind {
  /// Günün ya da arşivden bir günün bulmacası.
  daily,

  /// "Yeni oyun" ile başlatılan bulmaca.
  free,
}

/// Oyunun nereden açıldığı ve başlıkta ne yazacağı.
class GameSession {
  const GameSession({
    required this.id,
    required this.title,
    required this.subtitle,
    this.dailyDate,
    this.zen = false,
  });

  final String id;
  final String title;
  final String subtitle;

  /// Zen modu: süre, sayaçlar ve anlık hata gösterimi yok.
  final bool zen;

  /// Günlük/arşiv bulmacasıysa ait olduğu gün.
  final DateTime? dailyDate;

  GameKind get kind => dailyDate != null ? GameKind.daily : GameKind.free;
}

/// Geri alma için tahtanın bir anlık görüntüsü.
class GameSnapshot {
  const GameSnapshot(this.values, this.notes);

  final List<int> values;
  final List<int> notes;
}

class GameState {
  const GameState({
    required this.session,
    required this.puzzle,
    required this.values,
    required this.notes,
    required this.selected,
    required this.notesMode,
    required this.hintsLeft,
    required this.elapsedSeconds,
    required this.paused,
    required this.mistakes,
    required this.history,
    required this.completed,
    this.lost = false,
    this.brush = 0,
    this.pendingHint,
  });

  factory GameState.initial(GameSession session, Puzzle puzzle) => GameState(
    session: session,
    puzzle: puzzle,
    values: List.of(puzzle.givens),
    notes: List.filled(81, 0),
    selected: -1,
    notesMode: false,
    hintsLeft: maxHints,
    elapsedSeconds: 0,
    paused: false,
    mistakes: 0,
    history: const [],
    completed: false,
  );

  static const maxHints = 3;

  /// Kâbus seviyesinde yanlış hakkı; bu kadar yanlışta oyun kaybedilir.
  static const nightmareMistakes = 3;

  final GameSession session;
  final Puzzle puzzle;

  /// Hücre değerleri (verilenler dahil); 0 = boş.
  final List<int> values;

  /// Hücre notları bit maskesi olarak: rakam d için (1 << d).
  final List<int> notes;

  /// Seçili hücre; -1 = seçim yok.
  final int selected;
  final bool notesMode;
  final int hintsLeft;
  final int elapsedSeconds;
  final bool paused;
  final int mistakes;
  final List<GameSnapshot> history;
  final bool completed;

  /// Yanlış hakkı doldu (yalnızca Kâbus): oyun kaybedildi.
  final bool lost;

  /// Oyun bitti mi (çözüldü ya da kaybedildi)? Bitmiş oyunda hamle yapılmaz.
  bool get over => completed || lost;

  /// Yanlış hakkı; sınır yoksa null. Yalnızca Kâbus'ta (Zen'de Kâbus yok).
  int? get mistakeLimit =>
      puzzle.difficulty == Difficulty.nightmare && !session.zen
      ? nightmareMistakes
      : null;

  /// Sabitlenen rakam (önce rakam, sonra hücre modu); 0 = yok.
  final int brush;

  /// Açıklaması gösterilen ama henüz yazılmamış ipucu.
  final HintStep? pendingHint;

  /// Tahtada vurgulanacak rakam: sabit rakam, yoksa seçili hücredeki.
  int get focusDigit => brush != 0 ? brush : selectedValue;

  bool isGiven(int i) => puzzle.givens[i] != 0;
  bool isWrong(int i) => values[i] != 0 && values[i] != puzzle.solution[i];
  bool get canUndo => history.isNotEmpty;
  int get filledCount => values.where((v) => v != 0).length;
  int get selectedValue => selected < 0 ? 0 : values[selected];

  /// Hatalar gösterilsin mi? Zen'de yalnızca tahta dolup çözüm tutmadığında.
  bool showErrors({required bool setting}) =>
      session.zen ? filledCount == 81 && !completed : setting;

  /// [digit] rakamından kaç tane daha doğru yerleştirilmesi gerektiği.
  int remaining(int digit) {
    var placed = 0;
    for (var i = 0; i < 81; i++) {
      if (values[i] == digit && puzzle.solution[i] == digit) placed++;
    }
    return 9 - placed;
  }

  List<int> notesOf(int i) => [
    for (var d = 1; d <= 9; d++)
      if (notes[i] & (1 << d) != 0) d,
  ];

  GameState copyWith({
    List<int>? values,
    List<int>? notes,
    int? selected,
    bool? notesMode,
    int? hintsLeft,
    int? elapsedSeconds,
    bool? paused,
    int? mistakes,
    List<GameSnapshot>? history,
    bool? completed,
    bool? lost,
    int? brush,
    HintStep? pendingHint,
    bool clearHint = false,
  }) => GameState(
    session: session,
    puzzle: puzzle,
    values: values ?? this.values,
    notes: notes ?? this.notes,
    selected: selected ?? this.selected,
    notesMode: notesMode ?? this.notesMode,
    hintsLeft: hintsLeft ?? this.hintsLeft,
    elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
    paused: paused ?? this.paused,
    mistakes: mistakes ?? this.mistakes,
    history: history ?? this.history,
    completed: completed ?? this.completed,
    lost: lost ?? this.lost,
    brush: brush ?? this.brush,
    pendingHint: clearHint ? null : pendingHint ?? this.pendingHint,
  );
}
