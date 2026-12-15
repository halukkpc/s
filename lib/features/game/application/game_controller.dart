import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/tr_date.dart';
import '../../archive/daily_records.dart';
import '../../settings/settings_controller.dart';
import '../../stats/game_history.dart';
import '../domain/hints.dart';
import '../domain/puzzle.dart';
import '../domain/sudoku.dart';
import 'game_state.dart';
import 'game_storage.dart';

final gameControllerProvider = NotifierProvider<GameController, GameState?>(
  GameController.new,
);

/// Açık olmayan türün yarım oyunu (ör. günlük bulmaca oynanırken kenara
/// alınmış "Yeni oyun"). [GameController] yönetir.
final parkedGameProvider = NotifierProvider<ParkedGame, GameState?>(
  ParkedGame.new,
);

class ParkedGame extends Notifier<GameState?> {
  @override
  GameState? build() => _loadSaved(ref.read(sharedPreferencesProvider)).parked;

  void set(GameState? game) => state = game;
}

/// [kind] türünün bitmemiş oyunu (açık olan ya da kenarda duran); yoksa null.
final unfinishedGameProvider = Provider.family<GameState?, GameKind>((
  ref,
  kind,
) {
  for (final g in [
    ref.watch(gameControllerProvider),
    ref.watch(parkedGameProvider),
  ]) {
    if (g != null && g.session.kind == kind && !g.over) return g;
  }
  return null;
});

/// Aktif oyunu yönetir. Ekrandan çıkılınca oyun bellekte kalır, böylece
/// ana sayfadan "Devam et" ile dönülebilir.
///
/// Her türden ([GameKind]) bir yarım oyun tutulur: biri açıkken ([state])
/// diğeri kenarda ([parkedGameProvider]) bekler; ikisi ayrı kaydedilir.
class GameController extends Notifier<GameState?> {
  static const _historyLimit = 200;

  Timer? _timer;

  /// Süre her saniye ilerler; kayıt yalnızca bu aralıkla tekrarlanır.
  static const _saveEverySeconds = 10;

  @override
  GameState? build() {
    ref.onDispose(_stopTimer);
    listenSelf(_persist);
    // Uygulama kapanmadan önce yarım kalan oyunlar duraklatılmış olarak döner.
    return _loadSaved(ref.read(sharedPreferencesProvider)).active;
  }

  GameState? get _parked => ref.read(parkedGameProvider);
  void _setParked(GameState? g) => ref.read(parkedGameProvider.notifier).set(g);

  /// [kind] türünün oyununu açık oyun yapar: açık olan (başka türdense)
  /// kenara alınır, kenardaki bu türden oyun açılır. Bu türden oyun yoksa
  /// açık oyun yoktur (null) ama diğer tür kenarda korunur.
  void activate(GameKind kind) {
    final s = state;
    if (s != null && s.session.kind == kind) return;
    final parked = _parked;
    final incoming = parked != null && parked.session.kind == kind
        ? parked
        : null;
    _stopTimer();
    final park = s == null || s.over ? null : s.copyWith(paused: true);
    if (park != null) {
      // Son hâli (süre dahil) hemen kaydedilir.
      ref
          .read(sharedPreferencesProvider)
          .setString(
            GameStorage.keyFor(park.session.kind),
            GameStorage.encode(park),
          );
    }
    _setParked(park);
    state = incoming;
  }

  /// Bitmemiş oyunu cihaza yazar; oyun bitince ya da atılınca kaydı siler.
  /// Yalnızca süre ilerlediyse her [_saveEverySeconds] saniyede bir yazar.
  void _persist(GameState? prev, GameState? next) {
    final prefs = ref.read(sharedPreferencesProvider);
    if (next == null) return; // kayıtlar discard/activate'te yönetilir
    final key = GameStorage.keyFor(next.session.kind);
    if (next.over) {
      prefs.remove(key);
      return;
    }
    final onlyTick =
        prev != null &&
        identical(prev.session, next.session) &&
        identical(prev.values, next.values) &&
        identical(prev.notes, next.notes) &&
        prev.selected == next.selected &&
        prev.notesMode == next.notesMode &&
        prev.paused == next.paused &&
        prev.elapsedSeconds != next.elapsedSeconds;
    if (onlyTick && next.elapsedSeconds % _saveEverySeconds != 0) return;
    prefs.setString(key, GameStorage.encode(next));
  }

