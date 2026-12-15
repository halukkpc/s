import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';

/// Ana ekrandaki "Satın al" penceresi. Satın alma henüz bağlı değil: ne
/// satılacağı belirlenince bu pencere ürünleri ve fiyatları gösterecek.
Future<void> showBuySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.workspace_premium, size: 40, color: AppColors.accent),
            const SizedBox(height: 10),
            Text(
              'Satın al',
              textAlign: TextAlign.center,
              style: AppText.title(26),
            ),
            const SizedBox(height: 6),
            Text(
              'Satın alma seçenekleri yakında burada olacak.',
              textAlign: TextAlign.center,
              style: AppText.body(15, color: AppColors.inkSoft),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Tamam',
              centered: true,
              height: 52,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}
