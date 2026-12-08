import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../reminder/reminder_service.dart';
import '../settings_controller.dart';
import '../widgets/settings_rows.dart';

/// Hatırlatma: günlük bildirim ve saati.
class ReminderSettingsPage extends ConsumerWidget {
  const ReminderSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    // Açık görünüp bildirimleri telefon ayarlarından kapatılmışsa uyar.
    final blocked =
        s.dailyReminder &&
        ref.watch(notificationsAllowedProvider).value == false;

    return SettingsPage(
      title: 'Hatırlatma',
      children: [
        SettingsGroup(
          footer:
              'Bildirim birkaç dakika gecikebilir. Telefonun ayarlarından '
              'bildirimleri kapatırsan hatırlatma gelmez.',
          rows: [
            SettingsToggleRow(
              icon: s.dailyReminder
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
              title: 'Günlük hatırlatma',
              subtitle: s.dailyReminder
                  ? 'Her gün saat ${s.reminderLabel}'
                  : 'Günün bulmacası için bildirim',
              value: s.dailyReminder,
              onChanged: (v) => _toggleReminder(context, ref, v),
            ),
            if (s.dailyReminder)
              Semantics(
                button: true,
                child: SettingsRow(
                  icon: Icons.schedule,
                  title: 'Saat',
                  subtitle: 'Bildirimin geleceği saat',
                  onTap: () => _pickReminderTime(context, ref),
                  trailing: Text(
                    s.reminderLabel,
                    style:
                        AppText.body(
                          16,
                          weight: FontWeight.w600,
                          color: AppColors.navy,
                        ).copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ),
            if (blocked)
              const SettingsRow(
                icon: Icons.notifications_paused_outlined,
                title: 'Bildirimler kapalı',
                subtitle:
                    'Telefon ayarlarından bu uygulamanın bildirimlerini '
                    'açmadıkça hatırlatma gelmez.',
                danger: true,
              ),
          ],
        ),
      ],
    );
  }
}

const _failedMessage = 'Hatırlatma kurulamadı. Lütfen tekrar dene.';

/// Hatırlatmayı açar/kapatır; izin verilmezse ya da kurulum başarısız olursa
/// kullanıcıya söyler. Ayar yalnızca işlem başarılıysa değişir.
Future<void> _toggleReminder(
  BuildContext context,
  WidgetRef ref,
  bool value,
) async {
  bool ok;
  try {
    ok = await ref.read(settingsProvider.notifier).setDailyReminder(value);
  } on Object catch (e) {
    debugPrint('Hatırlatma değiştirilemedi: $e');
    if (context.mounted) showSettingsMessage(context, _failedMessage);
    return;
  }
  if (!context.mounted) return;
  // İzin az önce verilmiş olabilir; uyarı durumu yenilensin.
  ref.invalidate(notificationsAllowedProvider);
  if (!ok) {
    showSettingsMessage(
      context,
      'Bildirim izni verilmedi. Cihaz ayarlarından açabilirsin.',
    );
  } else if (value) {
    showSettingsMessage(
      context,
      'Her gün ${ref.read(settingsProvider).reminderLabel} için hatırlatma kuruldu',
    );
  }
}

/// 24 saatlik saat seçici; seçilen saat kurulur ve kaydedilir.
Future<void> _pickReminderTime(BuildContext context, WidgetRef ref) async {
  final s = ref.read(settingsProvider);
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute),
    helpText: 'Hatırlatma saati',
    cancelText: 'Vazgeç',
    confirmText: 'Kaydet',
    initialEntryMode: TimePickerEntryMode.dial,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
  );
  if (picked == null) return;
  try {
    await ref
        .read(settingsProvider.notifier)
        .setReminderTime(picked.hour, picked.minute);
  } on Object catch (e) {
    debugPrint('Hatırlatma saati değiştirilemedi: $e');
    if (context.mounted) showSettingsMessage(context, _failedMessage);
  }
}
