import 'package:material_ui/material_ui.dart';

/// Bir temanın tüm renkleri.
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.faint,
    required this.onInk,
    required this.background,
    required this.card,
    required this.cardBorder,
    required this.navy,
    required this.navySoft,
    required this.gridLine,
    required this.boardFrame,
    required this.disabled,
    required this.accent,
    required this.accentSoft,
    required this.highlight,
    required this.sameDigit,
    required this.selected,
    required this.shadow,
    required this.knob,
  });

  final Brightness brightness;
  final Color ink;
  final Color inkSoft;
  final Color muted;
  final Color faint;
  final Color onInk;
  final Color background;
  final Color card;
  final Color cardBorder;
  final Color navy;
  final Color navySoft;
  final Color gridLine;
  final Color boardFrame;
  final Color disabled;
  final Color accent;
  final Color accentSoft;
  final Color highlight;
  final Color sameDigit;
  final Color selected;
  final Color shadow;
  final Color knob;

  /// Açık gri zemin, beyazımsı kartlar, lacivert vurgu.
  static const light = AppPalette(
    brightness: Brightness.light,
    ink: Color(0xFF16181D),
    inkSoft: Color(0xFF55575C),
    muted: Color(0xFF85878B),
    faint: Color(0xFFA9A9A7),
    onInk: Color(0xFFFFFFFF),
    background: Color(0xFFF4F4F1),
    card: Color(0xFFFBFBFA),
    cardBorder: Color(0xFFDCDCD8),
    navy: Color(0xFF203C87),
    navySoft: Color(0xFFE3E8F5),
    gridLine: Color(0xFFD2D2D0),
    boardFrame: Color(0xFF4A4A4F),
    disabled: Color(0xFFB4B5B8),
    accent: Color(0xFFC8371E),
    accentSoft: Color(0xFFF8E3DF),
    highlight: Color(0xFFEEF0F5),
    sameDigit: Color(0xFFDCE3F3),
    selected: Color(0xFFC9D5F0),
    shadow: Color(0x0F000000),
    knob: Color(0xFFFFFFFF),
  );

  /// Koyu grafit zemin, bir ton açık kartlar, açık mavi vurgu.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    ink: Color(0xFFECEDEF),
    inkSoft: Color(0xFFB0B3B9),
    muted: Color(0xFF8A8D94),
    faint: Color(0xFF5C6068),
    onInk: Color(0xFF10131A),
    background: Color(0xFF111318),
    card: Color(0xFF1B1E24),
    cardBorder: Color(0xFF2E323A),
    navy: Color(0xFF8AA5F2),
    navySoft: Color(0xFF253252),
    gridLine: Color(0xFF353941),
    boardFrame: Color(0xFF8E9199),
    disabled: Color(0xFF4E525A),
    accent: Color(0xFFF0735C),
    accentSoft: Color(0xFF3B211D),
    highlight: Color(0xFF22262E),
    sameDigit: Color(0xFF2A3554),
    selected: Color(0xFF34446F),
    shadow: Color(0x33000000),
    knob: Color(0xFFF4F5F7),
  );
}

/// Etkin paletin renkleri. Tema değişince [palette] güncellenir ve
/// uygulama yeniden çizilir (bkz. SudokuApp).
abstract final class AppColors {
  static AppPalette palette = AppPalette.light;

  static bool get isDark => palette.brightness == Brightness.dark;

  /// Ana metin.
  static Color get ink => palette.ink;

  /// İkincil metin, etiketler.
  static Color get inkSoft => palette.inkSoft;

  /// Seçili olmayan menü öğeleri, ipuçları.
  static Color get muted => palette.muted;

  /// Gelecek günler gibi soluk metin.
  static Color get faint => palette.faint;

  /// Vurgu rengi dolgu üzerindeki metin.
  static Color get onInk => palette.onInk;

  /// Sayfa zemini.
  static Color get background => palette.background;

  /// Kart ve hücre zemini.
  static Color get card => palette.card;
  static Color get cell => palette.card;
  static Color get cardBorder => palette.cardBorder;

  /// Vurgu (ana butonlar, seçili öğeler).
  static Color get navy => palette.navy;

  /// Açık vurgu dolgusu (etiketler, ikincil butonlar).
  static Color get navySoft => palette.navySoft;

  /// Tahta çizgileri.
  static Color get gridLine => palette.gridLine;
  static Color get boardFrame => palette.boardFrame;

  static Color get disabled => palette.disabled;

  /// Hata rengi.
  static Color get accent => palette.accent;

  /// Silme gibi geri alınamaz işlemlerin dolgusu.
  static Color get accentSoft => palette.accentSoft;
  static Color get userDigit => palette.navy;

  // Oyun tahtası vurguları.
  static Color get highlight => palette.highlight;
  static Color get sameDigit => palette.sameDigit;
  static Color get selected => palette.selected;
  static Color get selectedBorder => palette.navy;

  /// Kart gölgesi ve anahtar düğmesi.
  static Color get shadow => palette.shadow;
  static Color get knob => palette.knob;
}
