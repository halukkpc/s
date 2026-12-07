import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'painters.dart';

/// Ana sayfadaki küçük, dokunulmayan tahta önizlemesi.
/// Verilen rakamlar siyah, oyuncunun yazdıkları kırmızı.
class MiniBoard extends StatelessWidget {
  const MiniBoard({
    super.key,
    required this.size,
    required this.values,
    required this.givens,
  });

  final double size;
  final List<int> values;
  final List<int> givens;

  static const _border = 2.5;

  @override
  Widget build(BuildContext context) {
    final cell = (size - _border * 2) / 9;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.cell,
        border: Border.all(color: AppColors.ink, width: _border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: CustomPaint(
          foregroundPainter: const GridLinesPainter(
            divisions: 9,
            thinWidth: 0.8,
            thickWidth: 2,
          ),
          child: Column(
            children: [
              for (var r = 0; r < 9; r++)
                Row(
                  children: [
                    for (var c = 0; c < 9; c++) _cell(r * 9 + c, cell),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(int i, double size) {
    final v = values[i];
    return SizedBox.square(
      dimension: size,
      child: v == 0
          ? null
          : Center(
              child: Text(
                '$v',
                style: AppText.digit(
                  size * 0.5,
                  color: givens[i] != 0 ? AppColors.ink : AppColors.accent,
                ),
              ),
            ),
    );
  }
}
