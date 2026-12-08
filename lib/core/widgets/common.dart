import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// İnce yatay ayırıcı çizgi.
class Rule extends StatelessWidget {
  Rule({super.key, this.thickness = 1, Color? color})
    : color = color ?? AppColors.cardBorder;

  final double thickness;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(height: thickness, color: color);
}

/// Sayfa başlığı: kalın başlık, altında isteğe bağlı küçük bilgi satırı.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title(32)),
          if (trailing != null) ...[
            const SizedBox(height: 2),
            Text(
              trailing!,
              style: AppText.body(
                15,
                weight: FontWeight.w500,
                color: AppColors.inkSoft,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Beyazımsı, ince kenarlıklı, yuvarlak köşeli kart.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 6,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Kart üstündeki küçük bölüm etiketi ("Oyun", "Görünüm"...).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Text(
        text,
        style: AppText.body(
          15,
          weight: FontWeight.w500,
          color: AppColors.inkSoft,
        ),
      ),
    );
  }
}

/// Açık lacivert zeminli küçük etiket (ör. zorluk seviyesi).
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.navySoft,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: AppText.body(14, weight: FontWeight.w600, color: AppColors.navy),
      ),
    );
  }
}

/// Lacivert dolgulu ana buton.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 56,
    this.centered = true,
    this.showArrow = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final bool centered;
  final bool showArrow;

  /// Yazının sağında gösterilen isteğe bağlı ikon (ör. tik).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return _FilledButton(
      label: label,
      onPressed: onPressed,
      height: height,
      centered: centered,
      icon: icon ?? (showArrow ? Icons.arrow_forward : null),
      background: AppColors.navy,
      foreground: AppColors.onInk,
    );
  }
}

/// Açık lacivert zeminli ikincil buton (ör. "Geri", "Yeni oyun").
class OutlineButton extends StatelessWidget {
  const OutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 56,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;

  /// Yazının sağında gösterilen isteğe bağlı ikon (ör. tik).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return _FilledButton(
      label: label,
      onPressed: onPressed,
      height: height,
      centered: true,
      icon: icon,
      background: AppColors.navySoft,
      foreground: AppColors.navy,
    );
  }
}

class _FilledButton extends StatelessWidget {
  const _FilledButton({
    required this.label,
    required this.onPressed,
    required this.height,
    required this.centered,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final bool centered;
  final IconData? icon;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = enabled ? foreground : AppColors.onInk;
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled ? background : AppColors.disabled,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: centered
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        18,
                        weight: FontWeight.w600,
                        color: fg,
                      ),
                    ),
                  ),
                  if (icon != null) ...[
                    if (centered) const SizedBox(width: 8),
                    Icon(icon, color: fg, size: 22),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
