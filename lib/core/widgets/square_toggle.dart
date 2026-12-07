import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Tasarımdaki köşeli aç/kapa anahtarı.
class SquareToggle extends StatelessWidget {
  const SquareToggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  static const _duration = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: _duration,
          width: 52,
          height: 30,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? AppColors.ink : Colors.transparent,
            border: Border.all(color: AppColors.ink, width: 2),
            borderRadius: BorderRadius.circular(5),
          ),
          child: AnimatedAlign(
            duration: _duration,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: value ? AppColors.onInk : AppColors.ink,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
