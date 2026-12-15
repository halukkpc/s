// Rakam girişi, not temizleme ve Geri Al: her geri almada tahta ve notlar
// önceki hâline birebir dönmeli; etkisiz işlemler geçmişe yazılmamalı.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/domain/sudoku.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

final _puzzle = const SamplePuzzleRepository().sample(Difficulty.medium);

/// Boş hücreler (verilmeyenler), indeks sırasıyla.
final _empties = [
  for (var i = 0; i < 81; i++)
    if (_puzzle.givens[i] == 0) i,
];

/// Tahta ve notların karşılaştırılabilir kopyası (iç içe liste: expect
/// içerikleri karşılaştırır; record ise listeleri kimliğine göre karşılaştırırdı).
List<List<int>> _board(GameState s) => [List.of(s.values), List.of(s.notes)];

void main() {
  late ProviderContainer container;

  GameController ctrl() => container.read(gameControllerProvider.notifier);
  GameState state() => container.read(gameControllerProvider)!;

  Future<void> open({bool autoClearNotes = true}) async {
    SharedPreferences.setMockInitialValues({
      'settings.autoClearNotes': autoClearNotes,
    });
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    ctrl().start(
      const GameSession(id: 't', title: 'Test', subtitle: ''),
      _puzzle,
    );
  }

  tearDown(() => container.dispose());

  /// İki boş hücre aynı satırda (biri rakam alacak, diğerinde not var).
  (int, int) sameRowPair() {
    for (final a in _empties) {
      for (final b in _empties) {
        if (a != b && Sudoku.row(a) == Sudoku.row(b)) return (a, b);
      }
    }
    throw StateError('aynı satırda iki boş hücre yok');
  }

  test(
    'her hamle tek tek geri alınınca tahta ve notlar sırayla aynen döner',
    () async {
      await open();
      final (a, b) = sameRowPair();
      final d = _puzzle.solution[a];
      final checkpoints = [_board(state())];

      // 1) b'ye notlar, 2) a'ya yanlış rakam, 3) a'ya doğru rakam (b'deki d
      // notu silinir), 4) a'yı sil, 5) a'ya not.
      ctrl()
        ..select(b)
        ..toggleNotes()
        ..input(d);
      checkpoints.add(_board(state()));
      ctrl().input(d % 9 + 1);
      checkpoints.add(_board(state()));
      ctrl()
        ..toggleNotes()
        ..select(a)
        ..input(d % 9 + 1);
      checkpoints.add(_board(state()));
      ctrl().input(d);
      expect(state().notes[b] & (1 << d), 0, reason: 'komşudaki not silinmeli');
      checkpoints.add(_board(state()));
      ctrl().erase();
      checkpoints.add(_board(state()));
      ctrl()
        ..toggleNotes()
        ..input(3);
      checkpoints.add(_board(state()));

      expect(state().history.length, checkpoints.length - 1);
      for (var k = checkpoints.length - 2; k >= 0; k--) {
        ctrl().undo();
        expect(_board(state()), checkpoints[k], reason: '$k. duruma dönülmeli');
      }
      expect(state().canUndo, isFalse);
      ctrl().undo(); // geçmiş boşken etkisiz
      expect(_board(state()), checkpoints.first);
    },
  );

  test('doğru rakam komşu notlarından o rakamı siler, geri al notları geri getirir', () async {
    await open();
    final target = _empties.first;
    final d = _puzzle.solution[target];
    final peersWithNote = [
      for (final p in Sudoku.peers[target])
        if (_puzzle.givens[p] == 0) p,
    ];
    ctrl().toggleNotes();
    for (final p in peersWithNote) {
      ctrl()
        ..select(p)
        ..input(d)
        ..input(d % 9 + 1); // ikinci, silinmemesi gereken not
    }
    // Komşu olmayan bir hücreye de aynı not.
    final far = _empties.firstWhere(
      (i) => i != target && !Sudoku.isPeer(i, target),
    );
    ctrl()
      ..select(far)
      ..input(d)
      ..toggleNotes();
    final before = _board(state());

    ctrl()
      ..select(target)
      ..input(d);
    for (final p in peersWithNote) {
      expect(state().notes[p] & (1 << d), 0, reason: 'komşu $p');
      expect(
        state().notes[p] & (1 << (d % 9 + 1)),
        isNot(0),
        reason: 'diğer not',
      );
    }
    expect(state().notes[far] & (1 << d), isNot(0), reason: 'komşu olmayan');
    ctrl().undo();
    expect(_board(state()), before);
  });

  test('otomatik not temizleme kapalıysa komşu notlar kalır', () async {
    await open(autoClearNotes: false);
    final (a, b) = sameRowPair();
    final d = _puzzle.solution[a];
    ctrl()
      ..select(b)
      ..toggleNotes()
      ..input(d)
      ..toggleNotes()
      ..select(a)
      ..input(d);
    expect(state().notes[b] & (1 << d), isNot(0));
  });

  test(
    'rakam yazmak hücrenin kendi notlarını siler; geri al onları geri getirir',
    () async {
      await open();
      final cell = _empties.first;
      ctrl()
        ..select(cell)
        ..toggleNotes()
        ..input(1)
        ..input(5)
        ..toggleNotes();
      final notes = state().notes[cell];
      ctrl().input(_puzzle.solution[cell]);
      expect(state().notes[cell], 0);
      ctrl().undo();
      expect(state().notes[cell], notes);
      expect(state().values[cell], 0);
    },
  );

  test('not modunda dolu hücreye not yazılmaz, geçmişe de eklenmez', () async {
    await open();
    final cell = _empties.first;
    ctrl()
      ..select(cell)
      ..input(_puzzle.solution[cell])
      ..toggleNotes()
      ..input(2);
    expect(state().notes[cell], 0);
    expect(state().history.length, 1);
  });

  test('etkisiz işlemler geçmişe yazılmaz', () async {
    await open();
    final cell = _empties.first;
    final d = _puzzle.solution[cell];
    ctrl()
      ..select(cell)
      ..erase() // boş hücreyi silmek
      ..input(d)
      ..input(d); // aynı rakamı tekrar yazmak
    expect(state().history.length, 1);
    ctrl()
      ..select(-1)
      ..input(3); // seçim yokken giriş
    expect(state().history.length, 1);
  });

  test(
    'silme hem rakamı hem notları temizler, tek geri almayla ikisi döner',
    () async {
      await open();
      final cell = _empties.first;
      ctrl()
        ..select(cell)
        ..toggleNotes()
        ..input(4)
        ..toggleNotes()
        ..erase();
      expect(state().notes[cell], 0);
      ctrl().undo();
      expect(state().notes[cell], 1 << 4);
    },
  );

  test('geçmişteki anlık görüntüler sonraki hamlelerle değişmez', () async {
    await open();
    ctrl()
      ..select(_empties[0])
      ..input(_puzzle.solution[_empties[0]]);
    final snapshot = state().history.single;
    final values = List.of(snapshot.values), notes = List.of(snapshot.notes);
    for (final i in _empties.skip(1).take(10)) {
      ctrl()
        ..select(i)
        ..input(_puzzle.solution[i]);
    }
    expect(snapshot.values, values);
    expect(snapshot.notes, notes);
  });

  test('geri alma geçmişi en fazla 200 hamle tutar, en eskisi düşer', () async {
    await open();
    final cell = _empties.first;
    ctrl()
      ..select(cell)
      ..toggleNotes();
    for (var k = 0; k < 250; k++) {
      ctrl().input(k % 9 + 1);
    }
    expect(state().history.length, 200);
    var undos = 0;
    while (state().canUndo) {
      ctrl().undo();
      undos++;
    }
    expect(undos, 200);
    // 250 hamlenin ilk 50'si geri alınamaz: notlar 50 hamle sonraki hâlinde.
    var expected = 0;
    for (var k = 0; k < 50; k++) {
      expected ^= 1 << (k % 9 + 1);
    }
    expect(state().notes[cell], expected);
  });

  test('ipucu yazıldıktan sonra geri al eski hamleleri geri alır ama ipucunu silmez', () async {
    await open();
    final a = _empties[0], b = _empties[1];
    ctrl()
      ..select(a)
      ..toggleNotes()
      ..input(1)
      ..toggleNotes()
      ..select(b)
      ..hint();
    final hint = state().pendingHint!;
    ctrl().revealHint();
    expect(state().values[hint.cell], hint.digit);
    while (state().canUndo) {
      ctrl().undo();
    }
    expect(state().values[hint.cell], hint.digit);
    expect(state().notes[hint.cell], 0);
    if (hint.cell != a) expect(state().notes[a], 0, reason: 'not geri alındı');
  });
}
