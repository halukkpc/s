import 'dart:convert';

import '../../../sudoku_core/logic/step.dart' show Technique;
import '../domain/difficulty.dart';
import '../domain/hints.dart';
import '../domain/puzzle.dart';
import 'game_state.dart';

/// Yarım kalan oyunun cihazda saklanması: tahta, notlar, geri alma geçmişi,
/// süre, sayaçlar ve gösterilmiş ama yazılmamış ipucu. Uygulama yeniden
/// açıldığında oyun duraklatılmış olarak geri gelir.
///
/// Bozuk kayıtta oyun hiç yüklenmez (null). Yalnızca geçmiş ya da bekleyen
/// ipucu bozuksa oyun yüklenir, o kısım atılır.
abstract final class GameStorage {
  /// "Yeni oyun" kaydı. (Eski sürümlerde tek kayıttı; içinde günlük bir oyun
  /// varsa açılışta [dailyKey]'e taşınır.)
  static const key = 'game.current';

  /// Günlük/arşiv bulmacası kaydı.
  static const dailyKey = 'game.daily';

  static String keyFor(GameKind kind) =>
      kind == GameKind.daily ? dailyKey : key;

  /// 2: geçmiş ve bekleyen ipucu eklendi. Sürüm 1 kayıtları da okunur.
  static const _version = 2;

  /// Not maskesinde kullanılan bitler (rakam d için 1 << d, d = 1..9).
  static const _noteBits = 0x3FE;

  static String encode(GameState s) => jsonEncode({
    'v': _version,
    'session': {
      'id': s.session.id,
      'title': s.session.title,
      'subtitle': s.session.subtitle,
      'zen': s.session.zen,
      if (s.session.dailyDate != null)
        'daily': s.session.dailyDate!.toIso8601String(),
    },
    'puzzle': {
      'id': s.puzzle.id,
      'difficulty': s.puzzle.difficulty.name,
      'givens': s.puzzle.givens.join(),
      'solution': s.puzzle.solution.join(),
    },
    'values': s.values.join(),
    'notes': s.notes,
    'selected': s.selected,
    'notesMode': s.notesMode,
    'hintsLeft': s.hintsLeft,
    'elapsed': s.elapsedSeconds,
    'mistakes': s.mistakes,
    'history': [
      for (final h in s.history) {'v': h.values.join(), 'n': h.notes},
    ],
    if (s.pendingHint case final h?)
      'hint': {
        'cell': h.cell,
        'digit': h.digit,
        'reason': h.reason,
        if (h.technique != null) 'technique': h.technique!.name,
        if (h.support != null) 'support': h.support!.name,
      },
  });

  /// Bozuk ya da eski biçimli veride null döner; asla hata fırlatmaz.
  static GameState? decode(String? raw) {
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final version = m['v'];
      if (version != 1 && version != _version) return null;
      final se = m['session'] as Map<String, dynamic>;
      final pz = m['puzzle'] as Map<String, dynamic>;
      final daily = se['daily'] as String?;

      final givens = _digits(pz['givens']);
      final solution = _digits(pz['solution']);
      final values = _digits(m['values']);
      final notes = _notes(m['notes']);
      for (var i = 0; i < 81; i++) {
        if (solution[i] == 0) return null;
        if (givens[i] != 0 &&
            (givens[i] != solution[i] || values[i] != givens[i])) {
          return null;
        }
      }

      final puzzle = Puzzle(
        id: pz['id'] as String,
        difficulty: Difficulty.values.byName(pz['difficulty'] as String),
        givens: givens,
        solution: solution,
      );
      final selected = m['selected'] as int;
      final state = GameState(
        session: GameSession(
          id: se['id'] as String,
          title: se['title'] as String,
          subtitle: se['subtitle'] as String,
          zen: se['zen'] as bool,
          dailyDate: daily == null ? null : DateTime.parse(daily),
        ),
        puzzle: puzzle,
        values: values,
        notes: notes,
        selected: selected < -1 || selected > 80 ? -1 : selected,
        notesMode: m['notesMode'] as bool,
        hintsLeft: (m['hintsLeft'] as int).clamp(0, GameState.maxHints),
        elapsedSeconds: _nonNegative(m['elapsed']),
        paused: true,
        mistakes: _nonNegative(m['mistakes']),
        history: _history(m['history'], givens),
        pendingHint: _hint(m['hint'], givens, solution, values),
        completed: false,
      );
      // Kaybedilmiş (yanlış hakkı dolmuş) oyun saklanmamalıydı.
      final limit = state.mistakeLimit;
      if (limit != null && state.mistakes >= limit) return null;
      // Bitmiş bir oyun saklanmamalıydı; yine de geri getirme.
      if (List.generate(81, (i) => i).every((i) => values[i] == solution[i])) {
        return null;
      }
      return state;
    } catch (_) {
      return null;
    }
  }

  /// 81 not maskesi; rakam dışı bitler temizlenir.
  static List<int> _notes(Object? raw) {
    final list = (raw as List).map((e) => (e as int) & _noteBits).toList();
    if (list.length != 81) throw const FormatException('81 not değil');
    return list;
  }

  static int _nonNegative(Object? raw) {
    final n = raw as int;
    if (n < 0) throw const FormatException('negatif');
    return n;
  }

  /// Geri alma geçmişi. Eksikse ya da bozuksa boş geçmiş (oyun yine yüklenir).
  static List<GameSnapshot> _history(Object? raw, List<int> givens) {
    if (raw == null) return const [];
    try {
      return [
        for (final e in raw as List)
          _snapshot(e as Map<String, dynamic>, givens),
      ];
    } catch (_) {
      return const [];
    }
  }

  static GameSnapshot _snapshot(Map<String, dynamic> e, List<int> givens) {
    final values = _digits(e['v']);
    for (var i = 0; i < 81; i++) {
      if (givens[i] != 0 && values[i] != givens[i]) {
        throw const FormatException('verilen hücre değişmiş');
      }
    }
    return GameSnapshot(values, _notes(e['n']));
  }

  /// Gösterilmiş ama yazılmamış ipucu; tutarsızsa atılır.
  static HintStep? _hint(
    Object? raw,
    List<int> givens,
    List<int> solution,
    List<int> values,
  ) {
    if (raw == null) return null;
    try {
      final h = raw as Map<String, dynamic>;
      final cell = h['cell'] as int, digit = h['digit'] as int;
      if (cell < 0 || cell > 80) return null;
      if (givens[cell] != 0 || solution[cell] != digit) return null;
      if (values[cell] == digit) return null; // zaten yazılmış
      final names = Technique.values.asNameMap();
      return HintStep(
        cell: cell,
        digit: digit,
        reason: h['reason'] as String,
        technique: names[h['technique'] as String?],
        support: names[h['support'] as String?],
      );
    } catch (_) {
      return null;
    }
  }

  static List<int> _digits(Object? s) {
    final str = s as String;
    if (str.length != 81) throw const FormatException('81 hane değil');
    return [
      for (final c in str.codeUnits)
        if (c >= 48 && c <= 57)
          c - 48
        else
          throw const FormatException('rakam değil'),
    ];
  }
}
