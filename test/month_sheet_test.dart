// Arşivin ay görünümü: ana ekrandaki ay başlığına dokununca açılan takvim.
import 'dart:convert';
import 'dart:ui' show Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/archive/month_sheet.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/home/greeting.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

final _now = DateTime(2026, 12, 8, 10);

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  Map<String, int> records = const {},
}) async {
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({
    'tutorial.seen': true,
    if (records.isNotEmpty) 'records.daily': jsonEncode(records),
  });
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

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(MonthSheet), matching: f);

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.textContaining(' 2026').first);
  await _settle(tester);
  expect(find.byType(MonthSheet), findsOneWidget);
}

void main() {
  testWidgets('ay başlığına dokununca ay takvimi açılır', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Aralık 2026'));
    await _settle(tester);
    expect(find.byType(MonthSheet), findsOneWidget);
    expect(_inSheet(find.text('Aralık 2026')), findsOneWidget);
    // Aralık 2026 pazartesiden sonra salı başlar; 31 gün.
    expect(_inSheet(find.text('31')), findsOneWidget);
    expect(_inSheet(find.text('Bu ay henüz çözülen gün yok')), findsOneWidget);
  });

  testWidgets('bir güne dokununca kart o güne geçer, pencere kapanır', (
    tester,
  ) async {
    await _pump(tester);
    await _openSheet(tester);
    await tester.tap(_inSheet(find.text('3')));
    await _settle(tester);
    expect(find.byType(MonthSheet), findsNothing);
    // Geçmiş bir gün seçildi: "Bugün" düğmesi belirir.
    expect(find.text('Bugün'), findsOneWidget);

    // Takvim seçili günü işaretler.
    await _openSheet(tester);
    final cell = tester.getSemantics(
      _inSheet(find.bySemanticsLabel(RegExp(r'^3 Aralık'))),
    );
    expect(cell.flagsCollection.isSelected, Tristate.isTrue);
  });

  testWidgets('bugüne dokunmak seçimi temizler', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('Önceki hafta'));
    await _settle(tester);
    expect(find.text('Bugün'), findsOneWidget);
    await _openSheet(tester);
    await tester.tap(_inSheet(find.text('8')));
    await _settle(tester);
    expect(find.text('Bugün'), findsNothing);
  });

  testWidgets('gelecek günler seçilemez', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await tester.tap(_inSheet(find.text('20')), warnIfMissed: false);
    await _settle(tester);
    expect(find.byType(MonthSheet), findsOneWidget);
    expect(find.text('Bugün'), findsNothing);
  });

  testWidgets('çözülen günler sayılır ve süreleri okunur', (tester) async {
    await _pump(
      tester,
      records: {'2026-12-01': 252, '2026-12-02': 300, '2026-11-30': 100},
    );
    await _openSheet(tester);
    expect(_inSheet(find.text('Bu ay 2 gün çözüldü')), findsOneWidget);
    expect(
      _inSheet(
        find.bySemanticsLabel(RegExp(r'^1 Aralık.*çözüldü, süre 04:12')),
      ),
      findsOneWidget,
    );
    expect(
      _inSheet(find.bySemanticsLabel(RegExp(r'^3 Aralık.*çözüldü'))),
      findsNothing,
    );
  });

  testWidgets('aylar arasında gezinilir: ileri yok, en çok 12 ay geri', (
    tester,
  ) async {
    await _pump(tester);
    await _openSheet(tester);
    IconButton arrow(String tip) => tester.widget<IconButton>(
      _inSheet(
        find.widgetWithIcon(
          IconButton,
          tip == 'Önceki ay' ? Icons.chevron_left : Icons.chevron_right,
        ),
      ),
    );
    expect(arrow('Sonraki ay').onPressed, isNull);

    await tester.tap(_inSheet(find.byTooltip('Önceki ay')));
    await _settle(tester);
    expect(_inSheet(find.text('Kasım 2026')), findsOneWidget);
    expect(arrow('Sonraki ay').onPressed, isNotNull);

    for (var i = 0; i < 11; i++) {
      await tester.tap(_inSheet(find.byTooltip('Önceki ay')));
      await tester.pump();
    }
    await _settle(tester);
    expect(_inSheet(find.text('Aralık 2025')), findsOneWidget);
    expect(arrow('Önceki ay').onPressed, isNull);
  });

  testWidgets('önceki aydan gün seçilince kart o aya geçer', (tester) async {
    await _pump(tester);
    await _openSheet(tester);
    await tester.tap(_inSheet(find.byTooltip('Önceki ay')));
    await _settle(tester);
    await tester.tap(_inSheet(find.text('15')));
    await _settle(tester);
    expect(find.byType(MonthSheet), findsNothing);
    expect(find.text('Kasım 2026'), findsOneWidget);
  });

  for (final (size, name) in [
    (const Size(320, 568), 'çok küçük telefon'),
    (const Size(390, 844), 'telefon'),
  ]) {
    testWidgets('takvim taşmadan sığar: $name', (tester) async {
      await _pump(tester, size: size);
      await _openSheet(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
