// Oyun ekranı etkileşimleri: hücre seçimi, vurgu, rakam girişi, not modu,
// silme, geri alma; oyun modlarının farkları ve büyük yazıda taşma.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/game/domain/sudoku.dart';
import 'package:sudoku/features/game/presentation/game_launcher.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

final _today = DateTime(2026, 12, 8);
final _puzzle = const SamplePuzzleRepository().sample(Difficulty.medium);
const _normal = GameSession(id: 't', title: 'Test oyunu', subtitle: 'Orta');
const _zen = GameSession(
  id: 'z',
  title: 'Zen modu',
  subtitle: 'Orta',
  zen: true,
);

/// Uygulamayı açar, [session] ile örnek bulmacayı başlatıp oyun ekranına geçer.
Future<ProviderContainer> _openGame(
  WidgetTester tester, {
  GameSession session = _normal,
  Size size = const Size(390, 844),
  double textScale = 1,
  Map<String, Object> values = const {},
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({'tutorial.seen': true, ...values});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
  final c = ProviderScope.containerOf(tester.element(find.byType(SudokuApp)));
  c.read(gameControllerProvider.notifier).start(session, _puzzle);
  GameLauncher.resume(tester.element(find.byType(Navigator).first));
  await _settle(tester);
  return c;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pump(const Duration(milliseconds: 400));
}

/// Tahtadaki hücre (ekran okuyucu etiketinden bulunur).
Finder _cell(int i) => find.byWidgetPredicate(
  (w) =>
      w is Semantics &&
      (w.properties.label ?? '').startsWith(
        'Satır ${Sudoku.row(i) + 1}, sütun ${Sudoku.col(i) + 1}, ',
      ),
);

String _cellLabel(WidgetTester tester, int i) =>
    tester.widget<Semantics>(_cell(i)).properties.label!;

Color? _cellColor(WidgetTester tester, int i) {
  final box = tester.widget<Container>(
    find.descendant(of: _cell(i), matching: find.byType(Container)).first,
  );
  return (box.decoration as BoxDecoration?)?.color;
}

/// Rakam tuşu ("4", "4, 3 kaldı", "4, tamamlandı" …) ya da "Sil".
Finder _key(String name) => find.byWidgetPredicate((w) {
  if (w is! Semantics) return false;
  final label = w.properties.label ?? '';
  return label == name || label.startsWith('$name, ');
});

bool _enabled(WidgetTester tester, Finder f) =>
    tester.widget<Semantics>(f).properties.enabled ?? true;

/// Üst çubuktaki süre ("00:07" biçimi).
final _clock = RegExp(r'^\d{2}:\d{2}$');

/// Boş hücreler, indeks sırasıyla.
final _empties = [
  for (var i = 0; i < 81; i++)
    if (_puzzle.givens[i] == 0) i,
];

void main() {
  testWidgets(
    'hücreye dokunmak seçer; satır/sütun/kutu ve aynı rakam vurgulanır',
    (tester) async {
      final c = await _openGame(tester);
      final given = _puzzle.givens.indexWhere((v) => v != 0);
      final digit = _puzzle.givens[given];

      await tester.tap(_cell(given));
      await tester.pump();
      expect(c.read(gameControllerProvider)!.selected, given);
      expect(
        tester.widget<Semantics>(_cell(given)).properties.selected,
        isTrue,
      );
      expect(_cellColor(tester, given), AppColors.selected);

      for (var i = 0; i < 81; i++) {
        if (i == given) continue;
        final expected = _puzzle.givens[i] == digit
            ? AppColors.sameDigit
            : Sudoku.isPeer(i, given)
            ? AppColors.highlight
            : AppColors.cell;
        expect(_cellColor(tester, i), expected, reason: 'hücre $i');
      }

      // Başka hücre seçilince eski seçim kalkar.
      await tester.tap(_cell(_empties.last));
      await tester.pump();
      expect(
        tester.widget<Semantics>(_cell(given)).properties.selected,
        isFalse,
      );
      expect(_cellColor(tester, _empties.last), AppColors.selected);
    },
  );

  testWidgets('aynı rakam vurgusu ayardan kapatılabilir', (tester) async {
    await _openGame(tester, values: {'settings.highlightSameDigits': false});
    final given = _puzzle.givens.indexWhere((v) => v != 0);
    await tester.tap(_cell(given));
    await tester.pump();
    final same = [
      for (var i = 0; i < 81; i++)
        if (i != given && _puzzle.givens[i] == _puzzle.givens[given]) i,
    ];
    for (final i in same) {
      expect(_cellColor(tester, i), isNot(AppColors.sameDigit));
    }
  });

  testWidgets(
    'tuşla rakam girişi, kalan sayısı ve yanlış girişin işaretlenmesi',
    (tester) async {
      final c = await _openGame(tester);
      final cell = _empties.first;
      final d = _puzzle.solution[cell];
      final left = c.read(gameControllerProvider)!.remaining(d);

      await tester.tap(_cell(cell));
      await tester.pump();
      final wrong = d % 9 + 1;
      await tester.tap(_key('$wrong'));
      await tester.pump();
      expect(_cellLabel(tester, cell), endsWith('. $wrong, yanlış'));
      expect(c.read(gameControllerProvider)!.mistakes, 1);

      await tester.tap(_key('$d'));
      await tester.pump();
      expect(_cellLabel(tester, cell), endsWith('. $d'));
      expect(
        tester.widget<Semantics>(_key('$d')).properties.label,
        left - 1 == 0 ? '$d, tamamlandı' : '$d, ${left - 1} kaldı',
      );
    },
  );

  testWidgets('not modu: notlar eklenir/çıkarılır, rakam yazılmaz', (
    tester,
  ) async {
    final c = await _openGame(tester);
    final cell = _empties.first;
    await tester.tap(_cell(cell));
    await tester.tap(find.text('Not kapalı'));
    await tester.pump();
    expect(find.text('Not açık'), findsOneWidget);

    for (final d in ['7', '2', '5', '7']) {
      await tester.tap(_key(d));
      await tester.pump();
    }
    expect(_cellLabel(tester, cell), endsWith('Boş, notlar: 2, 5'));
    expect(c.read(gameControllerProvider)!.values[cell], 0);

    await tester.tap(find.text('Not açık'));
    await tester.pump();
    expect(find.text('Not kapalı'), findsOneWidget);
  });

  testWidgets('Sil ve Geri al: rakam ve notlar ekranda da birebir döner', (
    tester,
  ) async {
    await _openGame(tester);
    final cell = _empties.first;
    final d = _puzzle.solution[cell];
    final undo = find
        .ancestor(of: find.text('Geri al'), matching: find.byType(Semantics))
        .first;
    expect(_enabled(tester, undo), isFalse, reason: 'geçmiş boşken kapalı');

    await tester.tap(_cell(cell));
    await tester.tap(find.text('Not kapalı'));
    await tester.pump();
    await tester.tap(_key('3'));
    await tester.tap(_key('8'));
    await tester.tap(find.text('Not açık'));
    await tester.pump();
    await tester.tap(_key('$d'));
    await tester.pump();
    expect(_cellLabel(tester, cell), endsWith('. $d'));
    expect(_enabled(tester, undo), isTrue);

    await tester.tap(_key('Sil'));
    await tester.pump();
    expect(_cellLabel(tester, cell), endsWith('. Boş'));

    await tester.tap(find.text('Geri al'));
    await tester.pump();
    expect(_cellLabel(tester, cell), endsWith('. $d'));
    await tester.tap(find.text('Geri al'));
    await tester.pump();
    expect(_cellLabel(tester, cell), endsWith('Boş, notlar: 3, 8'));
  });

  testWidgets('verilen hücrede tuşlar ve Sil etkisizdir', (tester) async {
    final c = await _openGame(tester);
    final given = _puzzle.givens.indexWhere((v) => v != 0);
    await tester.tap(_cell(given));
    await tester.tap(_key('${_puzzle.givens[given] % 9 + 1}'));
    await tester.tap(_key('Sil'));
    await tester.pump();
    expect(
      c.read(gameControllerProvider)!.values[given],
      _puzzle.givens[given],
    );
    expect(c.read(gameControllerProvider)!.canUndo, isFalse);
  });

  group('oyun modları', () {
    testWidgets('normal oyun: süre, kalan sayıları ve duraklatma var', (
      tester,
    ) async {
      final c = await _openGame(tester, values: {'settings.showTimer': true});
      // Tuşlarda kalan sayı parantez içinde: "(5)"; "kaldı" yazmaz.
      expect(find.textContaining(RegExp(r'^\(\d\)$')), findsWidgets);
      expect(find.textContaining('kaldı'), findsNothing);
      expect(find.byTooltip('Duraklat'), findsOneWidget);
      expect(find.textContaining(_clock), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      expect(c.read(gameControllerProvider)!.elapsedSeconds, greaterThan(0));

      await tester.tap(find.byTooltip('Duraklat'));
      await tester.pump();
      expect(find.text('Duraklatıldı'), findsOneWidget);
      expect(_enabled(tester, _key('Sil')), isFalse);
      final paused = c.read(gameControllerProvider)!.elapsedSeconds;
      await tester.pump(const Duration(seconds: 3));
      expect(c.read(gameControllerProvider)!.elapsedSeconds, paused);

      await tester.tap(find.text('Devam et'));
      await tester.pump();
      expect(find.text('Duraklatıldı'), findsNothing);
      expect(_enabled(tester, _key('Sil')), isTrue);
    });

    testWidgets('Zen: süre, kalan sayıları, duraklatma ve anlık hata yok', (
      tester,
    ) async {
      final c = await _openGame(
        tester,
        session: _zen,
        values: {'settings.showTimer': true},
      );
      expect(find.textContaining(RegExp(r'^\(\d\)$')), findsNothing);
      expect(find.byTooltip('Duraklat'), findsNothing);
      expect(find.textContaining(_clock), findsNothing);

      final cell = _empties.first;
      final wrong = _puzzle.solution[cell] % 9 + 1;
      await tester.tap(_cell(cell));
      await tester.tap(_key('$wrong'));
      await tester.pump(const Duration(seconds: 2));
      expect(_cellLabel(tester, cell), endsWith('. $wrong'));
      expect(c.read(gameControllerProvider)!.elapsedSeconds, 0);
      // Tüm tuşlar açık kalır (kalan sayısı doğruluğu ele verirdi).
      for (var d = 1; d <= 9; d++) {
        expect(_enabled(tester, _key('$d')), isTrue);
      }
    });

    testWidgets(
      '"Hataları göster" kapalıysa normal oyunda da hata işaretlenmez',
      (tester) async {
        await _openGame(tester, values: {'settings.showErrors': false});
        final cell = _empties.first;
        final wrong = _puzzle.solution[cell] % 9 + 1;
        await tester.tap(_cell(cell));
        await tester.tap(_key('$wrong'));
        await tester.pump();
        expect(_cellLabel(tester, cell), endsWith('. $wrong'));
      },
    );
  });

  group('taşma yok: dolu notlar, ipucu paneli ve duraklatma', () {
    const cases = [
      (Size(320, 568), 1.0, _normal, 'çok küçük telefon'),
      (Size(360, 740), 2.0, _normal, 'küçük telefon, %200 yazı'),
      (Size(360, 740), 2.0, _zen, 'Zen, %200 yazı'),
      (Size(390, 844), 1.5, _normal, 'telefon, %150 yazı'),
      (Size(1180, 820), 2.0, _normal, 'yatay tablet, %200 yazı'),
    ];
    for (final (size, scale, session, name) in cases) {
      testWidgets(name, (tester) async {
        final c = await _openGame(
          tester,
          session: session,
          size: size,
          textScale: scale,
          values: {'settings.showTimer': true},
        );
        final ctrl = c.read(gameControllerProvider.notifier)..toggleNotes();
        // Her boş hücreye dokuz not.
        for (final i in _empties) {
          ctrl.select(i);
          for (var d = 1; d <= 9; d++) {
            ctrl.input(d);
          }
        }
        ctrl
          ..toggleNotes()
          ..select(_empties.first)
          ..input(_puzzle.solution[_empties.first] % 9 + 1)
          ..hint();
        await _settle(tester);
        if (!session.zen) {
          ctrl
            ..dismissHint()
            ..pause();
          await _settle(tester);
        }
        // Taşma olursa Flutter hata fırlatır ve test başarısız olur.
        expect(tester.takeException(), isNull);
      });
    }
  });
}
