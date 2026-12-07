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
      return _PadKey(
        semanticsLabel: zen ? '$d' : '$d, $left kaldı',
        onTap: locked || (!zen && left == 0) ? null : () => c.input(d),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$d',
              style: AppText.digit(zen ? 30 : 28, weight: FontWeight.w500),
            ),
            if (!zen) ...[
              const SizedBox(height: 3),
              Text(
                '$left kaldı',
                style: AppText.mono(9.5, color: AppColors.muted),
              ),
            ],
          ],
        ),
      );
    }

    final erase = _PadKey(
      semanticsLabel: 'Sil',
      onTap: locked ? null : c.erase,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.backspace_outlined, size: 22),
          const SizedBox(height: 4),
          Text('Sil', style: AppText.body(13, weight: FontWeight.w700)),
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
  });

  final Widget child;
  final VoidCallback? onTap;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticsLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? 0.35 : 1,
          child: Container(
            height: NumberPad._keyHeight,
            decoration: BoxDecoration(
              color: AppColors.cell,
              border: Border.all(color: AppColors.ink, width: 2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
