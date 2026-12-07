import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/tr_date.dart';
import '../../../core/widgets/common.dart';
import '../../settings/settings_controller.dart';
import '../application/game_controller.dart';
import '../application/game_state.dart';
import 'widgets/game_action_bar.dart';
import 'widgets/game_board.dart';
import 'widgets/number_pad.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Uygulama arka plana geçince süre dursun.
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameControllerProvider.notifier).resume();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _pause() => ref.read(gameControllerProvider.notifier).pause();

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      gameControllerProvider.select((g) => g?.completed ?? false),
      (previous, next) {
        final game = ref.read(gameControllerProvider);
        if (next && previous == false && game != null) _showCompleted(game);
      },
    );

    final game = ref.watch(gameControllerProvider);
    if (game == null) return const Scaffold();
    final showTimer = ref.watch(settingsProvider.select((s) => s.showTimer));

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _pause();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                _Header(game: game, showTimer: showTimer && !game.session.zen),
                const SizedBox(height: 10),
                const Rule(),
                if (game.session.zen)
                  const SizedBox(height: 24)
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      children: [
                        Text(
                          '${game.filledCount}/81 dolu',
                          style: AppText.mono(12.5),
                        ),
                        const Spacer(),
                        Text(
                          game.notesMode ? 'Not modu' : 'Sayı modu',
                          style: AppText.mono(12.5),
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      const below =
                          16 +
                          GameActionBar.height +
                          16 +
                          NumberPad.height +
                          12;
                      final size = math.min(c.maxWidth, c.maxHeight - below);
                      return Column(
                        children: [
                          SizedBox.square(
                            dimension: size,
                            child: GameBoard(size: size),
                          ),
                          const SizedBox(height: 16),
                          const GameActionBar(),
                          const SizedBox(height: 16),
                          const NumberPad(),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCompleted(GameState game) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.ink, width: 2.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                game.session.zen ? 'TAMAMLANDI' : 'TEBRİKLER',
                style: AppText.display(40),
              ),
              const SizedBox(height: 8),
              const Rule(),
              const SizedBox(height: 14),
              if (game.session.zen)
                Text(
                  'Bulmacayı kendi temponda bitirdin.',
                  style: AppText.body(16),
                )
              else ...[
                Text(
                  '${game.session.title} tamamlandı.',
                  style: AppText.body(16),
                ),
                const SizedBox(height: 6),
                Text(
                  'Süre ${formatClock(game.elapsedSeconds)} · ${game.mistakes} hata',
                  style: AppText.mono(13),
                ),
              ],
              const SizedBox(height: 22),
              PrimaryButton(
                label: 'Ana sayfa',
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.game, required this.showTimer});

  final GameState game;
  final bool showTimer;

  static const _sideWidth = 100.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        SizedBox(
          width: _sideWidth,
          child: Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Geri',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, size: 26),
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(game.session.title, style: AppText.heading(21)),
              ),
              const SizedBox(height: 2),
              Text(
                game.session.subtitle,
                style: AppText.mono(11.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        SizedBox(
          width: _sideWidth,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (showTimer)
                Text(
                  formatClock(game.elapsedSeconds),
                  style: AppText.mono(
                    16,
                    weight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              // Zen'de süre olmadığı için duraklatmaya da gerek yok.
              if (!game.session.zen)
                IconButton(
                  tooltip: game.paused ? 'Devam et' : 'Duraklat',
                  visualDensity: VisualDensity.compact,
                  onPressed: game.completed
                      ? null
                      : ref.read(gameControllerProvider.notifier).togglePause,
                  icon: Icon(
                    game.paused ? Icons.play_arrow : Icons.pause,
                    size: 24,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
