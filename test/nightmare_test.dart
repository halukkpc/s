// Kâbus seviyesi: 3 yanlış hakkı; hak dolunca oyun kaybedilir. Kaybedince
// aynı bulmaca baştan denenebilir ya da yeni bulmaca açılır. Kâbus'ta Zen yok.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/application/game_storage.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/presentation/game_launcher.dart';
import 'package:sudoku/features/home/home_screen.dart';
import 'package:sudoku/features/settings/settings_controller.dart';
import 'package:sudoku/features/stats/game_history.dart';

final _nightmare = const SamplePuzzleRepository().sample(Difficulty.nightmare);
final _empties = [
  for (var i = 0; i < 81; i++)
    if (_nightmare.givens[i] == 0) i,
];
const _session = GameSession(id: 'k', title: 'Yeni oyun', subtitle: 'Kâbus');

/// [cell] için yanlış bir rakam.
int _wrong(int cell) => _nightmare.solution[cell] % 9 + 1;

void main() {
  group('denetleyici', () {
    late SharedPreferences prefs;
    late ProviderContainer c;
    GameController ctrl() => c.read(gameControllerProvider.notifier);
    GameState state() => c.read(gameControllerProvider)!;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      ctrl().start(_session, _nightmare);
    });
    tearDown(() => c.dispose());

    void mistake(int k) => ctrl()
      ..select(_empties[k])
      ..input(_wrong(_empties[k]));

    test(
      'Kâbus\'ta 3 yanlış hakkı var; diğer seviyelerde ve Zen\'de sınır yok',
      () {
        expect(state().mistakeLimit, 3);
        for (final d in Difficulty.values.where(
          (d) => d != Difficulty.nightmare,
        )) {
          final s = GameState.initial(
            _session,
            const SamplePuzzleRepository().sample(d),
          );
          expect(s.mistakeLimit, isNull, reason: d.name);
        }
        final zen = GameState.initial(
          const GameSession(id: 'z', title: 'Zen', subtitle: '', zen: true),
          _nightmare,
        );
        expect(zen.mistakeLimit, isNull);
      },
    );

    test('2 yanlışta oyun sürer, 3. yanlışta kaybedilir', () {
      mistake(0);
      mistake(1);
      expect(state().lost, isFalse);
      expect(state().mistakes, 2);
      mistake(2);
      expect(state().lost, isTrue);
      expect(state().over, isTrue);
      expect(state().completed, isFalse);
    });

    test('doğru girişler, notlar ve ipuçları hak harcamaz', () {
      ctrl()
        ..select(_empties[0])
        ..input(_nightmare.solution[_empties[0]])
        ..select(_empties[1])
        ..toggleNotes()
        ..input(_wrong(_empties[1]))
        ..toggleNotes()
        ..select(_empties[2])
        ..hint()
        ..revealHint();
      mistake(3);
      mistake(4);
      expect(state().mistakes, 2);
      expect(state().lost, isFalse);
    });

    test('geri almak harcanan hakkı geri vermez', () {
      mistake(0);
      ctrl().undo();
      mistake(1);
      ctrl().undo();
      expect(state().mistakes, 2);
      mistake(2);
      expect(state().lost, isTrue);
    });

    test('kaybedilen oyunda hamle, ipucu, geri al ve duraklatma çalışmaz', () {
      for (var k = 0; k < 3; k++) {
        mistake(k);
      }
      final before = state();
      ctrl()
        ..select(_empties[5])
        ..input(_nightmare.solution[_empties[5]])
        ..erase()
        ..undo()
        ..hint()
        ..pause();
      final after = state();
      expect(after.values, before.values);
      expect(after.hintsLeft, before.hintsLeft);
      expect(after.paused, isFalse);
      expect(after.history.length, before.history.length);
    });

    test('kaybedince kayıt silinir ve istatistiğe eklenmez', () {
      mistake(0);
      expect(prefs.getString(GameStorage.key), isNotNull);
      mistake(1);
      mistake(2);
      expect(prefs.getString(GameStorage.key), isNull);
      expect(c.read(gameHistoryProvider), isEmpty);
    });

    test('baştan dene: aynı bulmaca, temiz tahta, haklar yenilenir', () {
      ctrl()
        ..select(_empties[0])
        ..input(_nightmare.solution[_empties[0]]);
      for (var k = 1; k <= 3; k++) {
        mistake(k);
      }
      final lostSession = state().session;
      ctrl().restart();
      final s = state();
      expect(s.puzzle.id, _nightmare.id);
      expect(s.values, _nightmare.givens);
      expect(s.mistakes, 0);
      expect(s.lost, isFalse);
      expect(s.history, isEmpty);
      expect(s.hintsLeft, GameState.maxHints);
      expect(s.elapsedSeconds, 0);
      expect(identical(s.session, lostSession), isFalse, reason: 'yeni oyun');
      expect(s.session.id, lostSession.id);
      mistake(0);
      expect(state().mistakes, 1, reason: 'yeniden oynanabilir');
    });

    test('kaybedilmiş oyunun kaydı (olsa bile) geri yüklenmez', () {
      mistake(0);
      mistake(1);
      final saved = prefs.getString(GameStorage.key)!;
      expect(GameStorage.decode(saved)?.mistakes, 2);
      final lost = saved.replaceFirst('"mistakes":2', '"mistakes":3');
      expect(GameStorage.decode(lost), isNull);
    });
  });

  group('ekran', () {
    Future<ProviderContainer> pumpApp(WidgetTester tester) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({'tutorial.seen': true});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            puzzleRepositoryProvider.overrideWithValue(
              const SamplePuzzleRepository(),
            ),
            sharedPreferencesProvider.overrideWithValue(prefs),
            todayProvider.overrideWithValue(DateTime(2026, 12, 8)),
          ],
          child: const SudokuApp(),
        ),
      );
      await settle(tester);
      return ProviderScope.containerOf(tester.element(find.byType(SudokuApp)));
    }

    Future<ProviderContainer> openNightmare(WidgetTester tester) async {
      final c = await pumpApp(tester);
      c.read(gameControllerProvider.notifier).start(_session, _nightmare);
      GameLauncher.resume(tester.element(find.byType(Navigator).first));
      await settle(tester);
      return c;
    }

    Finder meter() => find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          (w.properties.label ?? '').startsWith('Yanlış hakkı: '),
    );
    String meterLabel(WidgetTester t) =>
        t.widget<Semantics>(meter()).properties.label!;

    void loseGame(ProviderContainer c) {
      final ctrl = c.read(gameControllerProvider.notifier);
      for (var k = 0; k < 3; k++) {
        ctrl
          ..select(_empties[k])
          ..input(_wrong(_empties[k]));
      }
    }

    testWidgets('kalan hak göstergesi her yanlışta azalır', (tester) async {
      final c = await openNightmare(tester);
      expect(meterLabel(tester), 'Yanlış hakkı: 3 / 3 kaldı');
      c.read(gameControllerProvider.notifier)
        ..select(_empties[0])
        ..input(_wrong(_empties[0]));
      await tester.pump();
      expect(meterLabel(tester), 'Yanlış hakkı: 2 / 3 kaldı');
    });

    testWidgets('Kâbus dışındaki oyunlarda hak göstergesi yok', (tester) async {
      final c = await pumpApp(tester);
      c
          .read(gameControllerProvider.notifier)
          .start(
            _session,
            const SamplePuzzleRepository().sample(Difficulty.expert),
          );
      GameLauncher.resume(tester.element(find.byType(Navigator).first));
      await settle(tester);
      expect(meter(), findsNothing);
    });

    testWidgets(
      'hak dolunca pencere açılır; "Baştan dene" aynı bulmacayı sıfırlar',
      (tester) async {
        final c = await openNightmare(tester);
        loseGame(c);
        await settle(tester);
        expect(find.text('Hakların bitti'), findsOneWidget);

        await tester.tap(find.text('Baştan dene'));
        await settle(tester);
        expect(find.text('Hakların bitti'), findsNothing);
        final s = c.read(gameControllerProvider)!;
        expect(s.values, _nightmare.givens);
        expect(s.lost, isFalse);
        expect(meterLabel(tester), 'Yanlış hakkı: 3 / 3 kaldı');
      },
    );

    testWidgets(
      '"Yeni bulmaca" yeni Kâbus oyunu, "Ana sayfa" ana ekrana döner',
      (tester) async {
        final c = await openNightmare(tester);
        final firstSession = c.read(gameControllerProvider)!.session;
        loseGame(c);
        await settle(tester);
        await tester.tap(find.text('Yeni bulmaca'));
        await settle(tester);
        final s = c.read(gameControllerProvider)!;
        expect(s.session.id, isNot(firstSession.id));
        expect(s.puzzle.difficulty, Difficulty.nightmare);
        expect(s.session.zen, isFalse);
        expect(s.lost, isFalse);

        loseGame(c);
        await settle(tester);
        await tester.tap(find.text('Ana sayfa'));
        await settle(tester);
        expect(find.text('Başla'), findsOneWidget);
        // Kaybedilen oyun "yarım oyun" sayılmaz: yeni oyun onay istemez.
        await tester.tap(find.text('Yeni oyun'));
        await settle(tester);
        expect(find.text('Yarım oyun silinsin mi?'), findsNothing);
      },
    );

    testWidgets('Zen açıkken Kâbus seçilemez; Zen kapalıyken hak notu yazar', (
      tester,
    ) async {
      final c = await pumpApp(tester);
      await tester.tap(find.text('Yeni oyun'));
      await settle(tester);
      expect(find.text('3 yanlış hakkın var'), findsOneWidget);

      await tester.tap(find.text('Zen modu'));
      await settle(tester);
      expect(find.text('Zen modunda oynanamaz'), findsOneWidget);
      await tester.tap(find.text('Kâbus'));
      await settle(tester);
      expect(c.read(gameControllerProvider), isNull, reason: 'oyun açılmamalı');
      expect(find.text('Zen modunda oynanamaz'), findsOneWidget);
    });

    testWidgets('Kâbus Zen ile başlatılmak istense de Zen\'siz açılır', (
      tester,
    ) async {
      final c = await pumpApp(tester);
      // Consumer widget'ların elementi aynı zamanda bir WidgetRef'tir.
      final home = tester.element(find.byType(HomeScreen));
      await GameLauncher.startNew(
        home,
        home as WidgetRef,
        Difficulty.nightmare,
        zen: true,
      );
      await settle(tester);
      final s = c.read(gameControllerProvider)!;
      expect(s.session.zen, isFalse);
      expect(s.mistakeLimit, 3);
    });
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pump(const Duration(milliseconds: 400));
}
