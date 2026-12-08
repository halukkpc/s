import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'painters.dart';

/// Ana sayfadaki küçük, dokunulmayan tahta önizlemesi.
/// Verilen rakamlar koyu, oyuncunun yazdıkları lacivert.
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

  static const _border = 2.0;

  @override
  Widget build(BuildContext context) {
    final cell = (size - _border * 2) / 9;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.boardFrame, width: _border),
      ),
      child: CustomPaint(
        foregroundPainter: GridLinesPainter(
          divisions: 9,
          thinColor: AppColors.gridLine,
          thickColor: AppColors.boardFrame,
          thinWidth: 0.8,
          thickWidth: 2,
        ),
        child: Column(
          children: [
            for (var r = 0; r < 9; r++)
              Row(
                children: [for (var c = 0; c < 9; c++) _cell(r * 9 + c, cell)],
              ),
          ],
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
                  size * 0.52,
                  weight: FontWeight.w400,
                  color: givens[i] != 0 ? AppColors.ink : AppColors.navy,
                ),
              ),
            ),
    );
  }
}
