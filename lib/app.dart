import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/settings_controller.dart';
import 'features/shell/main_shell.dart';

class SudokuApp extends ConsumerWidget {
  const SudokuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(settingsProvider.select((s) => s.themeMode));
    // Sistem teması değişince de yeniden çizilir.
    final platform = MediaQuery.platformBrightnessOf(context);
    final brightness = switch (mode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => platform,
    };
    final palette = brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;

    if (!identical(AppColors.palette, palette)) {
      AppColors.palette = palette;
      // Renkler sabit değil, etkin paletten okunur; const widget'lar dahil
      // tüm ağacı yeniden kurdururuz. Durum (gezinme, oyun) korunur.
      void rebuild(Element e) {
        e.markNeedsBuild();
        e.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    }

    final dark = brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: AppColors.card,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: MaterialApp(
        title: 'Sudoku',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        // Tema geçişinde ara renk animasyonu olmasın; palet anında değişir.
        themeAnimationDuration: Duration.zero,
        // Hazır ekranlar (lisanslar, saat seçici...) Türkçe görünsün.
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const MainShell(),
      ),
    );
  }
}
