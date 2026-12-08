import 'dart:convert';

import '../domain/difficulty.dart';
import '../domain/puzzle.dart';
import 'game_state.dart';

/// Yarım kalan oyunun cihazda saklanması. Geri alma geçmişi saklanmaz;
/// uygulama yeniden açıldığında oyun duraklatılmış olarak geri gelir.
abstract final class GameStorage {
  static const key = 'game.current';
  static const _version = 1;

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
  });

  /// Bozuk ya da eski biçimli veride null döner; asla hata fırlatmaz.
  static GameState? decode(String? raw) {
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['v'] != _version) return null;
      final se = m['session'] as Map<String, dynamic>;
      final pz = m['puzzle'] as Map<String, dynamic>;
      final daily = se['daily'] as String?;

      final givens = _digits(pz['givens']);
      final solution = _digits(pz['solution']);
      final values = _digits(m['values']);
      final notes = (m['notes'] as List).map((e) => e as int).toList();
      if (notes.length != 81) return null;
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
        elapsedSeconds: m['elapsed'] as int,
        paused: true,
        mistakes: m['mistakes'] as int,
        history: const [],
        completed: false,
      );
      // Bitmiş bir oyun saklanmamalıydı; yine de geri getirme.
      if (List.generate(81, (i) => i).every((i) => values[i] == solution[i])) {
        return null;
      }
      return state;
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
