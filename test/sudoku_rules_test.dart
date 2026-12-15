// Tahta kuralları: satır/sütun/kutu yardımcıları, doğru-yanlış kararı ve
// verilen (given) hücrelerin hiçbir işlemle değişmemesi.
//
// Not: Oyunda varyant kural (çapraz, killer vb.) yok; yalnızca klasik
// satır, sütun ve 3x3 kutu kuralları test edilir.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/domain/sudoku.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

import 'helpers/sudoku_checks.dart';

void main() {
  group('Sudoku indeks yardımcıları', () {
    test('satır, sütun ve kutu numaraları köşe hücrelerde doğru', () {
      expect([Sudoku.row(0), Sudoku.col(0), Sudoku.box(0)], [0, 0, 0]);
      expect([Sudoku.row(8), Sudoku.col(8), Sudoku.box(8)], [0, 8, 2]);
      expect([Sudoku.row(40), Sudoku.col(40), Sudoku.box(40)], [4, 4, 4]);
      expect([Sudoku.row(72), Sudoku.col(72), Sudoku.box(72)], [8, 0, 6]);
      expect([Sudoku.row(80), Sudoku.col(80), Sudoku.box(80)], [8, 8, 8]);
    });

    test('her hücrenin tam 20 komşusu var, kendisi komşu değil', () {
      for (var i = 0; i < 81; i++) {
        final peers = Sudoku.peers[i];
        expect(peers.length, 20, reason: 'hücre $i');
        expect(peers.toSet().length, 20, reason: 'tekrar eden komşu: $i');
        expect(peers.contains(i), isFalse);
        // Komşuluk karşılıklıdır.
        for (final p in peers) {
          expect(Sudoku.peers[p].contains(i), isTrue);
        }
      }
    });

    test('unitsOf: hücrenin satırı, sütunu ve kutusu, 9\'ar hücre', () {
      for (var i = 0; i < 81; i++) {
        final units = unitsOf(i);
        expect(units.length, 3);
        for (final u in units) {
          expect(u.toSet().length, 9);
          expect(u.contains(i), isTrue);
        }
        // Üç birimin birleşimi = hücre + 20 komşu.
        expect(
          {...units[0], ...units[1], ...units[2]},
          {i, ...Sudoku.peers[i]},
        );
      }
    });

    test(
      'unitsOf ile kurulan kontrol tekrarı yakalar (hakemle aynı sonuç)',
      () {
        final solved = parseGrid(
          '534678912672195348198342567859761423426853791713924856961537284287419635345286179',
        );
        bool ok(List<int> g) => [
          for (var i = 0; i < 81; i++)
            for (final u in unitsOf(i)) u.map((j) => g[j]).toSet().length == 9,
        ].every((x) => x);
        expect(ok(solved), isTrue);
        expect(isValidSolution(solved), isTrue);

        // Satırda yer değiştirme: satırlar geçerli kalır, sütunlar bozulur.
        final swapped = List.of(solved)
          ..[0] = solved[1]
          ..[1] = solved[0];
        expect(ok(swapped), isFalse);
        expect(isValidSolution(swapped), isFalse);
      },
    );
  });

  group('verilen hücreler korunur', () {
    late ProviderContainer container;
    final puzzle = const SamplePuzzleRepository().sample(Difficulty.medium);
    final given = puzzle.givens.indexWhere((v) => v != 0);
    final empty = puzzle.givens.indexOf(0);

    GameController ctrl() => container.read(gameControllerProvider.notifier);
    GameState state() => container.read(gameControllerProvider)!;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      ctrl().start(
        const GameSession(id: 't', title: 'Test', subtitle: ''),
        puzzle,
      );
    });

    tearDown(() => container.dispose());

    void expectGivensIntact() {
      for (var i = 0; i < 81; i++) {
        if (puzzle.givens[i] != 0) {
          expect(state().values[i], puzzle.givens[i], reason: 'hücre $i');
          expect(state().notes[i], 0, reason: 'verilen hücrede not: $i');
        }
      }
    }

    test('rakam, silme ve not girişi verilen hücreyi değiştirmez', () {
      final other = puzzle.givens[given] % 9 + 1; // verilenden farklı rakam
      ctrl()
        ..select(given)
        ..input(other)
        ..erase()
        ..toggleNotes()
        ..input(other);
      expectGivensIntact();
      expect(state().history, isEmpty, reason: 'hiçbir hamle kaydedilmemeli');
    });

    test('sabit rakamla verilen hücreye dokunmak yalnızca seçer', () {
      ctrl()
        ..toggleBrush(puzzle.givens[given] % 9 + 1)
        ..tapCell(given);
      expect(state().selected, given);
      expectGivensIntact();
    });

    test('ipucu hiçbir zaman verilen hücreyi hedeflemez', () {
      ctrl().select(given);
      ctrl().hint();
      final hint = state().pendingHint!;
      expect(puzzle.givens[hint.cell], 0);
      expect(hint.digit, puzzle.solution[hint.cell]);
      ctrl().revealHint();
      expectGivensIntact();
    });

    test(
      'uzun bir hamle dizisinden ve tüm geri almalardan sonra da korunur',
      () {
        // Boş hücrelere yanlış ve doğru rakamlar, notlar; sonra hepsi geri alınır.
        final empties = [
          for (var i = 0; i < 81; i++)
            if (puzzle.givens[i] == 0) i,
        ].take(15);
        for (final i in empties) {
          ctrl()
            ..select(i)
            ..input(puzzle.solution[i] % 9 + 1)
            ..input(puzzle.solution[i])
            ..toggleNotes()
            ..input(1)
            ..toggleNotes();
        }
        expectGivensIntact();
        while (state().canUndo) {
          ctrl().undo();
        }
        expectGivensIntact();
        expect(state().values, puzzle.givens);
      },
    );

    test('isWrong yalnızca çözümle uyuşmayan girişte true', () {
      ctrl().select(empty);
      expect(
        state().isWrong(empty),
        isFalse,
        reason: 'boş hücre yanlış sayılmaz',
      );
      ctrl().input(puzzle.solution[empty] % 9 + 1);
      expect(state().isWrong(empty), isTrue);
      ctrl().input(puzzle.solution[empty]);
      expect(state().isWrong(empty), isFalse);
      expect(state().isWrong(given), isFalse);
    });

    test('remaining: yanlış yerleştirmeler kalan sayıyı azaltmaz', () {
      final d = puzzle.solution[empty];
      final before = state().remaining(d);
      // Aynı rakamı yanlış bir hücreye yaz.
      final wrongCell = [
        for (var i = 0; i < 81; i++)
          if (puzzle.givens[i] == 0 && puzzle.solution[i] != d) i,
      ].first;
      ctrl()
        ..select(wrongCell)
        ..input(d);
      expect(state().remaining(d), before);
      ctrl()
        ..select(empty)
        ..input(d);
      expect(state().remaining(d), before - 1);
    });
  });
}
