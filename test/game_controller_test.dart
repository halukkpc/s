import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

void main() {
  late ProviderContainer container;
  final puzzle = const SamplePuzzleRepository().sample(Difficulty.medium);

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

  // Örnek bulmacada 0. hücre verilmiş (5); 2. ve 3. hücreler boş (cevap 4 ve 6).

  test('verilen hücre değiştirilemez', () {
    ctrl()
      ..select(0)
      ..input(1);
    expect(state().values[0], 5);
  });

  test('yanlış rakam hata sayar ve geri alınabilir', () {
    ctrl()
      ..select(2)
      ..input(1);
    expect(state().mistakes, 1);
    expect(state().isWrong(2), isTrue);

    ctrl().undo();
    expect(state().values[2], 0);
    expect(state().canUndo, isFalse);
  });

  test('not modunda rakamlar not olarak eklenip çıkarılır', () {
    ctrl()
      ..toggleNotes()
      ..select(2)
      ..input(1)
      ..input(2);
    expect(state().notesOf(2), [1, 2]);
    expect(state().values[2], 0);

    ctrl().input(1);
    expect(state().notesOf(2), [2]);
  });

  test('yerleşen rakam aynı satırdaki notlardan silinir', () {
    ctrl()
      ..toggleNotes()
      ..select(3)
      ..input(4)
      ..input(6)
      ..toggleNotes()
      ..select(2)
      ..input(4);
    expect(state().notesOf(3), [6]);
  });

  test('ipucu doğru rakamı yazar ve hakkı azaltır', () {
    ctrl()
      ..select(2)
      ..hint();
    // İlk basış nedeni gösterir, hakkı harcar; rakam henüz yazılmaz.
    expect(state().values[2], 0);
    expect(state().pendingHint?.digit, 4);
    expect(state().hintsLeft, GameState.maxHints - 1);
    ctrl().hint(); // İkinci basış yazar, ek hak harcamaz.
    expect(state().values[2], 4);
    expect(state().hintsLeft, GameState.maxHints - 1);
    expect(state().mistakes, 0);
  });

  test('ipucu geri al ile silinmez', () {
    ctrl()
      ..select(3)
      ..input(6)
      ..select(2)
      ..hint()
      ..revealHint()
      ..undo();
    expect(state().values[2], 4);
    expect(state().values[3], 0);
  });

  test('duraklatılınca hamle yapılamaz', () {
    ctrl()
      ..select(2)
      ..pause()
      ..input(4);
    expect(state().values[2], 0);
  });

  group('Zen modu', () {
    setUp(
      () => ctrl().start(
        const GameSession(id: 'zen', title: 'Zen', subtitle: '', zen: true),
        puzzle,
      ),
    );

    test('duraklatılamaz ve süre işlemez', () {
      ctrl().pause();
      expect(state().paused, isFalse);
      expect(state().elapsedSeconds, 0);
    });

    test('hatalar yalnızca tahta dolup çözüm tutmazsa gösterilir', () {
      ctrl()
        ..select(2)
        ..input(1);
      expect(state().showErrors(setting: true), isFalse);

      // Kalan tüm boş hücreleri doğru doldur; 2. hücre yanlış kalır.
      for (var i = 0; i < 81; i++) {
        if (puzzle.givens[i] != 0 || i == 2) continue;
        ctrl()
          ..select(i)
          ..input(puzzle.solution[i]);
      }
      expect(state().filledCount, 81);
      expect(state().completed, isFalse);
      expect(state().showErrors(setting: false), isTrue);
    });
  });

  test('tüm hücreler doğru doldurulunca oyun tamamlanır', () {
    for (var i = 0; i < 81; i++) {
      if (puzzle.givens[i] != 0) continue;
      ctrl()
        ..select(i)
        ..input(puzzle.solution[i]);
    }
    expect(state().completed, isTrue);
    expect(state().filledCount, 81);
  });
}
