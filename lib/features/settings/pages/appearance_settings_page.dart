import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/segmented_picker.dart';
import '../settings_controller.dart';
import '../widgets/settings_rows.dart';

/// Kısa etiketler; ana listedeki özet de bunları kullanır.
const themeModeLabels = {
  ThemeMode.system: 'Sistem',
  ThemeMode.light: 'Açık',
  ThemeMode.dark: 'Koyu',
};

/// Görünüm: tema ve rakam boyutu.
class AppearanceSettingsPage extends ConsumerWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final c = ref.read(settingsProvider.notifier);

    return SettingsPage(
      title: 'Görünüm',
      children: [
        SettingsGroup(
          label: 'Tema',
          rows: [_ThemeSection(value: s.themeMode, onChanged: c.setThemeMode)],
        ),
        SettingsGroup(
          label: 'Tahta',
          rows: [
            _DigitSizeSection(value: s.digitSize, onChanged: c.setDigitSize),
          ],
        ),
      ],
    );
  }
}

class _ThemeSection extends StatelessWidget {
  const _ThemeSection({required this.value, required this.onChanged});

  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SettingsRow(
            icon: Icons.dark_mode_outlined,
            title: 'Tema',
            subtitle: 'Sistem, telefonun ayarını izler',
          ),
          SegmentedPicker<ThemeMode>(
            values: const [ThemeMode.system, ThemeMode.light, ThemeMode.dark],
            selected: value,
            onChanged: onChanged,
            height: 44,
            itemBuilder: (context, mode, selected) => Text(
              themeModeLabels[mode]!,
              style: AppText.body(
                15,
                weight: FontWeight.w600,
                color: selected ? AppColors.onInk : AppColors.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rakam boyutu seçici ve altında tahtadan bir parça olarak canlı önizleme.
class _DigitSizeSection extends StatelessWidget {
  const _DigitSizeSection({required this.value, required this.onChanged});

  final DigitSize value;
  final ValueChanged<DigitSize> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SettingsRow(
            icon: Icons.format_size,
            title: 'Rakam boyutu',
            subtitle: 'Tahtadaki rakamların büyüklüğü',
          ),
          SegmentedPicker<DigitSize>(
            values: DigitSize.values,
            selected: value,
            onChanged: onChanged,
            height: 44,
            itemBuilder: (context, size, selected) => Text(
              size.label,
              style: AppText.body(
                15,
                weight: FontWeight.w600,
                color: selected ? AppColors.onInk : AppColors.navy,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ExcludeSemantics(child: _DigitPreview(scale: value.scale)),
        ],
      ),
    );
  }
}

/// Tahtanın bir satırına benzeyen önizleme: verilen rakamlar koyu,
/// oyuncunun yazdığı vurgulu, seçili hücre işaretli.
class _DigitPreview extends StatelessWidget {
  const _DigitPreview({required this.scale});

  final double scale;

  static const _digits = [5, 3, 0, 0, 7, 0, 0, 0, 9];
  static const _user = {2: 4, 5: 1, 6: 6};
  static const _selectedIndex = 2;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const border = 2.0;
        final cell = (c.maxWidth - border * 2) / _digits.length;
        return Container(
          height: cell + border * 2,
          decoration: BoxDecoration(
            color: AppColors.cell,
            border: Border.all(color: AppColors.boardFrame, width: border),
          ),
          child: Row(
            children: [
              for (var i = 0; i < _digits.length; i++)
                Container(
                  width: cell,
                  height: cell,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == _selectedIndex ? AppColors.selected : null,
                    border: i == 0
                        ? null
                        : Border(
                            left: BorderSide(
                              color: i % 3 == 0
                                  ? AppColors.boardFrame
                                  : AppColors.gridLine,
                              width: i % 3 == 0 ? 2 : 1,
                            ),
                          ),
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 150),
                    style: AppText.digit(
                      cell * 0.52 * scale,
                      weight: _digits[i] != 0
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: _digits[i] != 0
                          ? AppColors.ink
                          : AppColors.userDigit,
                    ),
                    child: Text(
                      '${_digits[i] != 0 ? _digits[i] : _user[i] ?? ''}',
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
