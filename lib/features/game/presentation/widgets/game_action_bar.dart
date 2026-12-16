import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../techniques/lessons.dart';
import '../../../techniques/techniques_screen.dart';
import '../../../../sudoku_core/logic/step.dart' show Technique;
import '../../application/game_controller.dart';
import '../../application/game_tips.dart';

/// Geri al · Not · İpucu
class GameActionBar extends ConsumerWidget {
  const GameActionBar({super.key});

  static const height = 76.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameControllerProvider)!;
    final c = ref.read(gameControllerProvider.notifier);
    final locked = game.paused || game.over;

    final hint = game.pendingHint;
    if (hint != null && !locked) {
      // Önce ipucunun asıl tekniği (eleme), dersi yoksa yerleştiren tekli.
      final lesson = lessonFor(hint.support) ?? lessonFor(hint.technique);
      return _HintCard(
        reason: hint.reason,
        onWrite: c.revealHint,
        onClose: c.dismissHint,
        onLearn: lesson == null
            ? null
            : () => _openOverGame(context, ref, LessonScreen(lesson: lesson)),
      );
    }

    // Bir kez çıkan oyun ipucu (bkz. GameTip): işlem çubuğunun yerinde,
    // tahta yerinden oynamasın diye aynı yükseklikte.
    final tip = ref.watch(gameTipProvider);
    if (tip != null && !locked) {
      final tips = ref.read(gameTipProvider.notifier);
      final (text, action, page) = switch (tip) {
        GameTip.nightmare => (
          'Kâbus’ta 3 yanlış hakkın var; üçüncüde oyun biter. Emin '
              'olmadığın yere not al.',
          null,
          null,
        ),
        GameTip.firstMistake => (
          'Altı çizili rakam yanlış. Sil ile silip yeniden dene.',
          null,
          null,
        ),
        GameTip.stuck => (
          'Takıldın mı? İpucu nedenini de söyler; Teknikler’de çözüm '
              'yollarını öğrenebilirsin.',
          'Teknikler',
          const TechniquesScreen(),
        ),
        GameTip.stuckIntersections => (
          'Takıldın mı? Bu seviyede kesişim tekniği çok işe yarar.',
          'Öğren',
          LessonScreen(lesson: lessonFor(Technique.pointing)!),
        ),
      };
      return _TipCard(
        text: text,
        actionLabel: action,
        onAction: page == null
            ? null
            : () {
                tips.dismiss();
                _openOverGame(context, ref, page);
              },
        onClose: tips.dismiss,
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
    required this.onLearn,
  });

  final String reason;
  final VoidCallback onWrite;
  final VoidCallback onClose;

  /// İpucunun tekniğini anlatan dersi açar; dersi yoksa null.
  final VoidCallback? onLearn;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: GameActionBar.height,
      padding: EdgeInsets.fromLTRB(onLearn == null ? 14 : 4, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.navySoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          if (onLearn == null) ...[
            Icon(Icons.lightbulb_outline, size: 22, color: AppColors.navy),
            const SizedBox(width: 10),
          ] else
            // Ders varsa ampulün yerinde "bu teknik hakkında" düğmesi.
            IconButton(
              tooltip: 'Bu teknik hakkında',
              onPressed: onLearn,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 44),
              icon: Icon(
                Icons.school_outlined,
                size: 22,
                color: AppColors.navy,
              ),
            ),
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

/// [page]'i oyunun üstüne açar. Açıkken süre işlemez; dönünce oyun kaldığı
/// yerden sürer.
Future<void> _openOverGame(
  BuildContext context,
  WidgetRef ref,
  Widget page,
) async {
  final c = ref.read(gameControllerProvider.notifier);
  c.pause();
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => page));
  c.resume();
}

/// Bir kez çıkan oyun ipucu; isteğe bağlı bir düğmeyle ilgili sayfayı açar.
class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.text,
    required this.actionLabel,
    required this.onAction,
    required this.onClose,
  });

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: GameActionBar.height,
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.navy, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(
            Icons.tips_and_updates_outlined,
            size: 22,
            color: AppColors.navy,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                text,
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
          if (actionLabel != null) ...[
            const SizedBox(width: 8),
            Material(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: onAction,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 58,
                    minHeight: 44,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        actionLabel!,
                        style: AppText.body(
                          14,
                          weight: FontWeight.w600,
                          color: AppColors.onInk,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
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
