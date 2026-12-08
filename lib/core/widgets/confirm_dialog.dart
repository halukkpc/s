import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'common.dart';

/// Başlık, açıklama ve iki butonlu onay penceresi. Onaylanırsa true döner.
/// [destructive] ise onay butonu kırmızıdır (silme gibi geri alınamaz işler).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Vazgeç',
  bool destructive = false,
}) async =>
    await showChoiceDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
    ) ??
    false;

/// İki seçenekli pencere: sağdaki (vurgulu) seçilirse true, soldaki seçilirse
/// false, pencere dışına dokunularak kapatılırsa null döner.
Future<bool?> showChoiceDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Vazgeç',
  bool destructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppText.title(24)),
            const SizedBox(height: 12),
            Text(
              message,
              style: AppText.body(15, color: AppColors.inkSoft, height: 1.45),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlineButton(
                    label: cancelLabel,
                    height: 52,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Material(
                    color: destructive ? AppColors.accent : AppColors.navy,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(dialogContext).pop(true),
                      child: SizedBox(
                        height: 52,
                        child: Center(
                          child: Text(
                            confirmLabel,
                            textAlign: TextAlign.center,
                            style: AppText.body(
                              confirmLabel.length > 10 ? 15 : 18,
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
            ),
          ],
        ),
      ),
    ),
  );
}
