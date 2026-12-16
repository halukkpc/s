// İlk açılış öğreticisi ve oyun içi bir kerelik ipuçları.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_tips.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/techniques/digit_row.dart';
import 'package:sudoku/features/techniques/lessons.dart';
import 'package:sudoku/features/techniques/technique_board.dart';
import 'package:sudoku/features/tutorial/play_tutorial_screen.dart';
import 'package:sudoku/sudoku_core/board.dart' show digitsOf;
import 'package:sudoku/sudoku_core/logic/step.dart';

final _today = DateTime(2026, 12, 8);

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefsValues = const {},
  Size size = const Size(390, 844),
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        puzzleRepositoryProvider.overrideWithValue(
          GeneratedPuzzleRepository.inline(),
        ),
        sharedPreferencesProvider.overrideWithValue(prefs),
        todayProvider.overrideWithValue(_today),
      ],
      child: const SudokuApp(),
    ),
  );
  await _settle(tester);
  return ProviderScope.containerOf(tester.element(find.byType(SudokuApp)));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tapCell(WidgetTester tester, int cell) async {
  final board = find.byType(TechniqueBoard);
  await tester.ensureVisible(board);
  await tester.pump();
  final rect = tester.getRect(board);
  final size = rect.width / 9;
  await tester.tapAt(
    rect.topLeft + Offset((cell % 9 + 0.5) * size, (cell ~/ 9 + 0.5) * size),
  );
  await tester.pump();
}

Future<void> _tapDigit(WidgetTester tester, int d) async {
  final key = find.descendant(
    of: find.byType(DigitRow),
    matching: find.text('$d'),
  );
  await tester.ensureVisible(key);
  await tester.pump();
  await tester.tap(key);
  await _settle(tester);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text).last;
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _place(WidgetTester tester, LessonExample ex) async {
  await _tapCell(tester, ex.step.cell!);
  await _tapDigit(tester, ex.step.digit!);
  expect(find.text('Doğru!'), findsOneWidget);
  await _tapText(tester, 'Devam');
}

void main() {
  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.5),
  ]) {
    testWidgets('ilk açılışta oynayarak öğretici: baştan sona '
        '(${size.width.toInt()}, ×$scale)', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpApp(tester, size: size);
      expect(find.byType(PlayTutorialScreen), findsOneWidget);
      expect(find.text('Adım 1/4'), findsOneWidget);

      await _place(tester, lessonFor(Technique.fullHouse)!.example());

      // Kutuda tek yer: yanlış rakam uyarır.
      final box = lessonFor(Technique.hiddenSingleBox)!.example();
      await _tapCell(tester, box.step.cell!);
      await _tapDigit(tester, box.step.digit! % 9 + 1);
      expect(find.textContaining('buraya girmez'), findsOneWidget);
      await _tapDigit(tester, box.step.digit!);
      await _tapText(tester, 'Devam');

      // Not almak: not kapalıyken uyarır, açınca adaylar yazılır.
      final pair = lessonFor(Technique.nakedPair)!.example();
      final noteCell = tester
          .widget<TechniqueBoard>(find.byType(TechniqueBoard))
          .selected!;
      final digits = digitsOf(pair.grid.cand[noteCell]);
      expect(digits, hasLength(2));
      expect(find.textContaining(digits.join(' ve ')), findsOneWidget);
      await _tapDigit(tester, digits.first);
      expect(find.textContaining('Önce Not'), findsOneWidget);
      await _tapText(tester, 'Not kapalı');
      for (final d in digits) {
        await _tapDigit(tester, d);
      }
      expect(find.textContaining('Harika'), findsOneWidget);
      await _tapText(tester, 'Devam');

      expect(find.text('Hazırsın'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _tapText(tester, 'Oynamaya başla');
      expect(find.byType(PlayTutorialScreen), findsNothing);
    });
  }

  testWidgets('Atla öğreticiyi kapatır; bir daha açılmaz', (tester) async {
    final c = await _pumpApp(tester);
    await _tapText(tester, 'Atla');
    expect(find.byType(PlayTutorialScreen), findsNothing);
    expect(c.read(sharedPreferencesProvider).getBool('tutorial.seen'), isTrue);
  });

  group('oyun ipuçları', () {
    testWidgets('ilk yanlışta bir kez çıkar, yazınca kapanır', (tester) async {
      final c = await _pumpApp(tester, prefsValues: {'tutorial.seen': true});
      await _tapText(tester, 'Başla');
      final game = c.read(gameControllerProvider)!;
      final ctl = c.read(gameControllerProvider.notifier);
      final empty = [
        for (var i = 0; i < 81; i++)
          if (game.values[i] == 0) i,
      ];
      final cell = empty.first;
      final wrong = game.puzzle.solution[cell] % 9 + 1;
      ctl.select(cell);
      ctl.input(wrong);
      await _settle(tester);
      expect(c.read(gameTipProvider), GameTip.firstMistake);
      expect(find.textContaining('Altı çizili rakam yanlış'), findsOneWidget);

      ctl.erase();
      await _settle(tester);
      expect(c.read(gameTipProvider), isNull);

      // İkinci yanlışta tekrar çıkmaz.
      ctl.input(wrong);
      await _settle(tester);
      expect(c.read(gameTipProvider), isNull);
    });

    testWidgets('uzun süre takılınca Teknikler önerilir', (tester) async {
      final c = await _pumpApp(tester, prefsValues: {'tutorial.seen': true});
      await _tapText(tester, 'Başla');
      for (var i = 0; i < 185; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      // Orta ve üstünde önce kesişim dersi önerilir.
      final medium =
          c.read(gameControllerProvider)!.puzzle.difficulty.index >=
          Difficulty.medium.index;
      final expected = medium ? GameTip.stuckIntersections : GameTip.stuck;
      expect(c.read(gameTipProvider), expected);
      expect(find.textContaining('Takıldın mı?'), findsOneWidget);
      await tester.tap(find.byTooltip('Kapat').last);
      await _settle(tester);
      expect(c.read(gameTipProvider), isNull);
      expect(
        c
            .read(sharedPreferencesProvider)
            .getStringList(GameTipController.storageKey),
        contains(expected.name),
      );
    });
  });
}
