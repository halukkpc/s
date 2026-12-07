import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/common.dart';
import '../../../../core/widgets/painters.dart';
import '../../../settings/settings_controller.dart';
import '../../application/game_controller.dart';
import '../../application/game_state.dart';
import '../../domain/sudoku.dart';

class GameBoard extends ConsumerWidget {
  const GameBoard({super.key, required this.size});

  final double size;

  static const _border = 3.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameControllerProvider)!;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final cell = (size - _border * 2) / 9;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cell,
        border: Border.all(color: AppColors.ink, width: _border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Stack(
          children: [
            CustomPaint(
              foregroundPainter: const GridLinesPainter(divisions: 9),
              child: Column(
                children: [
                  for (var r = 0; r < 9; r++)
                    Row(
                      children: [
                        for (var c = 0; c < 9; c++)
                          _Cell(
                            index: r * 9 + c,
                            size: cell,
                            game: game,
                            settings: settings,
                            onTap: controller.select,
                          ),
                      ],
                    ),
                ],
              ),
            ),
            if (game.paused)
              Positioned.fill(
                child: ColoredBox(
                  color: AppColors.cell,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Duraklatıldı', style: AppText.heading(24)),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: 180,
                          child: PrimaryButton(
                            label: 'Devam et',
                            centered: true,
                            onPressed: controller.resume,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.index,
    required this.size,
    required this.game,
    required this.settings,
    required this.onTap,
  });

  final int index;
  final double size;
  final GameState game;
  final AppSettings settings;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final sel = game.selected;
    final value = game.values[index];
    final isSelected = sel == index;

    var background = AppColors.cell;
    if (isSelected) {
      background = AppColors.selected;
    } else if (sel >= 0) {
      final selValue = game.selectedValue;
      if (settings.highlightSameDigits && selValue != 0 && value == selValue) {
        background = AppColors.sameDigit;
      } else if (Sudoku.isPeer(index, sel)) {
        background = AppColors.highlight;
      }
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          'Satır ${Sudoku.row(index) + 1}, sütun ${Sudoku.col(index) + 1}'
          '${value == 0 ? ', boş' : ', $value'}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(index),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            border: isSelected
                ? Border.all(color: AppColors.selectedBorder, width: 1.5)
                : null,
          ),
          child: value != 0 ? _digit(value) : _notes(),
        ),
      ),
    );
  }

  Widget _digit(int value) {
    final given = game.isGiven(index);
    final wrong =
        game.showErrors(setting: settings.showErrors) && game.isWrong(index);
    final color = given
        ? AppColors.ink
        : wrong
        ? AppColors.accent
        : AppColors.userDigit;
    return Center(
      child: Text(
        '$value',
        style:
            AppText.digit(
              size * 0.52 * settings.digitSize.scale,
              weight: given ? FontWeight.w600 : FontWeight.w400,
              color: color,
            ).copyWith(
              decoration: wrong ? TextDecoration.underline : null,
              decorationColor: AppColors.accent,
              decorationThickness: 2,
            ),
      ),
    );
  }

  Widget? _notes() {
    final notes = game.notesOf(index);
    if (notes.isEmpty) return null;
    final lines = [
      for (var i = 0; i < notes.length; i += 3) notes.skip(i).take(3).join(' '),
    ];
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.only(top: size * 0.08),
        child: Text(
          lines.join('\n'),
          textAlign: TextAlign.center,
          style: AppText.mono(
            size * 0.24,
            color: AppColors.muted,
            height: 1.15,
          ),
        ),
      ),
    );
  }
}
