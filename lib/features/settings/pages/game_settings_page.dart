import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../settings_controller.dart';
import '../widgets/settings_rows.dart';

/// Oyun: tahtadaki yardımlar ve sayaç.
class GameSettingsPage extends ConsumerWidget {
  const GameSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final c = ref.read(settingsProvider.notifier);

    return SettingsPage(
      title: 'Oyun',
      children: [
        SettingsGroup(
          label: 'Tahta',
          rows: [
            SettingsToggleRow(
              icon: Icons.error_outline,
              title: 'Hataları göster',
              subtitle: 'Yanlış rakamın altı çizilir',
              value: s.showErrors,
              onChanged: c.setShowErrors,
            ),
            SettingsToggleRow(
              icon: Icons.center_focus_strong_outlined,
              title: 'Aynı rakamları vurgula',
              subtitle: 'Seçili rakam tahtada işaretlenir',
              value: s.highlightSameDigits,
              onChanged: c.setHighlightSameDigits,
            ),
            SettingsToggleRow(
              icon: Icons.edit_note,
              title: 'Notları otomatik temizle',
              subtitle: 'Yerleşen rakam notlardan silinir',
              value: s.autoClearNotes,
              onChanged: c.setAutoClearNotes,
            ),
          ],
        ),
        SettingsGroup(
          label: 'Dokunma',
          rows: [
            SettingsToggleRow(
              icon: Icons.vibration,
              title: 'Titreşim',
              subtitle: 'Rakam girişinde, hatada ve bitişte',
              value: s.haptics,
              onChanged: c.setHaptics,
            ),
            SettingsToggleRow(
              icon: Icons.volume_up_outlined,
              title: 'Ses',
              subtitle: 'Rakam ve not girişinde tıklama sesi',
              value: s.sound,
              onChanged: c.setSound,
            ),
          ],
        ),
        SettingsGroup(
          label: 'Süre',
          footer: 'Zen modunda süre hiç tutulmaz.',
          rows: [
            SettingsToggleRow(
              icon: Icons.timer_outlined,
              title: 'Süreyi göster',
              subtitle: 'Kapalıyken süre yine kaydedilir',
              value: s.showTimer,
              onChanged: c.setShowTimer,
            ),
          ],
        ),
      ],
    );
  }
}
