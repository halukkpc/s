import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../reminder/reminder_service.dart';
import '../techniques/techniques_screen.dart';
import '../tutorial/how_to_play_screen.dart';
import 'pages/appearance_settings_page.dart';
import 'pages/data_settings_page.dart';
import 'pages/game_settings_page.dart';
import 'pages/reminder_settings_page.dart';
import 'settings_controller.dart';
import 'widgets/settings_rows.dart';

/// Ayarlar ana sayfası: kategoriler (her biri kendi sayfasında açılır; alt
/// satırda o kategorinin şu anki durumu özetlenir) ve en altta, menü dışında,
/// ortalanmış Hakkında yazısı (sürüm ve lisanslar).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final version = ref.watch(appVersionProvider);
    final blocked =
        s.dailyReminder &&
        ref.watch(notificationsAllowedProvider).value == false;

    void open(Widget page) => SettingsPage.open(context, page);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenHeader(title: 'Ayarlar'),
            SettingsGroup(
              rows: [
                SettingsLinkRow(
                  icon: Icons.grid_on,
                  title: 'Oyun',
                  subtitle: 'Hatalar, vurgulama, titreşim, ses, süre',
                  onTap: () => open(const GameSettingsPage()),
                ),
                SettingsLinkRow(
                  icon: Icons.palette_outlined,
                  title: 'Görünüm',
                  subtitle:
                      'Tema: ${themeModeLabels[s.themeMode]} · '
                      'Rakam: ${s.digitSize.label}',
                  onTap: () => open(const AppearanceSettingsPage()),
                ),
                SettingsLinkRow(
                  icon: s.dailyReminder
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  title: 'Hatırlatma',
                  subtitle: blocked
                      ? 'Bildirimler telefonda kapalı'
                      : s.dailyReminder
                      ? 'Her gün saat ${s.reminderLabel}'
                      : 'Kapalı',
                  onTap: () => open(const ReminderSettingsPage()),
                ),
              ],
            ),
            SettingsGroup(
              rows: [
                SettingsLinkRow(
                  icon: Icons.help_outline,
                  title: 'Yardım',
                  subtitle: 'Nasıl oynanır, kurallar ve kontroller',
                  onTap: () => open(const HowToPlayScreen()),
                ),
                SettingsLinkRow(
                  icon: Icons.school_outlined,
                  title: 'Teknikler',
                  subtitle: 'Çözüm yolları, örnek tahtalarla',
                  onTap: () => open(const TechniquesScreen()),
                ),
                SettingsLinkRow(
                  icon: Icons.storage_outlined,
                  title: 'Veriler',
                  subtitle: 'Kayıtlar ve sıfırlama',
                  onTap: () => open(const DataSettingsPage()),
                ),
              ],
            ),
            // Hakkında: menülerin altında, menü dışında düz yazı.
            const SizedBox(height: 12),
            _About(version: version),
          ],
        ),
      ),
    );
  }
}

/// "Sudoku · Sürüm 1.2.3" ve altında "Lisanslar" bağlantısı.
class _About extends StatelessWidget {
  const _About({required this.version});

  final String? version;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          version == null ? 'Sudoku' : 'Sudoku · Sürüm $version',
          textAlign: TextAlign.center,
          style: AppText.body(13.5, color: AppColors.muted),
        ),
        TextButton(
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Sudoku',
            applicationVersion: version,
          ),
          style: TextButton.styleFrom(foregroundColor: AppColors.navy),
          child: Text(
            'Lisanslar',
            style: AppText.body(
              13.5,
              weight: FontWeight.w600,
              color: AppColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}
