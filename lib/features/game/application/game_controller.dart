import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../archive/daily_records.dart';
import '../../settings/settings_controller.dart';
import '../domain/puzzle.dart';
import '../domain/sudoku.dart';
import 'game_state.dart';

final gameControllerProvider = NotifierProvider<GameController, GameState?>(
  GameController.new,
);

/// Aktif oyunu yönetir. Ekrandan çıkılınca oyun bellekte kalır, böylece
/// ana sayfadan "Devam et" ile dönülebilir.
class GameController extends Notifier<GameState?> {
  static const _historyLimit = 200;

  Timer? _timer;

  @override
  GameState? build() {
    ref.onDispose(_stopTimer);
    return null;
  }

  void start(GameSession session, Puzzle puzzle) {
    state = GameState.initial(session, puzzle);
    _startTimer();
  }

  void select(int index) {
    final s = state;
    if (s == null || s.paused) return;
    state = s.copyWith(selected: index);
  }

  void toggleNotes() {
    final s = _active();
    if (s == null) return;
    state = s.copyWith(notesMode: !s.notesMode);
  }

  void input(int digit) {
    final s = _editable();
    if (s == null) return;
    final i = s.selected;

    if (s.notesMode) {
      if (s.values[i] != 0) return;
      final notes = List.of(s.notes);
      notes[i] ^= 1 << digit;
      state = s.copyWith(notes: notes, history: _push(s));
      return;
    }

    if (s.values[i] == digit) return;
    _place(s, i, digit, history: _push(s), countMistake: true);
  }

  void erase() {
    final s = _editable();
    if (s == null) return;
    final i = s.selected;
    if (s.values[i] == 0 && s.notes[i] == 0) return;
    state = s.copyWith(
      values: List.of(s.values)..[i] = 0,
      notes: List.of(s.notes)..[i] = 0,
      history: _push(s),
    );
  }

  void undo() {
    final s = _active();
    if (s == null || !s.canUndo) return;
    final last = s.history.last;
    state = s.copyWith(
      values: last.values,
      notes: last.notes,
      history: s.history.sublist(0, s.history.length - 1),
    );
  }

  /// Seçili hücreyi (boş ya da yanlışsa), değilse ilk çözülmemiş hücreyi açar.
  void hint() {
    final s = _active();
    if (s == null || s.hintsLeft == 0) return;

    bool unsolved(int i) => s.values[i] != s.puzzle.solution[i];
    var target = s.selected;
    if (target < 0 || s.isGiven(target) || !unsolved(target)) {
      target = List.generate(
        81,
        (i) => i,
      ).firstWhere(unsolved, orElse: () => -1);
      if (target < 0) return;
    }

    final answer = s.puzzle.solution[target];
    // İpucu geri alınamasın: geçmişteki anlık görüntülere de işlenir.
    final history = [
      for (final snap in s.history)
        GameSnapshot(
          List.of(snap.values)..[target] = answer,
          List.of(snap.notes)..[target] = 0,
        ),
    ];
    _place(
      s.copyWith(selected: target, hintsLeft: s.hintsLeft - 1),
      target,
      answer,
      history: history,
      countMistake: false,
    );
  }

  void pause() {
    final s = state;
    // Zen'de süre tutulmadığı için duraklatma da yok.
    if (s == null || s.paused || s.completed || s.session.zen) return;
    _stopTimer();
    state = s.copyWith(paused: true);
  }

  void resume() {
    final s = state;
    if (s == null || s.completed) return;
    if (s.paused) state = s.copyWith(paused: false);
    _startTimer();
  }

  void togglePause() => state?.paused == true ? resume() : pause();

  void _place(
    GameState s,
    int i,
    int digit, {
    required List<GameSnapshot> history,
    required bool countMistake,
  }) {
    final values = List.of(s.values)..[i] = digit;
    final notes = List.of(s.notes)..[i] = 0;
    if (ref.read(settingsProvider).autoClearNotes) {
      final mask = ~(1 << digit);
      for (final j in Sudoku.peers[i]) {
        notes[j] &= mask;
      }
    }

    final wrong = digit != s.puzzle.solution[i];
    final completed = _matches(values, s.puzzle.solution);
    final next = s.copyWith(
      values: values,
      notes: notes,
      history: history,
      mistakes: countMistake && wrong ? s.mistakes + 1 : s.mistakes,
      completed: completed,
    );
    state = next;
    if (completed) _onCompleted(next);
  }

  void _onCompleted(GameState s) {
    _stopTimer();
    final date = s.session.dailyDate;
    if (date != null) {
      ref
          .read(dailyRecordsProvider.notifier)
          .markSolved(date, s.elapsedSeconds);
    }
  }

  GameState? _active() {
    final s = state;
    if (s == null || s.paused || s.completed) return null;
    return s;
  }

  GameState? _editable() {
    final s = _active();
    if (s == null || s.selected < 0 || s.isGiven(s.selected)) return null;
    return s;
  }

  List<GameSnapshot> _push(GameState s) {
    final h = [...s.history, GameSnapshot(s.values, s.notes)];
    return h.length > _historyLimit ? h.sublist(h.length - _historyLimit) : h;
  }

  static bool _matches(List<int> a, List<int> b) {
    for (var i = 0; i < 81; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _startTimer() {
    _timer?.cancel();
    if (state?.session.zen ?? false) return; // Zen'de süre tutulmaz.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = state;
      if (s == null || s.paused || s.completed) return;
      state = s.copyWith(elapsedSeconds: s.elapsedSeconds + 1);
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }
}
