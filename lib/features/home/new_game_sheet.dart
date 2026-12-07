import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/square_toggle.dart';
import '../game/domain/difficulty.dart';
import '../game/presentation/game_launcher.dart';

Future<void> showNewGameSheet(BuildContext context, WidgetRef ref) {
  var zen = false;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
    ),
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Yeni oyun', style: AppText.heading(26)),
              const SizedBox(height: 4),
              Text('Bir zorluk seviyesi seç', style: AppText.mono(12)),
              const SizedBox(height: 14),
              const Rule(),
              _ZenRow(
                value: zen,
                onChanged: (v) => setSheetState(() => zen = v),
              ),
              const Rule(thickness: 1.5),
              for (final d in Difficulty.values)
                Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      GameLauncher.openNew(context, ref, d, zen: zen);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: AppColors.ink, width: 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(d.label, style: AppText.heading(20)),
                          ),
                          const Icon(Icons.arrow_forward, size: 20),
                        ],
                      ),
                    ),
                  ),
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
                    style: AppText.body(19, weight: FontWeight.w600),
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
