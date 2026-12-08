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

    final hint = game.pendingHint;
    if (hint != null && !locked) {
      return _HintCard(
        reason: hint.reason,
        onWrite: c.revealHint,
        onClose: c.dismissHint,
      );
    }

    return Container(
      height: height,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          _ActionButton(
            icon: Icons.undo,
            label: 'Geri al',
            onTap: !locked && game.canUndo ? c.undo : null,
          ),
          const SizedBox(width: 5),
          _ActionButton(
            icon: Icons.edit_outlined,
            label: game.notesMode ? 'Not açık' : 'Not kapalı',
            active: game.notesMode,
            onTap: locked ? null : c.toggleNotes,
          ),
          const SizedBox(width: 5),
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
    final color = active
        ? AppColors.onInk.withValues(alpha: onTap == null ? 0.6 : 1)
        : onTap == null
        ? AppColors.disabled
        : AppColors.navy;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        toggled: active ? true : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: active ? AppColors.navy : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  style: AppText.body(
                    13,
                    weight: FontWeight.w600,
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

/// İpucunun nedeni; "Yaz" rakamı hücreye yazar. İşlem çubuğuyla aynı
/// yükseklikte, böylece tahta yerinden oynamaz.
class _HintCard extends StatelessWidget {
  const _HintCard({
    required this.reason,
    required this.onWrite,
    required this.onClose,
  });

  final String reason;
  final VoidCallback onWrite;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: GameActionBar.height,
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.navySoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline, size: 22, color: AppColors.navy),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                reason,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppText.body(
                  13,
                  weight: FontWeight.w500,
                  color: AppColors.ink,
                  height: 1.3,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.navy,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onWrite,
              child: SizedBox(
                width: 58,
                height: 44,
                child: Center(
                  child: Text(
                    'Yaz',
                    style: AppText.body(
                      15,
                      weight: FontWeight.w600,
                      color: AppColors.onInk,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Kapat',
            onPressed: onClose,
            icon: Icon(Icons.close, size: 20, color: AppColors.navy),
          ),
        ],
      ),
    );
  }
}
