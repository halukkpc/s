// Ana ekran: günlük kart (arşiv), Satın al düğmesi ve alt menü.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/core/widgets/app_nav_bar.dart';
import 'package:sudoku/core/widgets/mini_board.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/home/greeting.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

final _now = DateTime(2026, 12, 8, 10);

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  Map<String, Object> values = const {},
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
        todayProvider.overrideWithValue(TrDate.dateOnly(_now)),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: const SudokuApp(),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pump();
}

void main() {
  testWidgets('kartta bulmaca zorluğu yazmaz', (tester) async {
    await _pump(tester);
    for (final d in Difficulty.values) {
      expect(find.text(d.label), findsNothing, reason: d.label);
      expect(find.textContaining('${d.label} ·'), findsNothing);
    }
    expect(find.text('Başla'), findsOneWidget);
  });

  for (final (size, name) in [
    (const Size(360, 740), 'küçük telefon'),
    (const Size(390, 844), 'telefon'),
  ]) {
    testWidgets('tahta önizlemesi kart genişliğinin ~dörtte üçü: $name', (
      tester,
    ) async {
      await _pump(tester, size: size);
      final board = tester.getSize(find.byType(MiniBoard));
      // Kart içi: ekran − 2×20 kenar − kart iç boşlukları (10 + 16) − 8.
      final content = size.width - 40 - 34;
      expect(board.width, closeTo((content * 0.74).clamp(200, 320), 0.5));
      expect(board.width, greaterThanOrEqualTo(200));
    });
  }

  testWidgets('sağ üstte göze çarpan "Satın al" pencereyi açar', (
    tester,
  ) async {
    await _pump(tester);
    final buy = find.text('Satın al');
    expect(buy, findsOneWidget);
    final rect = tester.getRect(buy);
    // Sağ üst: ekranın sağ yarısında, günlük kartın üstünde.
    expect(rect.left, greaterThan(390 / 2));
    expect(rect.bottom, lessThan(tester.getRect(find.text('Başla')).top));
    expect(rect.top, lessThan(120));

    await tester.tap(buy);
    await _settle(tester);
    expect(find.textContaining('yakında'), findsOneWidget);
    await tester.tap(find.text('Tamam'));
    await _settle(tester);
    expect(find.textContaining('yakında'), findsNothing);
  });

  testWidgets('alt menüde Arşiv yok', (tester) async {
    await _pump(tester);
    final nav = find.byType(AppNavBar);
    for (final label in ['Oyna', 'İstatistik', 'Ayarlar']) {
      expect(
        find.descendant(of: nav, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: nav, matching: find.text('Arşiv')),
      findsNothing,
    );
  });

  testWidgets('kart arşivdir: ay başlığı, geçmiş haftalar, "Bugün" ile dönüş', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Aralık 2026'), findsOneWidget);
    expect(find.text('Bugün'), findsNothing);

    // Bir hafta geri: 1 Aralık seçilir, "Bugün" belirir.
    await tester.tap(find.byTooltip('Önceki hafta'));
    await _settle(tester);
    expect(find.text('Aralık 2026'), findsOneWidget);
    expect(find.text('Bugün'), findsOneWidget);

    // Bir hafta daha: 24 Kasım.
    await tester.tap(find.byTooltip('Önceki hafta'));
    await _settle(tester);
    expect(find.text('Kasım 2026'), findsOneWidget);

    await tester.tap(find.text('Bugün'));
    await _settle(tester);
    expect(find.text('Aralık 2026'), findsOneWidget);
    expect(find.text('Bugün'), findsNothing);
  });

  testWidgets('arşivde en çok 12 ay geriye gidilir', (tester) async {
    await _pump(tester);
    final back = find.byTooltip('Önceki hafta');
    IconButton button() => tester.widget<IconButton>(
      find.ancestor(of: back, matching: find.byType(IconButton)).first,
    );
    var steps = 0;
    while (button().onPressed != null && steps < 80) {
      await tester.tap(back);
      await tester.pump();
      steps++;
    }
    await _settle(tester);
    // 12 ay ≈ 52 hafta; sınırda durur, Aralık 2025'in başlarındayız.
    expect(steps, inInclusiveRange(51, 53));
    expect(button().onPressed, isNull);
    expect(find.textContaining('2025'), findsOneWidget);
  });
}
