// Teknikler bölümü: derslerin örnekleri, aşamalı gösterim, "Sen bul",
// ilerleme ve ipucundan derse geçiş.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/techniques/digit_row.dart';
import 'package:sudoku/features/techniques/lesson_progress.dart';
import 'package:sudoku/features/techniques/lessons.dart';
import 'package:sudoku/features/techniques/technique_board.dart';
import 'package:sudoku/features/techniques/techniques_screen.dart';
import 'package:sudoku/sudoku_core/logic/logic_solver.dart' show houses;
import 'package:sudoku/sudoku_core/logic/step.dart';

import 'helpers/sudoku_checks.dart';

final _today = DateTime(2026, 12, 8);

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({'tutorial.seen': true});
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

Future<void> _openLesson(WidgetTester tester, Lesson lesson) async {
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .push(
        MaterialPageRoute<void>(builder: (_) => LessonScreen(lesson: lesson)),
      );
  await _settle(tester);
}

/// Ders tahtasında [cell] hücresine dokunur.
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

Future<void> _tapButton(WidgetTester tester, String label) async {
  final f = find.text(label).last;
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

int _stage(WidgetTester tester) =>
    tester.widget<TechniqueBoard>(find.byType(TechniqueBoard)).stage;

Lesson _lesson(Technique t) => lessonFor(t)!;

void main() {
  group('ders örnekleri', () {
    for (final lesson in lessons) {
      test('${lesson.technique.name}: her örnek geçerli ve tekniğe uygun', () {
        expect(lesson.boards.length, greaterThanOrEqualTo(2));
        expect(lesson.boards.toSet(), hasLength(lesson.boards.length));
        for (var k = 0; k < lesson.boards.length; k++) {
          final board = [
            for (final ch in lesson.boards[k].split('')) int.parse(ch),
          ];
          expect(board, hasLength(81));
          expect(isValidPartial(board), isTrue);
          expect(countSolutions(board), 1, reason: 'örnek $k tek çözümlü');
          final solution = referenceSolve(board)!;

          final step = lesson.example(k).step;
          expect(step.technique, lesson.technique);
          if (step.isPlacement) {
            expect(board[step.cell!], 0);
            expect(step.digit, solution[step.cell!]);
          } else {
            expect(step.eliminations, isNotEmpty);
            for (final (i, d) in step.eliminations) {
              expect(d, isNot(solution[i]), reason: 'çözümdeki rakam silinmez');
            }
          }
          expect(lesson.showCandidates, !step.isPlacement);
        }
      });
    }

    test(
      'çift örnekleri gerçek çift: tek adaylı ya da tek yerli hücre yok',
      () {
        for (final t in [Technique.nakedPair, Technique.hiddenPair]) {
          final l = lessonFor(t)!;
          for (var k = 0; k < l.boards.length; k++) {
            final ex = l.example(k);
            final s = ex.step;
            expect(s.cells, hasLength(2));
            if (t == Technique.nakedPair) {
              for (final i in s.cells) {
                expect(ex.grid.cand[i], s.digits, reason: '${t.name} örnek $k');
              }
            } else {
              final house = houses[s.houses.first];
              for (var d = 1; d <= 9; d++) {
                if (s.digits & (1 << (d - 1)) == 0) continue;
                final places = [
                  for (final i in house)
                    if (ex.grid.values[i] == 0 && ex.grid.has(i, d)) i,
                ];
                expect(places.toSet(), s.cells.toSet(), reason: '${t.name} $k');
              }
            }
          }
        }
      },
    );

    test('aşama metinleri dolu ve Türkçe ekler doğru', () {
      for (final l in lessons) {
        for (var k = 0; k < l.boards.length; k++) {
          final texts = stageTexts(l.example(k).step);
          expect(texts, hasLength(3));
          for (final t in texts) {
            expect(t, isNot(contains('null')), reason: l.technique.name);
            expect(t, isNot(contains('satırnun')));
            expect(t, isNot(contains('sütunnun')));
            expect(t.length, greaterThan(10));
          }
        }
      }
      expect(digitPlural(5), "5'ler");
      expect(digitPlural(6), "6'lar");
      expect(digitPlural(9), "9'lar");
    });

    test('daireler: yan yana hücreler tek halkada, dağınıklar ayrı', () {
      expect(ringGroups([12, 11]), [
        [11, 12],
      ]);
      expect(ringGroups([4, 13, 22]), [
        [4, 13, 22],
      ]);
      expect(ringGroups([0, 2]), hasLength(2));
      expect(ringGroups([0, 10]), hasLength(2));
    });

    test('her grupta ders var, teknikler sırayla', () {
      for (final tier in lessonGroups.keys) {
        expect(lessons.where((l) => l.technique.tier == tier), isNotEmpty);
      }
      final order = [for (final l in lessons) l.technique.index];
      expect(order, [...order]..sort());
    });

    test('Sen bul denetimleri', () {
      final place = _lesson(Technique.hiddenSingleBox).example().step;
      expect(checkPlacement(place, place.cell!, place.digit!), isNull);
      expect(
        checkPlacement(place, place.cell!, place.digit! % 9 + 1),
        isNotNull,
      );
      expect(
        checkPlacement(place, (place.cell! + 1) % 81, place.digit!),
        isNotNull,
      );

      final elim = _lesson(Technique.pointing).example().step;
      final target = eliminationCells(elim);
      expect(checkEliminations(elim, target), isNull);
      expect(checkEliminations(elim, {}), contains('hücre daha var'));
      final other = List.generate(
        81,
        (i) => i,
      ).firstWhere((i) => !target.contains(i));
      expect(
        checkEliminations(elim, {...target, other}),
        contains('silinecek aday yok'),
      );
    });
  });

  testWidgets('Ayarlar → Teknikler: gruplar, sayaç ve dersler', (tester) async {
    final c = await _pumpApp(tester);
    c.read(lessonProgressProvider.notifier).complete(Technique.fullHouse);
    await tester.tap(find.text('Ayarlar'));
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('Teknikler'), 200);
    await tester.tap(find.text('Teknikler'));
    await _settle(tester);
    expect(find.byType(TechniquesScreen), findsOneWidget);
    expect(find.textContaining('1/4'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    for (final l in lessons) {
      await tester.scrollUntilVisible(find.text(l.title), 200);
      expect(find.text(l.title), findsOneWidget);
    }
  });

  testWidgets('adım adım: birim, desen, sonuç; ilerleme sayılmaz', (
    tester,
  ) async {
    final c = await _pumpApp(tester);
    final lesson = _lesson(Technique.pointing);
    await _openLesson(tester, lesson);
    final step = lesson.example().step;
    final texts = stageTexts(step);

    expect(_stage(tester), 0);
    expect(find.text(lessonTask(step)), findsOneWidget);
    await _tapButton(tester, 'Adım adım göster');
    expect(_stage(tester), 1);
    expect(find.text(texts[0]), findsOneWidget);
    await _tapButton(tester, 'Sonraki adım (2/3)');
    expect(_stage(tester), 2);
    expect(find.text(texts[1]), findsOneWidget);
    await _tapButton(tester, 'Sonraki adım (3/3)');
    expect(_stage(tester), 3);
    expect(find.text(texts[2]), findsOneWidget);
    // Kendisi bulmadan sonuca bakan oyuncu dersi çözmüş sayılmaz.
    expect(c.read(lessonProgressProvider), isEmpty);
  });

  testWidgets('Sen bul (yerleştirme): yanlış hücre uyarır, doğrusu çözer', (
    tester,
  ) async {
    final c = await _pumpApp(tester);
    final lesson = _lesson(Technique.hiddenSingleBox);
    await _openLesson(tester, lesson);
    final ex = lesson.example();
    final step = ex.step;
    final wrong = List.generate(
      81,
      (i) => i,
    ).firstWhere((i) => ex.grid.values[i] == 0 && i != step.cell);

    await _tapCell(tester, wrong);
    await _tapDigit(tester, step.digit!);
    expect(find.textContaining('Bu hücre değil'), findsOneWidget);

    await _tapCell(tester, step.cell!);
    await _tapDigit(tester, step.digit!);
    expect(find.textContaining('Doğru!'), findsOneWidget);
    expect(_stage(tester), 3);
    expect(c.read(lessonProgressProvider), {Technique.hiddenSingleBox});
  });

  testWidgets('Sen bul (eleme): işaretle, Kontrol et', (tester) async {
    final c = await _pumpApp(tester);
    final lesson = _lesson(Technique.pointing);
    await _openLesson(tester, lesson);
    final ex = lesson.example();
    final target = eliminationCells(ex.step);
    final extra = List.generate(
      81,
      (i) => i,
    ).firstWhere((i) => ex.grid.values[i] == 0 && !target.contains(i));

    await _tapCell(tester, extra);
    await _tapButton(tester, 'Kontrol et');
    expect(find.textContaining('silinecek aday yok'), findsOneWidget);

    await _tapCell(tester, extra); // işareti kaldır
    for (final i in target) {
      await _tapCell(tester, i);
    }
    await _tapButton(tester, 'Kontrol et');
    expect(find.textContaining('Doğru!'), findsOneWidget);
    expect(c.read(lessonProgressProvider), {Technique.pointing});
  });

  testWidgets('Başka örnek tahtayı değiştirir, aşamayı sıfırlar', (
    tester,
  ) async {
    await _pumpApp(tester);
    final lesson = _lesson(Technique.nakedPair);
    await _openLesson(tester, lesson);
    expect(find.text('Örnek 1/${lesson.boards.length}'), findsOneWidget);
    await _tapButton(tester, 'Adım adım göster');
    expect(_stage(tester), 1);
    await _tapButton(tester, 'Başka örnek');
    expect(find.text('Örnek 2/${lesson.boards.length}'), findsOneWidget);
    expect(_stage(tester), 0);
    final board = tester.widget<TechniqueBoard>(find.byType(TechniqueBoard));
    expect(board.grid.values, lesson.example(1).grid.values);
  });

  for (final (size, scale, name) in [
    (const Size(320, 568), 1.0, 'çok küçük telefon'),
    (const Size(390, 844), 1.5, 'telefon, %150 yazı'),
    (const Size(820, 1180), 1.0, 'tablet'),
  ]) {
    testWidgets('dersler her aşamada taşmadan çizilir: $name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpApp(tester, size: size);
      for (final l in lessons) {
        await _openLesson(tester, l);
        final step = l.example().step;
        // Yerleştirme derslerinde rakam sırası da açılsın.
        if (step.isPlacement) {
          await _tapCell(tester, step.cell!);
          await _settle(tester);
          expect(find.byType(DigitRow), findsOneWidget);
        }
        await _tapButton(tester, 'Adım adım göster');
        await _tapButton(tester, 'Sonraki adım (2/3)');
        await _tapButton(tester, 'Sonraki adım (3/3)');
        expect(tester.takeException(), isNull, reason: l.technique.name);
        Navigator.of(tester.element(find.byType(LessonScreen))).pop();
        await _settle(tester);
      }
    });
  }

  testWidgets('ipucu kartından tekniğin dersine gidilir; süre durur', (
    tester,
  ) async {
    final c = await _pumpApp(tester);
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    await tester.tap(find.text('İpucu (3)'));
    await _settle(tester);

    final hint = c.read(gameControllerProvider)!.pendingHint!;
    final lesson = lessonFor(hint.support) ?? lessonFor(hint.technique);
    expect(lesson, isNotNull, reason: 'kolay günlükte ipucu tekli olmalı');

    await tester.tap(find.byTooltip('Bu teknik hakkında'));
    await _settle(tester);
    expect(find.byType(LessonScreen), findsOneWidget);
    expect(find.text(lesson!.title), findsOneWidget);
    expect(c.read(gameControllerProvider)!.paused, isTrue);

    Navigator.of(tester.element(find.byType(LessonScreen))).pop();
    await _settle(tester);
    expect(find.byType(LessonScreen), findsNothing);
    final game = c.read(gameControllerProvider)!;
    expect(game.paused, isFalse);
    expect(game.pendingHint, isNotNull, reason: 'ipucu kartı açık kalır');
  });
}
