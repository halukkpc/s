import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/segmented_picker.dart';
import '../../core/widgets/square_toggle.dart';
import '../tutorial/how_to_play_screen.dart';
import 'settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final c = ref.read(settingsProvider.notifier);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenHeader(title: 'AYARLAR'),
            const _Section('Oyun'),
            _ToggleRow(
              title: 'Hataları göster',
              subtitle: 'Yanlış rakamın altı çizilir',
              value: s.showErrors,
              onChanged: c.setShowErrors,
            ),
            _ToggleRow(
              title: 'Aynı rakamları vurgula',
              subtitle: 'Seçili rakam tahtada işaretlenir',
              value: s.highlightSameDigits,
              onChanged: c.setHighlightSameDigits,
            ),
            _ToggleRow(
              title: 'Notları otomatik temizle',
              subtitle: 'Yerleşen rakam notlardan silinir',
              value: s.autoClearNotes,
              onChanged: c.setAutoClearNotes,
            ),
            _ToggleRow(
              title: 'Süreyi göster',
              subtitle: 'Kapalıyken süre yine kaydedilir',
              value: s.showTimer,
              onChanged: c.setShowTimer,
            ),
            const _Section('Görünüm'),
            Text('Rakam boyutu', style: _titleStyle),
            const SizedBox(height: 10),
            SegmentedPicker<DigitSize>(
              values: DigitSize.values,
              selected: s.digitSize,
              onChanged: c.setDigitSize,
              itemBuilder: (context, size, selected) {
                final color = selected ? AppColors.onInk : AppColors.ink;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '7',
                      style: AppText.digit(
                        size == DigitSize.large ? 24 : 17,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      size.label,
                      style: AppText.body(
                        15,
                        weight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                  ],
                );
              },
            ),
            const _Section('Hatırlatma'),
            _ToggleRow(
              title: 'Günlük hatırlatma',
              subtitle: 'Her gün 09:00 · yeni bulmaca çıkınca',
              value: s.dailyReminder,
              onChanged: c.setDailyReminder,
            ),
            const _Section('Yardım'),
            _LinkRow(
              title: 'Nasıl oynanır',
              subtitle: 'Kurallar ve kontroller',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HowToPlayScreen(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final _titleStyle = AppText.body(19, weight: FontWeight.w600);
final _subtitleStyle = AppText.body(13.5, color: AppColors.inkSoft);

class _Section extends StatelessWidget {
  const _Section(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 30, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: AppText.mono(13, weight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Rule(),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return _RowFrame(
      onTap: () => onChanged(!value),
      title: title,
      subtitle: subtitle,
      trailing: SquareToggle(value: value, onChanged: onChanged),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _RowFrame(
      onTap: onTap,
      title: title,
      subtitle: subtitle,
      trailing: const Icon(Icons.arrow_forward, size: 22),
    );
  }
}

class _RowFrame extends StatelessWidget {
  const _RowFrame({
    required this.onTap,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  final VoidCallback onTap;
  final String title;
  final String subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.ink, width: 1)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _titleStyle),
                  const SizedBox(height: 2),
                  Text(subtitle, style: _subtitleStyle),
                ],
              ),
            ),
            const SizedBox(width: 12),
            trailing,
          ],
        ),
      ),
    );
  }
}
