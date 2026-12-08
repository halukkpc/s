import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Tablette ekranlar aşırı genişlemesin: ortada telefon genişliğinde bir
/// sütun, kenarlar zemin renginde. Sütun ince çizgilerle çerçevelenir; böylece
/// alt çubuğun üst çizgisi kenarlarla birleşir ve yarıda kesilmiş durmaz.
///
/// Her ekran kendisi sarar; tabletteki yatay oyun ekranı gibi tüm genişliği
/// kullanmak isteyen ekranlar sarmaz.
class ContentColumn extends StatelessWidget {
  const ContentColumn({super.key, required this.child});

  static const maxWidth = 600.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width <= maxWidth) return child;
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth + 2),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.symmetric(
                vertical: BorderSide(color: AppColors.cardBorder),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
