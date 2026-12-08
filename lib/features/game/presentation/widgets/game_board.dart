import 'dart:math' as math;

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

class GameBoard extends ConsumerStatefulWidget {
  const GameBoard({super.key, required this.size});

  final double size;

  @override
  ConsumerState<GameBoard> createState() => _GameBoardState();
}

class _GameBoardState extends ConsumerState<GameBoard>
    with SingleTickerProviderStateMixin {
  static const _border = 2.0;

  /// Parlama dalgasının toplam süresi; uzak hücreler biraz gecikir.
  late final _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  /// Parlayan hücreler ve dalganın çıktığı hücre.
  Set<int> _flashCells = const {};
  int _flashOrigin = 0;

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  /// Bir satır/sütun/kutu doğru tamamlanınca o hücreleri parlatır; bulmaca
  /// bitince tüm tahta parlar. Zen'de ve "Hataları göster" kapalıyken
  /// parlamaz: yoksa parlamaması yanlışlığı ele verirdi.
  void _onChange(GameState? prev, GameState? next) {
    if (prev == null || next == null) return;
    if (!identical(prev.session, next.session)) return;
    if (identical(prev.values, next.values) || next.selected < 0) return;
    if (next.session.zen || !ref.read(settingsProvider).showErrors) return;

    bool solved(GameState s, List<int> unit) =>
        unit.every((i) => s.values[i] == s.puzzle.solution[i]);

    final cells = <int>{};
    if (next.completed && !prev.completed) {
      cells.addAll(List.generate(81, (i) => i));
    } else {
      for (final unit in unitsOf(next.selected)) {
        if (solved(next, unit) && !solved(prev, unit)) cells.addAll(unit);
      }
    }
    if (cells.isEmpty) return;
    setState(() {
      _flashCells = cells;
      _flashOrigin = next.selected;
    });
    _flash.forward(from: 0);
  }

  /// Hücrenin o anki parlama gücü (0–1): kaynaktan uzaklaştıkça geç başlar.
  double _glow(int i) {
    if (!_flash.isAnimating || !_flashCells.contains(i)) return 0;
    final dr = Sudoku.row(i) - Sudoku.row(_flashOrigin);
    final dc = Sudoku.col(i) - Sudoku.col(_flashOrigin);
    final delay = math.sqrt(dr * dr + dc * dc) / 12 * 0.45;
    final t = ((_flash.value - delay) / 0.55).clamp(0.0, 1.0);
    return math.sin(t * math.pi);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<GameState?>(gameControllerProvider, _onChange);
    final game = ref.watch(gameControllerProvider)!;
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(gameControllerProvider.notifier);
    final size = widget.size;
    final cell = (size - _border * 2) / 9;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cell,
        border: Border.all(color: AppColors.boardFrame, width: _border),
      ),
      child: ClipRect(
        child: Stack(
          children: [
            CustomPaint(
              foregroundPainter: GridLinesPainter(
                divisions: 9,
                thickColor: AppColors.boardFrame,
                thickWidth: 2,
              ),
              child: AnimatedBuilder(
                animation: _flash,
                builder: (context, _) => Column(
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
                              glow: _glow(r * 9 + c),
                              onTap: controller.tapCell,
                            ),
                        ],
                      ),
                  ],
                ),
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
                        Text('Duraklatıldı', style: AppText.title(24)),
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
    required this.glow,
    required this.onTap,
  });

  final int index;
  final double size;
  final GameState game;
  final AppSettings settings;
  final ValueChanged<int> onTap;

  /// Tamamlanma parlaması (0 = yok, 1 = en parlak).
  final double glow;

  @override
  Widget build(BuildContext context) {
    final sel = game.selected;
    final value = game.values[index];
    final isSelected = sel == index;

    var background = AppColors.cell;
    // Sabit rakam varsa seçim olmasa da o rakam tahtada vurgulanır.
    final focus = game.focusDigit;
    if (isSelected) {
      background = AppColors.selected;
    } else if ((settings.highlightSameDigits || game.brush != 0) &&
        focus != 0 &&
        value == focus) {
      background = AppColors.sameDigit;
    } else if (sel >= 0 && Sudoku.isPeer(index, sel)) {
      background = AppColors.highlight;
    }

    if (glow > 0) {
      background = Color.alphaBlend(
        AppColors.navy.withValues(alpha: 0.42 * glow),
        background,
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: _semanticLabel(value),
      excludeSemantics: true,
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

  /// Ekran okuyucu için: "Satır 3, sütun 5, kutu 2. 7, yanlış" ya da
  /// "Satır 1, sütun 1, kutu 1. Boş, notlar: 2, 7".
  String _semanticLabel(int value) {
    final where =
        'Satır ${Sudoku.row(index) + 1}, sütun ${Sudoku.col(index) + 1}, '
        'kutu ${Sudoku.box(index) + 1}';
    final String what;
    if (value != 0) {
      final wrong =
          game.showErrors(setting: settings.showErrors) && game.isWrong(index);
      what = [
        '$value',
        if (game.isGiven(index)) 'verilen',
        if (wrong) 'yanlış',
      ].join(', ');
    } else {
      final notes = game.notesOf(index);
      what = notes.isEmpty ? 'Boş' : 'Boş, notlar: ${notes.join(', ')}';
    }
    final hint = game.pendingHint?.cell == index ? ', ipucu burada' : '';
    return '$where. $what$hint';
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
              weight: given ? FontWeight.w500 : FontWeight.w400,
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
          style: AppText.body(
            size * 0.24,
            color: AppColors.muted,
            height: 1.15,
          ),
        ),
      ),
    );
  }
}