  /// Yeni oyun başlatır. Aynı türden eski oyunun yerini alır; diğer türün
  /// yarım oyunu kenara alınır, silinmez.
  void start(GameSession session, Puzzle puzzle) {
    activate(session.kind);
    state = GameState.initial(session, puzzle);
    _startTimer();
  }

  /// Aynı bulmacayı baştan başlatır (ör. Kâbus'ta yanlış hakkı dolunca).
  void restart() {
    final s = state;
    if (s == null) return;
    final old = s.session;
    // Yeni oturum nesnesi: ekran bunu yeni bir oyun olarak görür.
    start(
      GameSession(
        id: old.id,
        title: old.title,
        subtitle: old.subtitle,
        dailyDate: old.dailyDate,
        zen: old.zen,
      ),
      s.puzzle,
    );
  }

  void select(int index) {
    final s = state;
    if (s == null || s.paused) return;
    state = s.copyWith(selected: index);
  }

  /// Rakamı sabitler ya da (aynı rakamsa) sabitlemeyi kaldırır.
  void toggleBrush(int digit) {
    final s = _active();
    if (s == null) return;
    state = s.copyWith(brush: s.brush == digit ? 0 : digit);
  }

  /// Hücreye dokunma. Sabit rakam varsa hücreyi seçip o rakamı yazar; hücrede
  /// zaten o rakam varsa siler (yanlış dokunuş tek dokunuşla düzelir).
  void tapCell(int index) {
    select(index);
    final s = _editable();
    if (s == null || s.brush == 0) return;
    if (!s.notesMode && s.values[index] == s.brush) {
      erase();
    } else {
      input(s.brush);
    }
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
      state = s.copyWith(notes: notes, history: _push(s), clearHint: true);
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
      clearHint: true,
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
      clearHint: true,
    );
  }

  /// İpucu iki adımdır: önce hücre seçilir ve nedeni gösterilir (hak burada
  /// harcanır), ikinci basışta ya da "Yaz" ile rakam yazılır.
  void hint() {
    final s = _active();
    if (s == null) return;
    if (s.pendingHint != null) return revealHint();
    if (s.hintsLeft == 0) return;
    final step = findHint(
      values: s.values,
      solution: s.puzzle.solution,
      givens: s.puzzle.givens,
      selected: s.selected,
    );
    state = s.copyWith(
      selected: step.cell,
      hintsLeft: s.hintsLeft - 1,
      pendingHint: step,
    );
  }

  /// Gösterilen ipucunun rakamını yazar (ek hak harcamaz).
  void revealHint() {
    final s = _active();
    final step = s?.pendingHint;
    if (s == null || step == null) return;
    final target = step.cell, answer = step.digit;
    // İpucu geri alınamasın: geçmişteki anlık görüntülere de işlenir.
    final history = [
      for (final snap in s.history)
        GameSnapshot(
          List.of(snap.values)..[target] = answer,
          List.of(snap.notes)..[target] = 0,
        ),
    ];
    _place(
      s.copyWith(selected: target),
      target,
      answer,
      history: history,
      countMistake: false,
    );
  }

  /// İpucu açıklamasını kapatır; rakam yazılmaz.
  void dismissHint() {
    final s = state;
    if (s == null || s.pendingHint == null) return;
    state = s.copyWith(clearHint: true);
  }

  void pause() {
    final s = state;
    // Zen'de süre tutulmadığı için duraklatma da yok.
    if (s == null || s.paused || s.over || s.session.zen) return;
    _stopTimer();
    state = s.copyWith(paused: true);
  }

  void resume() {
    final s = state;
    if (s == null || s.over) return;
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
    final mistakes = countMistake && wrong ? s.mistakes + 1 : s.mistakes;
    // Kâbus: yanlış hakkı dolunca oyun kaybedilir.
    final limit = s.mistakeLimit;
    final lost = limit != null && mistakes >= limit;
    var next = s.copyWith(
      values: values,
      notes: notes,
      history: history,
      mistakes: mistakes,
      completed: completed,
      lost: lost,
      clearHint: true,
    );
    // Dokuzu da yerleşen rakamın sabitlemesi kalkar (Zen'de doğruluk gizli).
    if (next.brush != 0 &&
        !next.session.zen &&
        next.remaining(next.brush) == 0) {
      next = next.copyWith(brush: 0);
    }
    // Bitiş penceresi durum değişince açılır; özet ondan önce hazır olmalı.
    if (completed) lastCompletion = _summarize(next);
    state = next;
    if (completed) _onCompleted(next);
    if (lost) _stopTimer();
  }

  /// Bellekteki ve kayıtlı tüm oyunları atar (ör. veriler sıfırlanınca).
  void discard() {
    _stopTimer();
    _setParked(null);
    state = null;
    final prefs = ref.read(sharedPreferencesProvider);
    for (final kind in GameKind.values) {
      prefs.remove(GameStorage.keyFor(kind));
    }
  }

  /// Son biten oyunun rekor/seri bilgisi (bitiş penceresi için).
  CompletionSummary? lastCompletion;

  /// Kayıtlara işlenmeden önceki duruma göre rekor ve seri hesaplanır.
  CompletionSummary _summarize(GameState s) {
    final date = s.session.dailyDate;
    final today = ref.read(todayProvider);
    final records = ref.read(dailyRecordsProvider);

    var newRecord = false;
    if (!s.session.zen) {
      final previous = [
        for (final g in ref.read(gameHistoryProvider))
          if (!g.zen && g.difficulty == s.puzzle.difficulty) g.seconds,
      ];
      newRecord =
          previous.isNotEmpty &&
          s.elapsedSeconds < previous.reduce((a, b) => a < b ? a : b);
    }

    int? streak;
    if (date != null && TrDate.sameDay(date, today)) {
      streak = currentStreak({...records, TrDate.key(date): 0}, today);
    }
    return CompletionSummary(newRecord: newRecord, streak: streak);
  }

  void _onCompleted(GameState s) {
    _stopTimer();
    final date = s.session.dailyDate;
    // Daha önce çözülmüş bir günlük tekrar oynandıysa istatistiklere yeni bir
    // çözüm olarak eklenmez; yalnızca süre rekoru güncellenebilir.
    final replay =
        date != null &&
        ref.read(dailyRecordsProvider).containsKey(TrDate.key(date));
    if (!replay) {
      ref
          .read(gameHistoryProvider.notifier)
          .add(
            FinishedGame(
              date: ref.read(todayProvider),
              difficulty: s.puzzle.difficulty,
              seconds: s.elapsedSeconds,
              mistakes: s.mistakes,
              zen: s.session.zen,
            ),
          );
    }
    if (date != null) {
      ref
          .read(dailyRecordsProvider.notifier)
          .markSolved(date, s.elapsedSeconds);
    }
  }

  GameState? _active() {
    final s = state;
    if (s == null || s.paused || s.over) return null;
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
      if (s == null || s.paused || s.over) return;
      state = s.copyWith(elapsedSeconds: s.elapsedSeconds + 1);
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }
}

