import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/archive/daily_records.dart';
import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/stats/game_history.dart';
import 'package:sudoku/features/stats/stats_data.dart';

final _today = DateTime(2026, 12, 8);

FinishedGame _game(
  int daysAgo, {
  Difficulty difficulty = Difficulty.easy,
  int seconds = 300,
  int mistakes = 0,
  bool zen = false,
}) => FinishedGame(
  date: DateTime(_today.year, _today.month, _today.day - daysAgo),
  difficulty: difficulty,
  seconds: seconds,
  mistakes: mistakes,
  zen: zen,
);

Map<String, int> _solvedDays(List<int> daysAgo) => {
  for (final d in daysAgo)
    TrDate.key(DateTime(_today.year, _today.month, _today.day - d)): 300,
};

Future<ProviderContainer> _container() async {
  final prefs = await SharedPreferences.getInstance();
  return ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      todayProvider.overrideWithValue(_today),
    ],
  );
}

void main() {
  group('istatistik hesabı', () {
    test('veri yokken her şey boş', () {
      final s = computeStats(games: const [], records: const {}, today: _today);
      expect(s.solved, 0);
      expect(s.streak, 0);
      expect(s.longestStreak, 0);
      expect(s.flawlessPercent, isNull);
      expect(s.lastSevenDaysMinutes, everyElement(isNull));
    });

    test('seriler: bugün çözülmediyse dünden geriye sayılır', () {
      final records = _solvedDays([1, 2, 3, 5, 6, 7, 8, 9]);
      final s = computeStats(games: const [], records: records, today: _today);
      expect(s.streak, 3);
      expect(s.longestStreak, 5);
    });

    test('hatasız yüzdesi, seviye süreleri ve son 7 gün', () {
      final s = computeStats(
        games: [
          _game(0, seconds: 120),
          _game(0, seconds: 61, mistakes: 2),
          _game(2, difficulty: Difficulty.hard, seconds: 600),
          _game(1, zen: true, seconds: 999), // Zen sürelere katılmaz.
        ],
        records: const {},
        today: _today,
      );
      expect(s.solved, 4);
      expect(s.flawlessPercent, 67);
      expect(s.levels[Difficulty.easy]!.solved, 3);
      expect(s.levels[Difficulty.easy]!.bestSeconds, 61);
      expect(s.levels[Difficulty.easy]!.averageSeconds, 91);
      expect(s.levels[Difficulty.hard]!.bestSeconds, 600);
      expect(s.lastSevenDaysMinutes, [null, null, null, null, 10, null, 4]);
    });
  });

  group('kalıcılık', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('bitirilen günlük bulmaca kaydedilir ve yeniden yüklenir', () async {
      final first = await _container();
      final puzzle = await first.read(puzzleRepositoryProvider).daily(_today);
      final ctrl = first.read(gameControllerProvider.notifier)
        ..start(
          GameSession(id: 'd', title: '', subtitle: '', dailyDate: _today),
          puzzle,
        );
      for (var i = 0; i < 81; i++) {
        if (puzzle.givens[i] == 0) {
          ctrl
            ..select(i)
            ..input(puzzle.solution[i]);
        }
      }
      expect(first.read(gameControllerProvider)!.completed, isTrue);
      first.dispose();

      // Yeni bir kapsayıcı, uygulamanın yeniden açılması gibi.
      final second = await _container();
      addTearDown(second.dispose);
      expect(second.read(dailyRecordsProvider), contains(TrDate.key(_today)));
      expect(second.read(gameHistoryProvider), hasLength(1));
      expect(second.read(statsProvider).streak, 1);
    });

    test('bozuk kayıtlar uygulamayı çökertmez', () async {
      SharedPreferences.setMockInitialValues({
        DailyRecordsController.storageKey: 'bozuk',
        GameHistoryController.storageKey: ['{}', 'x'],
      });
      final c = await _container();
      addTearDown(c.dispose);
      expect(c.read(dailyRecordsProvider), isEmpty);
      expect(c.read(gameHistoryProvider), isEmpty);
    });

    test('çözülmüş günlük tekrar oynanınca istatistiğe eklenmez', () async {
      final c = await _container();
      addTearDown(c.dispose);
      final puzzle = await c.read(puzzleRepositoryProvider).daily(_today);
      final ctrl = c.read(gameControllerProvider.notifier);
      for (var round = 0; round < 2; round++) {
        ctrl.start(
          GameSession(id: 'd', title: '', subtitle: '', dailyDate: _today),
          puzzle,
        );
        for (var i = 0; i < 81; i++) {
          if (puzzle.givens[i] == 0) {
            ctrl
              ..select(i)
              ..input(puzzle.solution[i]);
          }
        }
      }
      expect(c.read(gameHistoryProvider), hasLength(1));
      expect(c.read(statsProvider).solved, 1);
    });

    test('beklenmedik biçimdeki kayıtlar atlanır', () async {
      for (final raw in [
        '[]',
        '"x"',
        '{"2026-12-07": "x", "bozuk": 3, "2026-12-06": 300}',
      ]) {
        SharedPreferences.setMockInitialValues({
          DailyRecordsController.storageKey: raw,
        });
        final c = await _container();
        addTearDown(c.dispose);
        final records = c.read(dailyRecordsProvider);
        expect(records.keys, everyElement('2026-12-06'), reason: raw);
        expect(longestStreak(records), records.length, reason: raw);
      }
    });
  });

  testWidgets('Verileri sıfırla onaydan sonra kayıtları siler', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({
      'tutorial.seen': true,
      'settings.showTimer': true,
      DailyRecordsController.storageKey: '{"2026-12-07": 300}',
      GameHistoryController.storageKey: [
        '{"date":"2026-12-07T00:00:00.000","difficulty":"easy",'
            '"seconds":300,"mistakes":0,"zen":false}',
      ],
    });
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pumpAndSettle();
    }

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
    await settle();
    await tester.tap(find.text('Ayarlar').last);
    await settle();
    await tester.tap(find.text('Veriler'));
    await settle();
    await tester.ensureVisible(find.text('Verileri sıfırla'));
    await settle();

    // Vazgeç: hiçbir şey silinmez.
    await tester.tap(find.text('Verileri sıfırla'));
    await settle();
    await tester.tap(find.text('Vazgeç'));
    await settle();
    expect(prefs.getString(DailyRecordsController.storageKey), isNotNull);

    // Sil: kayıtlar gider, ayarlar kalır.
    await tester.tap(find.text('Verileri sıfırla'));
    await settle();
    await tester.tap(find.text('Sil'));
    await settle();
    expect(prefs.getString(DailyRecordsController.storageKey), isNull);
    expect(prefs.getStringList(GameHistoryController.storageKey), isNull);
    expect(prefs.getBool('settings.showTimer'), isTrue);
    expect(find.text('Veriler silindi'), findsOneWidget);
  });
}
