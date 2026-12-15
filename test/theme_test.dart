import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/core/theme/app_colors.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

void main() {
  late SharedPreferences prefs;

  Future<void> pumpApp(WidgetTester tester, Map<String, Object> values) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'tutorial.seen': true, ...values});
    prefs = await SharedPreferences.getInstance();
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
        ],
        child: const SudokuApp(),
      ),
    );
    await settle(tester);
  }

  Color scaffoldColor(WidgetTester tester) =>
      tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor ??
      Theme.of(tester.element(find.byType(Scaffold).first))
          .scaffoldBackgroundColor;

  testWidgets('varsayılan Sistem: telefon koyuysa koyu açılır', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester, {});
    expect(AppColors.palette, same(AppPalette.dark));
    expect(scaffoldColor(tester), AppPalette.dark.background);

    // Sistem açığa dönünce uygulama da döner.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await settle(tester);
    expect(AppColors.palette, same(AppPalette.light));
  });

  testWidgets('ayarlardan Koyu seçilir, kaydedilir ve hemen uygulanır', (
    tester,
  ) async {
    await pumpApp(tester, {});
    expect(AppColors.palette, same(AppPalette.light));

    await tester.tap(find.text('Ayarlar').last);
    await settle(tester);
    await tester.tap(find.text('Görünüm'));
    await settle(tester);
    await tester.tap(find.text('Koyu'));
    await settle(tester);

    expect(prefs.getString('settings.themeMode'), 'dark');
    expect(AppColors.palette, same(AppPalette.dark));
    expect(scaffoldColor(tester), AppPalette.dark.background);
    // Sabit (const) başlık bile yeni renkle çizilir.
    final title = tester.widget<Text>(find.text('Görünüm'));
    expect(title.style?.color, AppPalette.dark.ink);
    // Sayfa kapanmadı: hâlâ Görünüm'deyiz.
    expect(find.text('Sistem, telefonun ayarını izler'), findsOneWidget);

    // Geri dönünce alttaki ana sayfa da koyu ve özet güncel.
    await tester.tap(find.byTooltip('Geri'));
    await settle(tester);
    expect(find.text('Tema: Koyu · Rakam: Normal'), findsOneWidget);
    final header = tester.widget<Text>(find.text('Ayarlar').first);
    expect(header.style?.color, AppPalette.dark.ink);
    await tester.tap(find.text('Görünüm'));
    await settle(tester);

    await tester.tap(find.text('Açık'));
    await settle(tester);
    expect(AppColors.palette, same(AppPalette.light));
  });

  testWidgets('kayıtlı Koyu seçimi, sistem açık olsa da korunur', (
    tester,
  ) async {
    await pumpApp(tester, {'settings.themeMode': 'dark'});
    expect(AppColors.palette, same(AppPalette.dark));
  });
}

Future<void> settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.runAsync(GoogleFonts.pendingFonts);
  await tester.pumpAndSettle();
}
