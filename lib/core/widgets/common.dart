import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Kalın yatay çizgi (sayfa başlıklarının altındaki "cetvel").
class Rule extends StatelessWidget {
  const Rule({super.key, this.thickness = 3, this.color = AppColors.ink});

  final double thickness;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(height: thickness, color: color);
}

/// Sayfa başlığı: büyük başlık, sağda küçük mono bilgi, altında çizgi.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(title, style: AppText.display(50)),
              ),
            ),
            if (trailing != null)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 8),
                child: Text(
                  trailing!,
                  textAlign: TextAlign.right,
                  style: AppText.mono(11.5),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        const Rule(),
      ],
    );
  }
}

/// Siyah dolgulu ana buton, sağda ok.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 54,
    this.centered = false,
    this.showArrow = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final bool centered;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      style: AppText.body(17, weight: FontWeight.w700, color: AppColors.onInk),
    );
    const arrow = Icon(Icons.arrow_forward, color: AppColors.onInk, size: 22);

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: onPressed == null ? AppColors.disabled : AppColors.ink,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onPressed,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: centered
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: text),
                  if (showArrow) ...[
                    if (centered) const SizedBox(width: 10),
                    arrow,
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

/// Çerçeveli ikincil buton (ör. "Geri").
class OutlineButton extends StatelessWidget {
  const OutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 54,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;

  /// Yazının sağında gösterilen isteğe bağlı ikon (ör. tik).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = onPressed == null ? AppColors.disabled : AppColors.ink;
    final text = Text(
      label,
      style: AppText.body(17, weight: FontWeight.w700, color: color),
    );
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Container(
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: icon == null
              ? text
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: text),
                    const SizedBox(width: 10),
                    Icon(icon, color: color, size: 22),
                  ],
                ),
        ),
      ),
    );
  }
}
