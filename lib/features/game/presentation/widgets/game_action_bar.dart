import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../application/game_controller.dart';

/// Geri al · Not · İpucu
class GameActionBar extends ConsumerWidget {
  const GameActionBar({super.key});

  static const height = 76.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameControllerProvider)!;
    final c = ref.read(gameControllerProvider.notifier);
    final locked = game.paused || game.completed;

    return Container(
      height: height,
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: AppColors.ink, width: 1.2),
        ),
      ),
      child: Row(
        children: [
          _ActionButton(
            icon: Icons.undo,
            label: 'Geri al',
            onTap: !locked && game.canUndo ? c.undo : null,
          ),
          const VerticalDivider(
            width: 1.2,
            thickness: 1.2,
            color: AppColors.ink,
          ),
          _ActionButton(
            icon: Icons.edit_outlined,
            label: game.notesMode ? 'Not açık' : 'Not kapalı',
            active: game.notesMode,
            onTap: locked ? null : c.toggleNotes,
          ),
          const VerticalDivider(
            width: 1.2,
            thickness: 1.2,
            color: AppColors.ink,
          ),
          _ActionButton(
            icon: Icons.lightbulb_outline,
            label: 'İpucu (${game.hintsLeft})',
            onTap: !locked && game.hintsLeft > 0 ? c.hint : null,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? AppColors.disabled : AppColors.ink;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        toggled: active ? true : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ColoredBox(
            color: active ? AppColors.cell : Colors.transparent,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 24, color: color),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  style: AppText.body(
                    13.5,
                    weight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
