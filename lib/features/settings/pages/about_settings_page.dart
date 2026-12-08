import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../settings_controller.dart';
import '../widgets/settings_rows.dart';

/// Hakkında: sürüm ve lisanslar.
class AboutSettingsPage extends ConsumerWidget {
  const AboutSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider);

    return SettingsPage(
      title: 'Hakkında',
      children: [
        SettingsGroup(
          rows: [
            SettingsRow(
              icon: Icons.info_outline,
              title: 'Sudoku',
              subtitle: version == null
                  ? 'Sürüm bilgisi yok'
                  : 'Sürüm $version',
            ),
            SettingsLinkRow(
              icon: Icons.description_outlined,
              title: 'Lisanslar',
              subtitle: 'Yazı tipleri ve açık kaynak paketler',
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Sudoku',
                applicationVersion: version,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
