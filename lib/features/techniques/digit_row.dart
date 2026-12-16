import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Ders ve öğretici tahtalarının altındaki 1–9 rakam sırası.
/// [active] rakamlar seçili görünür (ör. not modunda yazılmış notlar).
class DigitRow extends StatelessWidget {
  const DigitRow({super.key, required this.onDigit, this.active = 0});

  final ValueChanged<int> onDigit;

  /// Seçili görünen rakamlar (bit 0 = 1).
  final int active;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Row(
        children: [
          for (var d = 1; d <= 9; d++) ...[
            if (d > 1) const SizedBox(width: 4),
            Expanded(child: _key(d)),
          ],
        ],
      ),
    );
  }

  Widget _key(int d) {
    final on = active & (1 << (d - 1)) != 0;
    return Semantics(
      button: true,
      selected: on,
      label: '$d',
      excludeSemantics: true,
      child: Material(
        color: on ? AppColors.navy : AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: AppColors.cardBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onDigit(d),
          child: SizedBox(
            height: 48,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$d',
                  style: AppText.digit(
                    20,
                    color: on ? AppColors.onInk : AppColors.navy,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
