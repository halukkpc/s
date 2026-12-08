import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/common.dart';
import '../../archive/daily_records.dart';
import '../../game/application/game_controller.dart';
import '../../stats/game_history.dart';
import '../widgets/settings_rows.dart';

/// Veriler: cihazda tutulan kayıtlar ve sıfırlama.
class DataSettingsPage extends ConsumerWidget {
  const DataSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gameHistoryProvider).length;
    final days = ref.watch(dailyRecordsProvider).length;

    return SettingsPage(
      title: 'Veriler',
      children: [
        SettingsGroup(
          label: 'Cihazda kayıtlı',
          footer:
              'Kayıtlar yalnızca bu cihazda tutulur, hiçbir yere gönderilmez.',
          rows: [
            SettingsRow(
              icon: Icons.emoji_events_outlined,
              title: 'Bitirilen oyun',
              subtitle: 'İstatistiklerde kullanılır',
              trailing: _Count(games),
            ),
            SettingsRow(
              icon: Icons.calendar_month_outlined,
              title: 'Çözülen günlük bulmaca',
              subtitle: 'Arşiv ve seriler',
              trailing: _Count(days),
            ),
          ],
        ),
        SettingsGroup(
          rows: [
            Semantics(
              button: true,
              child: SettingsRow(
                icon: Icons.delete_outline,
                title: 'Verileri sıfırla',
                subtitle: 'İstatistikler, arşiv ve yarım oyun silinir',
                danger: true,
                onTap: () => _confirmReset(context, ref),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value);

  final int value;

  @override
  Widget build(BuildContext context) => Text(
    '$value',
    style: AppText.body(
      16,
      weight: FontWeight.w600,
      color: AppColors.navy,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
  );
}

/// Onay alındıktan sonra oyun verilerini siler; ayarlar korunur.
Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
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
            Text('Veriler silinsin mi?', style: AppText.title(24)),
            const SizedBox(height: 12),
            Text(
              'Çözdüğün bulmacalar, istatistiklerin, arşiv kayıtların ve '
              'yarım kalan oyunun silinir. Ayarların korunur.\n\n'
              'Bu işlem geri alınamaz.',
              style: AppText.body(15, color: AppColors.inkSoft, height: 1.45),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlineButton(
                    label: 'Vazgeç',
                    height: 52,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Material(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(dialogContext).pop(true),
                      child: SizedBox(
                        height: 52,
                        child: Center(
                          child: Text(
                            'Sil',
                            style: AppText.body(
                              18,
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
  if (confirmed != true || !context.mounted) return;

  ref.read(gameControllerProvider.notifier).discard();
  ref.read(dailyRecordsProvider.notifier).clear();
  ref.read(gameHistoryProvider.notifier).clear();

  showSettingsMessage(context, 'Veriler silindi');
}
