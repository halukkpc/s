import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/square_toggle.dart';
import '../game/application/game_state.dart';
import '../game/domain/difficulty.dart';
import '../game/presentation/game_launcher.dart';

/// [replaceConfirmed]: yarım oyunun silineceği zaten onaylandıysa tekrar sorulmaz.
Future<void> showNewGameSheet(
  BuildContext context,
  WidgetRef ref, {
  bool replaceConfirmed = false,
}) {
  var zen = false;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Yeni oyun', style: AppText.title(26)),
              const SizedBox(height: 4),
              Text(
                'Bir zorluk seviyesi seç',
                style: AppText.body(
                  15,
                  weight: FontWeight.w500,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 14),
              Rule(),
              _ZenRow(
                value: zen,
                onChanged: (v) => setSheetState(() => zen = v),
              ),
              Rule(),
              for (final d in Difficulty.values)
                _DifficultyRow(
                  difficulty: d,
                  // Kâbus'ta Zen yok: yanlış hakkı Kâbus'un parçası.
                  enabled: !(zen && d == Difficulty.nightmare),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    GameLauncher.openNew(
                      context,
                      ref,
                      d,
                      zen: zen,
                      replaceConfirmed: replaceConfirmed,
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ZenRow extends StatelessWidget {
  const _ZenRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Zen modu',
                    style: AppText.body(18, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Süre, sayaçlar ve anlık hata gösterimi yok',
                    style: AppText.body(13.5, color: AppColors.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SquareToggle(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

/// Zorluk satırı. Kâbus'ta 3 yanlış hakkı olduğu yazılır; Zen açıkken Kâbus
/// seçilemez.
class _DifficultyRow extends StatelessWidget {
  const _DifficultyRow({
    required this.difficulty,
    required this.enabled,
    required this.onTap,
  });

  final Difficulty difficulty;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final note = difficulty != Difficulty.nightmare
        ? null
        : enabled
        ? '${GameState.nightmareMistakes} yanlış hakkın var'
        : 'Zen modunda oynanamaz';
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 15),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        difficulty.label,
                        style: AppText.body(18, weight: FontWeight.w600),
                      ),
                      if (note != null)
                        Text(
                          note,
                          style: AppText.body(13, color: AppColors.inkSoft),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 26, color: AppColors.navy),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
