import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Çerçeveli segment seçici; seçili parça siyah dolgulu.
class SegmentedPicker<T> extends StatelessWidget {
  const SegmentedPicker({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.itemBuilder,
    this.height = 48,
  });

  final List<T> values;
  final T selected;
  final ValueChanged<T> onChanged;
  final Widget Function(BuildContext context, T value, bool selected)
  itemBuilder;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.ink, width: 2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Row(
          children: [
            for (final v in values)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: v == selected,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(v),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      color: v == selected ? AppColors.ink : AppColors.cell,
                      alignment: Alignment.center,
                      child: itemBuilder(context, v, v == selected),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
