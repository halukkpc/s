import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Segment seçici; seçili parça lacivert dolgulu.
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
        color: AppColors.navySoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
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
                      decoration: BoxDecoration(
                        color: v == selected
                            ? AppColors.navy
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      margin: const EdgeInsets.all(3),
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
