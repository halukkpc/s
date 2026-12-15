import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/utils/share.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/archive/daily_records.dart';
import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/presentation/game_screen.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

final _today = DateTime(2026, 12, 8);

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  Map<String, Object> values = const {},
  Size size = const Size(390, 844),
  List<String>? shared,
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({'tutorial.seen': true, ...values});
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
        if (shared != null)
          shareTextProvider.overrideWithValue((text, {origin}) async {
            shared.add(text);
          }),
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

void main() {
  group('sabit rakam', () {
    late ProviderContainer c;
    final p = const SamplePuzzleRepository().sample(Difficulty.medium);
    GameController ctrl() => c.read(gameControllerProvider.notifier);
    GameState state() => c.read(gameControllerProvider)!;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      ctrl().start(const GameSession(id: 't', title: 'T', subtitle: ''), p);
    });
    tearDown(() => c.dispose());

    test('dokunulan hücreye sabit rakam yazılır, tekrar dokunmak siler', () {
      final i = p.givens.indexOf(0);
      final d = p.solution[i];
      ctrl()
        ..toggleBrush(d)
        ..tapCell(i);
      expect(state().values[i], d);
      ctrl().tapCell(i);
      expect(state().values[i], 0);
    });

    test('verilen hücreye dokunmak yalnızca seçer', () {
      final i = p.givens.indexWhere((v) => v != 0);
      ctrl()
        ..toggleBrush(1)
        ..tapCell(i);
      expect(state().values[i], p.givens[i]);
      expect(state().selected, i);
    });

    test('rakamın dokuzu da yerleşince sabitleme kalkar', () {
      final d = p.solution[p.givens.indexOf(0)];
      ctrl().toggleBrush(d);
      for (var i = 0; i < 81; i++) {
        if (p.givens[i] == 0 && p.solution[i] == d) ctrl().tapCell(i);
      }
      expect(state().remaining(d), 0);
      expect(state().brush, 0);
    });
  });

  testWidgets('rakama basılı tutmak onu sabitler', (tester) async {
    final c = await _pumpApp(tester);
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final digit = find.bySemanticsLabel(RegExp(r'^7, '));
    await tester.longPress(digit);
    await _settle(tester);
    expect(c.read(gameControllerProvider)!.brush, 7);
    expect(find.text('7 sabit · Sayı modu'), findsOneWidget);
    await tester.longPress(digit);
    await _settle(tester);
    expect(c.read(gameControllerProvider)!.brush, 0);
  });

  testWidgets('ipucu önce nedenini gösterir, "Yaz" rakamı yazar', (
    tester,
  ) async {
    final c = await _pumpApp(tester);
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    await tester.tap(find.text('İpucu (3)'));
    await _settle(tester);

    final pending = c.read(gameControllerProvider)!.pendingHint!;
    expect(find.text(pending.reason), findsOneWidget);
    expect(c.read(gameControllerProvider)!.values[pending.cell], 0);

    await tester.tap(find.text('Yaz'));
    await _settle(tester);
    final game = c.read(gameControllerProvider)!;
    expect(game.values[pending.cell], pending.digit);
    expect(game.pendingHint, isNull);
    expect(find.text('İpucu (2)'), findsOneWidget);
  });

  testWidgets('hücre etiketi konumu, notları ve ipucunu okur', (tester) async {
    final handle = tester.ensureSemantics();
    final c = await _pumpApp(tester);
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final p = c.read(gameControllerProvider)!.puzzle;
    final i = p.givens.indexOf(0);
    c.read(gameControllerProvider.notifier)
      ..select(i)
      ..toggleNotes()
      ..input(2)
      ..input(7);
    await _settle(tester);
    final r = i ~/ 9 + 1, col = i % 9 + 1;
    expect(
      find.bySemanticsLabel(
        RegExp('^Satır $r, sütun $col, kutu \\d. Boş, notlar: 2, 7\$'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('bitişte sonuç paylaşılır', (tester) async {
    final shared = <String>[];
    final c = await _pumpApp(tester, shared: shared);
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final ctrl = c.read(gameControllerProvider.notifier);
    final p = c.read(gameControllerProvider)!.puzzle;
    for (var i = 0; i < 81; i++) {
      if (p.givens[i] == 0) {
        ctrl
          ..select(i)
          ..input(p.solution[i]);
      }
    }
    await _settle(tester);
    await tester.tap(find.byTooltip('Sonucu paylaş'));
    await _settle(tester);
    expect(shared, hasLength(1));
    expect(shared.single, startsWith('Sudoku · Günün bulmacası, 8 Aralık\n'));
    expect(shared.single, contains('0 hata'));
  });

  testWidgets('hafta okları ve çözülen günün süresi', (tester) async {
    await _pumpApp(
      tester,
      values: {
        DailyRecordsController.storageKey: jsonEncode({
          TrDate.key(DateTime(2026, 12, 1)): 312,
        }),
      },
    );
    // Bu haftadan ileri gidilemez.
    final next = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_right),
    );
    expect(next.onPressed, isNull);

    await tester.tap(find.byTooltip('Önceki hafta'));
    await _settle(tester);
    // Önceki haftada aynı gün (1 Aralık) seçilir: çözülmüş, süresi görünür.
    expect(find.text('Çözüldü'), findsOneWidget);
    expect(find.textContaining('Süre 05:12'), findsOneWidget);

    // Bu haftaya (8 Aralık, çözülmemiş) dönülür.
    await tester.tap(find.byTooltip('Sonraki hafta'));
    await _settle(tester);
    expect(find.text('Çözüldü'), findsNothing);
    expect(find.textContaining('Süre'), findsNothing);
    expect(find.text('Başla'), findsOneWidget);
  });

  testWidgets('yatay tablette tahta ve tuşlar yan yana', (tester) async {
    await _pumpApp(tester, size: const Size(1280, 800));
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsOneWidget);
    final board = tester.getRect(find.byType(GameScreen).first);
    expect(board.width, 1280); // Sütuna sıkıştırılmadı.
    final pad = tester.getTopLeft(find.text('Sil'));
    final grid = tester.getTopLeft(
      find.bySemanticsLabel(RegExp(r'^Satır 1, sütun 1,')),
    );
    expect(pad.dx, greaterThan(grid.dx + 400));
  });
}
