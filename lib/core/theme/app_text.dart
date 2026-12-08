import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Tasarımdaki dört yazı ailesi:
/// - display: büyük vitrin başlıkları (duraklatma ekranı)
/// - heading: dar, kalın ara başlıklar
/// - body: gövde metni ve buton yazıları
/// - mono: tarih, sayaç, küçük etiketler
abstract final class AppText {
  static TextStyle display(double size, {Color? color}) => GoogleFonts.anton(
    fontSize: size,
    height: 1.15,
    color: color ?? AppColors.ink,
  );

  /// Kalın sayfa/kart başlığı ("8 Aralık", "Arşiv").
  static TextStyle title(double size, {Color? color}) => GoogleFonts.archivo(
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.5,
    color: color ?? AppColors.ink,
  );

  static TextStyle heading(double size, {Color? color}) =>
      GoogleFonts.archivoNarrow(
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.1,
        color: color ?? AppColors.ink,
      );

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.35,
  }) => GoogleFonts.archivo(
    fontSize: size,
    fontWeight: weight,
    color: color ?? AppColors.ink,
    height: height,
  );

  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.3,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: size,
    fontWeight: weight,
    color: color ?? AppColors.inkSoft,
    height: height,
  );

  static TextStyle digit(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color? color,
  }) => GoogleFonts.archivo(
    fontSize: size,
    fontWeight: weight,
    color: color ?? AppColors.ink,
    height: 1.0,
  );
}
