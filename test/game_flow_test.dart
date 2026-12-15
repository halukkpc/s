import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/archive/daily_records.dart';
import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/application/game_storage.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/presentation/game_screen.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/stats/game_history.dart';

final _today = DateTime(2026, 12, 8);
final _puzzle = const SamplePuzzleRepository().sample(Difficulty.medium);
const _session = GameSession(id: 't', title: 'Test', subtitle: 'Orta');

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

void _solve(ProviderContainer c) {
  final ctrl = c.read(gameControllerProvider.notifier);
  final puzzle = c.read(gameControllerProvider)!.puzzle;
  for (var i = 0; i < 81; i++) {
    if (puzzle.givens[i] == 0) {
      ctrl
        ..select(i)
        ..input(puzzle.solution[i]);
    }
  }
}

void main() {
  group('oyun kaydı', () {
    test('kodlanıp aynen geri okunur, duraklatılmış gelir', () {
      final s = GameState.initial(
        GameSession(
          id: 'daily-x',
          title: 'Günün bulmacası',
          subtitle: 'Orta · 8 Aralık',
          dailyDate: _today,
        ),
        _puzzle,
      ).copyWith(selected: 2, elapsedSeconds: 75, mistakes: 1, hintsLeft: 2);
      final back = GameStorage.decode(GameStorage.encode(s))!;
      expect(back.session.id, 'daily-x');
      expect(back.session.dailyDate, _today);
      expect(back.puzzle.givens, _puzzle.givens);
      expect(back.puzzle.solution, _puzzle.solution);
      expect(back.values, s.values);
      expect(back.selected, 2);
      expect(back.elapsedSeconds, 75);
      expect(back.mistakes, 1);
      expect(back.hintsLeft, 2);
      expect(back.paused, isTrue);
    });

    test('bozuk veride null döner', () {
      for (final raw in [
        'çöp',
        '{}',
        '[]',
        jsonEncode({'v': 1}),
        GameStorage.encode(GameState.initial(_session, _puzzle))
            .replaceFirst('"values":"', '"values":"9'),
      ]) {
        expect(GameStorage.decode(raw), isNull, reason: raw);
      }
    });

    test('uygulama yeniden açılınca yarım oyun geri gelir', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      ProviderContainer open() => ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );

      final first = open();
      first.read(gameControllerProvider.notifier)
        ..start(_session, _puzzle)
        ..select(2)
        ..input(4);
      first.dispose();

      final second = open();
      addTearDown(second.dispose);
      final restored = second.read(gameControllerProvider)!;
      expect(restored.session.id, 't');
      expect(restored.values[2], 4);
      expect(restored.paused, isTrue);

      // Bitince kayıt silinir.
      second.read(gameControllerProvider.notifier).resume();
      _solve(second);
      expect(prefs.getString(GameStorage.key), isNull);
    });

    test('bozuk kayıt uygulamayı çökertmez ve silinir', () async {
      SharedPreferences.setMockInitialValues({GameStorage.key: '{bozuk'});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c.dispose);
      expect(c.read(gameControllerProvider), isNull);
      expect(prefs.getString(GameStorage.key), isNull);
    });
  });

  testWidgets('yarım günlük ve yarım "Yeni oyun" birbirinin yerine geçmez', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    GameState open() => container.read(gameControllerProvider)!;
    void enter(GameState g) {
      final cell = g.puzzle.givens.indexOf(0);
      container.read(gameControllerProvider.notifier)
        ..select(cell)
        ..input(g.puzzle.solution[cell]);
    }

    // Günlüğe başla, bir rakam yaz, çık.
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final daily = open();
    enter(daily);
    final dailyValues = List.of(open().values);
    await tester.tap(find.byTooltip('Geri'));
    await _settle(tester);

    // Yeni oyun: silme onayı yok, günlük kenara alınır.
    await tester.tap(find.text('Yeni oyun'));
    await _settle(tester);
    await tester.tap(find.text('Kolay').last);
    await _settle(tester);
    expect(find.text('Yarım oyun silinsin mi?'), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);
    final free = open();
    expect(free.session.kind, GameKind.free);
    enter(free);
    final freeValues = List.of(open().values);
    await tester.tap(find.byTooltip('Geri'));
    await _settle(tester);

    // Günlük kartı hâlâ "Devam et"; açınca aynı ilerleme gelir.
    await tester.tap(find.text('Devam et'));
    await _settle(tester);
    expect(open().session.id, daily.session.id);
    expect(open().values, dailyValues);
    await tester.tap(find.byTooltip('Geri'));
    await _settle(tester);

    // "Yeni oyun": yarım serbest oyun sorulur, devam edilince o gelir.
    await tester.tap(find.text('Yeni oyun'));
    await _settle(tester);
    expect(find.text('Yarım oyunun var'), findsOneWidget);
    await tester.tap(find.text('Devam et').last);
    await _settle(tester);
    expect(open().session.id, free.session.id);
    expect(open().values, freeValues);
    await tester.tap(find.byTooltip('Geri'));
    await _settle(tester);

    // İkisi de ayrı kayıtlarda.
    final prefs = container.read(sharedPreferencesProvider);
    expect(
      GameStorage.decode(prefs.getString(GameStorage.dailyKey))?.session.id,
      daily.session.id,
    );
    expect(
      GameStorage.decode(prefs.getString(GameStorage.key))?.session.id,
      free.session.id,
    );
  });

  testWidgets('aynı türden başka oyun açılırken silme onayı istenir', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final todayId = container.read(gameControllerProvider)!.session.id;
    await tester.tap(find.byTooltip('Geri'));
    await _settle(tester);

    // Önceki haftanın günü (başka bir günlük): yarım günlük silinsin mi?
    await tester.tap(find.byTooltip('Önceki hafta'));
    await _settle(tester);
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    expect(find.text('Yarım oyun silinsin mi?'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsNothing);
    expect(
      container.read(unfinishedGameProvider(GameKind.daily))?.session.id,
      todayId,
    );

    // Onaylanınca eski günlük silinir, yenisi başlar.
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    await tester.tap(find.text('Başlat'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(container.read(gameControllerProvider)!.session.id, isNot(todayId));
  });

  test('uygulama yeniden açılınca iki yarım oyun da geri gelir', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    ProviderContainer openApp() => ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    final dailySession = GameSession(
      id: 'daily-2026-12-08',
      title: 'Günün bulmacası',
      subtitle: 'Orta',
      dailyDate: _today,
    );

    final first = openApp();
    first.read(gameControllerProvider.notifier)
      ..start(dailySession, _puzzle)
      ..select(2)
      ..input(4)
      ..start(_session, _puzzle) // serbest oyun: günlük kenara
      ..select(3)
      ..input(6);
    first.dispose();

    final second = openApp();
    addTearDown(second.dispose);
    final daily = second.read(unfinishedGameProvider(GameKind.daily))!;
    final free = second.read(unfinishedGameProvider(GameKind.free))!;
    expect(daily.session.id, dailySession.id);
    expect(daily.values[2], 4);
    expect(daily.values[3], 0);
    expect(free.session.id, _session.id);
    expect(free.values[3], 6);
    expect(free.values[2], 0);
  });

  test('eski tek kayıttaki günlük oyun kendi kaydına taşınır', () async {
    final s = GameState.initial(
      GameSession(id: 'daily-x', title: 'G', subtitle: '', dailyDate: _today),
      _puzzle,
    );
    SharedPreferences.setMockInitialValues({
      GameStorage.key: GameStorage.encode(s),
    });
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);
    expect(
      c.read(unfinishedGameProvider(GameKind.daily))?.session.id,
      'daily-x',
    );
    expect(c.read(unfinishedGameProvider(GameKind.free)), isNull);
    expect(prefs.getString(GameStorage.key), isNull);
    expect(prefs.getString(GameStorage.dailyKey), isNotNull);
  });

  testWidgets('bitiş: seri gösterilir, "Yeni oyun" aynı ekranda başlatır', (
    tester,
  ) async {
    final container = await _pumpApp(tester, {
      // Dün çözülmüş: bugünle seri 2 gün olur.
      DailyRecordsController.storageKey: jsonEncode({
        TrDate.key(DateTime(2026, 12, 7)): 300,
      }),
    });
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final difficulty = container
        .read(gameControllerProvider)!
        .puzzle
        .difficulty;

    _solve(container);
    await _settle(tester);
    expect(find.text('Tebrikler!'), findsOneWidget);
    expect(find.text('Seri 2 gün'), findsOneWidget);

    await tester.tap(find.text('Yeni oyun'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsOneWidget);
    final game = container.read(gameControllerProvider)!;
    expect(game.completed, isFalse);
    expect(game.session.dailyDate, isNull);
    expect(game.puzzle.difficulty, difficulty);
  });

  testWidgets('önceki en iyi süre geçilince "Yeni rekor!"', (tester) async {
    final container = await _pumpApp(tester, {
      GameHistoryController.storageKey: [
        jsonEncode(
          FinishedGame(
            date: DateTime(2026, 12, 1),
            difficulty: Difficulty.medium,
            seconds: 9999,
            mistakes: 0,
            zen: false,
          ).toJson(),
        ),
      ],
    });
    container.read(gameControllerProvider.notifier).start(_session, _puzzle);
    await tester.pump();
    // Yarım oyun varken "Yeni oyun" önce devam edilsin mi diye sorar.
    await tester.tap(find.text('Yeni oyun'));
    await _settle(tester);
    expect(find.text('Yarım oyunun var'), findsOneWidget);
    expect(
      find.textContaining('Orta · 00:00 · ${_puzzle.clueCount}/81'),
      findsOneWidget,
    );
    await tester.tap(find.text('Devam et'));
    await _settle(tester);
    _solve(container);
    await _settle(tester);
    expect(find.text('Yeni rekor!'), findsOneWidget);

    await tester.tap(find.text('Ana sayfa'));
    await _settle(tester);
    expect(find.byType(GameScreen), findsNothing);
  });

  testWidgets('yarım oyunda "Yeni oyun": seçilirse silme ayrıca sorulmaz', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    container.read(gameControllerProvider.notifier).start(_session, _puzzle);
    await tester.pump();

    // Pencere dışına dokunmak hiçbir şey yapmaz.
    await tester.tap(find.text('Yeni oyun'));
    await _settle(tester);
    await tester.tapAt(const Offset(10, 10));
    await _settle(tester);
    expect(find.text('Yarım oyunun var'), findsNothing);
    expect(find.byType(GameScreen), findsNothing);
    expect(container.read(gameControllerProvider)!.session.id, 't');

    await tester.tap(find.text('Yeni oyun'));
    await _settle(tester);
    await tester.tap(find.text('Yeni oyun').last);
    await _settle(tester);
    await tester.tap(find.text('Kolay').last);
    await _settle(tester);
    expect(find.text('Yarım oyun silinsin mi?'), findsNothing);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(container.read(gameControllerProvider)!.session.id, isNot('t'));
  });

  testWidgets('ses açıksa girişte tıklama sesi çalar', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemSound.play') calls.add('${call.arguments}');
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final container = await _pumpApp(tester, {'settings.sound': true});
    await tester.tap(find.text('Başla'));
    await _settle(tester);
    final puzzle = container.read(gameControllerProvider)!.puzzle;
    final i = puzzle.givens.indexWhere((v) => v == 0);
    calls.clear(); // Düğme dokunuşlarının kendi sesi sayılmasın.
    container.read(gameControllerProvider.notifier)
      ..select(i)
      ..input(puzzle.solution[i]);
    await _settle(tester);
    expect(calls, ['SystemSoundType.click']);

    container.read(settingsProvider.notifier).setSound(false);
    container.read(gameControllerProvider.notifier).erase();
    await _settle(tester);
    expect(calls, hasLength(1));
  });
}
