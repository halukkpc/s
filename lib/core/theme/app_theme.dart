import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text.dart';

abstract final class AppTheme {
  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        brightness: AppColors.palette.brightness,
        seedColor: AppColors.navy,
        primary: AppColors.navy,
        onPrimary: AppColors.onInk,
        surface: AppColors.background,
        onSurface: AppColors.ink,
        error: AppColors.accent,
      ),
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      textTheme: GoogleFonts.archivoTextTheme(base.textTheme)
          .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
      iconTheme: IconThemeData(color: AppColors.ink),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      // Tablette pencereler ekran boyu uzamasın.
      dialogTheme: DialogThemeData(
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 460),
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
      ),
      // Lisans sayfası gibi hazır ekranlar için.
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.title(20),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.cardBorder),
        ),
      ),
      listTileTheme: ListTileThemeData(
        selectedColor: AppColors.navy,
        selectedTileColor: AppColors.navySoft,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        helpTextStyle: AppText.body(
          14,
          weight: FontWeight.w500,
          color: AppColors.inkSoft,
        ),
        hourMinuteShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        hourMinuteColor: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.navySoft
              : AppColors.background,
        ),
        hourMinuteTextColor: WidgetStateColor.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? AppColors.navy : AppColors.ink,
        ),
        dialBackgroundColor: AppColors.background,
        dialHandColor: AppColors.navy,
        dialTextColor: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.onInk
              : AppColors.ink,
        ),
        entryModeIconColor: AppColors.inkSoft,
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: AppColors.inkSoft,
          textStyle: AppText.body(15, weight: FontWeight.w600),
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: AppColors.navy,
          textStyle: AppText.body(15, weight: FontWeight.w700),
        ),
      ),
    );
  }
}
