import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/presentation/game_screen.dart';
import 'package:sudoku/features/reminder/reminder_service.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

final _today = DateTime(2026, 12, 8);

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, [
  Map<String, Object> values = const {},
]) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({'tutorial.seen': true, ...values});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(390, 844);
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

/// Platform kanalına giden titreşim isteklerini toplar.
List<String> _recordHaptics(WidgetTester tester) {
  final log = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        log.add((call.arguments as String).split('.').last);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return log;
}

void main() {
  testWidgets('titreşim: giriş hafif, hata orta, bitiş güçlü', (tester) async {
    final container = await _pumpApp(tester);
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final log = _recordHaptics(tester);

    final ctrl = container.read(gameControllerProvider.notifier);
    final puzzle = container.read(gameControllerProvider)!.puzzle;
    final empty = [
      for (var i = 0; i < 81; i++)
        if (puzzle.givens[i] == 0) i,
    ];

    // Yanlış rakam: hata titreşimi.
    final wrong = puzzle.solution[empty.first] % 9 + 1;
    ctrl
      ..select(empty.first)
      ..input(wrong);
    await tester.pump();
    expect(log.last, 'mediumImpact');
    ctrl.erase();
    await tester.pump();

    // Doğru rakamlar: hafif titreşim; sonuncusu bitiş.
    for (final i in empty) {
      ctrl
        ..select(i)
        ..input(puzzle.solution[i]);
      await tester.pump();
      if (i != empty.last) expect(log.last, 'selectionClick');
    }
    expect(log.last, 'heavyImpact');

    // Bitiş penceresi animasyonlu rozetle açılır.
    await _settle(tester);
    expect(find.text('Tebrikler!'), findsOneWidget);
  });

  testWidgets('titreşim kapalıysa hiç titreşmez', (tester) async {
    final container = await _pumpApp(tester, {'settings.haptics': false});
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final log = _recordHaptics(tester);

    final ctrl = container.read(gameControllerProvider.notifier);
    final puzzle = container.read(gameControllerProvider)!.puzzle;
    final i = puzzle.givens.indexOf(0);
    ctrl
      ..select(i)
      ..input(puzzle.solution[i] % 9 + 1);
    await tester.pump();
    expect(log, isEmpty);
  });

  testWidgets('bildirime dokununca günün bulmacası açılır', (tester) async {
    final container = await _pumpApp(tester);
    // Kullanıcı başka bir sekmede ve bir alt sayfadayken.
    await tester.tap(find.text('Ayarlar').last);
    await _settle(tester);
    await tester.tap(find.text('Görünüm'));
    await _settle(tester);

    container.read(openDailyRequestProvider.notifier).request();
    await _settle(tester);

    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('Günün bulmacası'), findsOneWidget);
    expect(container.read(openDailyRequestProvider), isFalse);

    // Geri dönünce Oyna sekmesi açık.
    await tester.tap(find.byTooltip('Geri'));
    await _settle(tester);
    expect(find.text('Başla'), findsNothing); // Yarım oyun: "Devam et".
    expect(find.text('Devam et'), findsOneWidget);
  });

  testWidgets(
    'bitiş penceresi açıkken bildirime dokunmak yeni oyunu kapatmaz',
    (tester) async {
      final container = await _pumpApp(tester);
      await tester.tap(find.text('Başla'));
      await _settle(tester);

      final ctrl = container.read(gameControllerProvider.notifier);
      final puzzle = container.read(gameControllerProvider)!.puzzle;
      for (var i = 0; i < 81; i++) {
        if (puzzle.givens[i] == 0) {
          ctrl
            ..select(i)
            ..input(puzzle.solution[i]);
        }
      }
      await _settle(tester);
      expect(find.text('Tebrikler!'), findsOneWidget);

      container.read(openDailyRequestProvider.notifier).request();
      await _settle(tester);

      expect(find.text('Tebrikler!'), findsNothing);
      expect(find.byType(GameScreen), findsOneWidget);
      expect(container.read(gameControllerProvider)!.completed, isFalse);
    },
  );
}
