import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Tasarımdaki dört yazı ailesi:
/// - display: büyük sayfa başlıkları (SUDOKU, ARŞİV...)
/// - heading: dar, kalın ara başlıklar
/// - body: gövde metni ve buton yazıları
/// - mono: tarih, sayaç, küçük etiketler
abstract final class AppText {
  static TextStyle display(double size, {Color color = AppColors.ink}) =>
      GoogleFonts.anton(fontSize: size, height: 1.15, color: color);

  static TextStyle heading(double size, {Color color = AppColors.ink}) =>
      GoogleFonts.archivoNarrow(
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.1,
        color: color,
      );

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double height = 1.35,
  }) => GoogleFonts.archivo(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.inkSoft,
    double height = 1.3,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle digit(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.ink,
  }) => GoogleFonts.archivo(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.0,
  );
}
