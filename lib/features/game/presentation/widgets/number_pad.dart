import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../application/game_controller.dart';

/// 1–9 rakam tuşları (kalan adetle) ve Sil.
class NumberPad extends ConsumerWidget {
  const NumberPad({super.key});

  static const _keyHeight = 58.0;
  static const _gap = 10.0;
  static const height = _keyHeight * 2 + _gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameControllerProvider)!;
    final c = ref.read(gameControllerProvider.notifier);
    final locked = game.paused || game.completed;

    // Zen'de kalan sayısı gösterilmez; tuş da kilitlenmez (doğruluğu ele verirdi).
    final zen = game.session.zen;

    Widget digit(int d) {
      final left = game.remaining(d);
      final enabled = !locked && (zen || left > 0);
      final active = game.brush == d;
      return _PadKey(
        semanticsLabel: [
          '$d',
          if (!zen) left == 0 ? 'tamamlandı' : '$left kaldı',
          if (active) 'sabit',
        ].join(', '),
        active: active,
        // Sabit rakam varken başka rakama dokunmak sabitlemeyi ona taşır.
        onTap: !enabled
            ? null
            : game.brush != 0
            ? () => c.toggleBrush(d)
            : () => c.input(d),
        onLongPress: enabled ? () => c.toggleBrush(d) : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$d',
              style: AppText.digit(
                zen ? 28 : 26,
                weight: FontWeight.w500,
                color: active ? AppColors.onInk : AppColors.navy,
              ),
            ),
            if (!zen) ...[
              const SizedBox(height: 4),
              // Dokuzu da yerleşen rakamın tuşu soluk ve kilitli; altında tik.
              if (left == 0)
                Icon(Icons.check, size: 12, color: AppColors.navy)
              else
                Text(
                  '$left kaldı',
                  style: AppText.body(
                    10.5,
                    color: active ? AppColors.onInk : AppColors.muted,
                    height: 1,
                  ),
                ),
            ],
          ],
        ),
      );
    }

    final erase = _PadKey(
      semanticsLabel: 'Sil',
      tonal: true,
      onTap: locked ? null : c.erase,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.backspace_outlined, size: 22, color: AppColors.navy),
          const SizedBox(height: 4),
          Text(
            'Sil',
            style: AppText.body(
              13,
              weight: FontWeight.w600,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );

    Widget row(List<Widget> keys) => Row(
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          Expanded(child: keys[i]),
        ],
      ],
    );

    return Column(
      children: [
        row([for (var d = 1; d <= 5; d++) digit(d)]),
        const SizedBox(height: _gap),
        row([for (var d = 6; d <= 9; d++) digit(d), erase]),
      ],
    );
  }
}

class _PadKey extends StatelessWidget {
  const _PadKey({
    required this.child,
    required this.onTap,
    required this.semanticsLabel,
    this.onLongPress,
    this.tonal = false,
    this.active = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String semanticsLabel;

  /// Açık lacivert zeminli tuş (Sil).
  final bool tonal;

  /// Sabitlenmiş rakam: dolu lacivert.
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: active,
      label: semanticsLabel,
      onLongPressHint: onLongPress == null
          ? null
          : active
          ? 'Sabitlemeyi kaldır'
          : 'Rakamı sabitle',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: Opacity(
          opacity: onTap == null ? 0.35 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: NumberPad._keyHeight,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.navy
                  : tonal
                  ? AppColors.navySoft
                  : AppColors.card,
              border: tonal || active
                  ? null
                  : Border.all(color: AppColors.cardBorder),
              borderRadius: BorderRadius.circular(14),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