/// Bitiş penceresinde gösterilen ek bilgiler.
class CompletionSummary {
  const CompletionSummary({required this.newRecord, this.streak});

  /// Aynı zorlukta (zen dışı) önceki en iyi süre geçildi mi?
  final bool newRecord;

  /// Bugünün bulmacasıysa, bu çözümle birlikte kesintisiz gün sayısı.
  final int? streak;
}

/// Kayıtlı yarım oyunlar: açılışta açık olan (günlük öncelikli) ve kenardaki.
/// Bozuk kayıtlar silinir. Eski sürümün tek kaydındaki günlük oyun kendi
/// kaydına taşınır. Aynı kayıtlarla her çağrıda aynı sonucu verir.
({GameState? active, GameState? parked}) _loadSaved(SharedPreferences prefs) {
  GameState? load(String key) {
    final saved = GameStorage.decode(prefs.getString(key));
    if (saved == null) prefs.remove(key);
    return saved;
  }

  var daily = load(GameStorage.dailyKey);
  var free = load(GameStorage.key);
  if (free != null && free.session.kind == GameKind.daily) {
    if (daily == null) {
      daily = free;
      prefs.setString(GameStorage.dailyKey, GameStorage.encode(daily));
    }
    free = null;
    prefs.remove(GameStorage.key);
  }
  return (active: daily ?? free, parked: daily == null ? null : free);
}
