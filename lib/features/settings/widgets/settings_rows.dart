import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/content_column.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/square_toggle.dart';

TextStyle get _titleStyle =>
    AppText.body(16, weight: FontWeight.w500, height: 1.25);
TextStyle get _subtitleStyle =>
    AppText.body(13, color: AppColors.inkSoft, height: 1.3);

/// İkon kutusu genişliği + boşluk; satır ayırıcılar bu kadar içeriden başlar.
const _iconBox = 36.0;
const _iconGap = 14.0;

/// Bir ayar kategorisinin kendi sayfası: geri düğmesi, büyük başlık, içerik.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  /// [page]'i ayarların üstüne açar.
  static Future<void> open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return ContentColumn(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: _BackButton(
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(height: 16),
                ScreenHeader(title: title),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Geri',
      child: Semantics(
        button: true,
        child: Material(
          color: AppColors.navySoft,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 40,
              child: Icon(Icons.arrow_back, size: 22, color: AppColors.navy),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kart içinde satırlar; aralarında ikonun hizasından başlayan ince çizgi.
/// [label] verilirse kartın üstünde küçük bir başlık olur.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.label, required this.rows, this.footer});

  final String? label;
  final List<Widget> rows;

  /// Kartın altında açıklama metni.
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null) SectionLabel(label!),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: _iconBox + _iconGap),
                      child: Rule(),
                    ),
                  rows[i],
                ],
              ],
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
              child: Text(footer!, style: _subtitleStyle),
            ),
        ],
      ),
    );
  }
}

/// Açık vurgulu yuvarlak kare içinde ayar ikonu.
class SettingsIconTile extends StatelessWidget {
  const SettingsIconTile(this.icon, {super.key, this.danger = false});

  final IconData icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _iconBox,
      height: _iconBox,
      decoration: BoxDecoration(
        color: danger ? AppColors.accentSoft : AppColors.navySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        icon,
        size: 20,
        color: danger ? AppColors.accent : AppColors.navy,
      ),
    );
  }
}

class SettingsToggleRow extends StatelessWidget {
  const SettingsToggleRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    // Ekran okuyucu başlığı ve anahtarı tek öğe olarak okusun.
    return MergeSemantics(
      child: SettingsRow(
        icon: icon,
        onTap: () => onChanged(!value),
        title: title,
        subtitle: subtitle,
        trailing: SquareToggle(value: value, onChanged: onChanged),
      ),
    );
  }
}

/// Başka bir sayfaya giden satır (sağda ok).
class SettingsLinkRow extends StatelessWidget {
  const SettingsLinkRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: SettingsRow(
        icon: icon,
        onTap: onTap,
        title: title,
        subtitle: subtitle,
        trailing: Icon(Icons.chevron_right, size: 24, color: AppColors.muted),
      ),
    );
  }
}

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// Geri alınamaz işlem satırı: kırmızı ikon ve başlık.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            SettingsIconTile(icon, danger: danger),
            const SizedBox(width: _iconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: danger
                        ? _titleStyle.copyWith(color: AppColors.accent)
                        : _titleStyle,
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: _subtitleStyle),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Altta kısa bilgi mesajı.
void showSettingsMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text, style: AppText.body(15, color: AppColors.onInk)),
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
}
