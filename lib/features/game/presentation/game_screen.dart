import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/share.dart';
import '../../../core/utils/tr_date.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/content_column.dart';
import '../../settings/settings_controller.dart';
import '../../techniques/lesson_progress.dart';
import '../../../sudoku_core/logic/step.dart' show Technique;
import '../application/game_controller.dart';
import '../application/game_state.dart';
import '../application/game_tips.dart';
import '../domain/difficulty.dart';
import '../application/share_text.dart';
import 'game_launcher.dart';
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
      if (!mounted) return;
      ref.read(gameControllerProvider.notifier).resume();
      final game = ref.read(gameControllerProvider);
      if (game != null && game.mistakeLimit != null) {
        ref.read(gameTipProvider.notifier).show(GameTip.nightmare);
      }
    });
  }

  /// Son ilerlemenin (rakam ya da not değişikliği) oyun süresindeki anı.
  int _lastProgress = 0;

  /// Bu kadar saniye ilerleme olmazsa "Takıldın mı?" ipucu çıkar.
  static const stuckSeconds = 180;

  /// Oyun ipuçları (bkz. [GameTip]): ilk yanlışta, uzun süre takılınca.
  /// Oyuncu bir şey yazınca açık ipucu kapanır.
  void _tips(GameState? prev, GameState? next) {
    if (next == null) return;
    final tips = ref.read(gameTipProvider.notifier);
    if (prev == null || !identical(prev.session, next.session)) {
      _lastProgress = next.elapsedSeconds;
      tips.dismiss();
      return;
    }
    if (!listEquals(next.values, prev.values) ||
        !listEquals(next.notes, prev.notes)) {
      _lastProgress = next.elapsedSeconds;
      tips.dismiss();
    }
    if (next.mistakes > prev.mistakes &&
        ref.read(settingsProvider).showErrors &&
        !next.session.zen) {
      tips.show(GameTip.firstMistake);
    }
    if (next.elapsedSeconds - _lastProgress >= stuckSeconds &&
        !next.paused &&
        !next.over &&
        next.pendingHint == null) {
      // Orta ve üstünde, kesişim dersi çözülmediyse önce ona yönlendirilir.
      final intersections =
          next.puzzle.difficulty.index >= Difficulty.medium.index &&
          !ref.read(lessonProgressProvider).contains(Technique.pointing) &&
          !tips.seen(GameTip.stuckIntersections);
      tips.show(intersections ? GameTip.stuckIntersections : GameTip.stuck);
      // Diğer takılma ipucu ancak bir süre daha ilerleme olmazsa çıkar.
      _lastProgress = next.elapsedSeconds;
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _pause() => ref.read(gameControllerProvider.notifier).pause();

  /// Bitişte güçlü, hatada orta, rakam/not değişince hafif titreşim.
  /// Zen'de ya da "Hataları göster" kapalıyken hata ayrıca hissettirilmez.
  /// Ses açıksa her rakam/not değişikliğinde sistem tıklama sesi çalar.
  void _haptic(GameState? prev, GameState? next) {
    final settings = ref.read(settingsProvider);
    // Yeni oyuna geçiş bir giriş değildir.
    if (prev == null ||
        next == null ||
        !identical(prev.session, next.session)) {
      return;
    }
    if (settings.sound &&
        (!listEquals(next.values, prev.values) ||
            !listEquals(next.notes, prev.notes))) {
      SystemSound.play(SystemSoundType.click);
    }
    if (!settings.haptics) return;
    if ((next.completed && !prev.completed) || (next.lost && !prev.lost)) {
      HapticFeedback.heavyImpact();
    } else if (next.mistakes > prev.mistakes &&
        settings.showErrors &&
        !next.session.zen) {
      HapticFeedback.mediumImpact();
    } else if (!listEquals(next.values, prev.values) ||
        !listEquals(next.notes, prev.notes)) {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(
      gameControllerProvider.select((g) => g?.completed ?? false),
      (previous, next) {
        final game = ref.read(gameControllerProvider);
        if (next && previous == false && game != null) _showCompleted(game);
      },
    );

    ref.listen<bool>(gameControllerProvider.select((g) => g?.lost ?? false), (
      previous,
      next,
    ) {
      final game = ref.read(gameControllerProvider);
      if (next && previous == false && game != null) _showLost(game);
    });

    ref.listen<GameState?>(gameControllerProvider, _haptic);
    ref.listen<GameState?>(gameControllerProvider, _tips);

    final game = ref.watch(gameControllerProvider);
    if (game == null) return const Scaffold();
    final showTimer = ref.watch(settingsProvider.select((s) => s.showTimer));

    // Yatay tablette tahta solda, tuşlar sağda; tüm genişlik kullanılır.
    final screen = MediaQuery.sizeOf(context);
    final landscape = screen.width > screen.height && screen.width >= 840;
    final header = _Header(
      game: game,
      showTimer: showTimer && !game.session.zen,
    );

    final scaffold = Scaffold(
      // Tahta ve tuşlar sabit yükseklikte; yazı büyütmesi sınırlanır,
      // rakamlar için ayrıca "Rakam boyutu" ayarı var.
      body: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: SafeArea(
          child: landscape ? _landscape(game, header) : _portrait(game, header),
        ),
      ),
    );

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) return;
        _pause();
        ref.read(gameTipProvider.notifier).dismiss();
      },
      child: landscape ? scaffold : ContentColumn(child: scaffold),
    );
  }

  Widget _portrait(GameState game, Widget header) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          header,
          if (game.session.zen)
            const SizedBox(height: 24)
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 4, 12),
              child: _StatusRow(game: game),
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                const below =
                    16 + GameActionBar.height + 16 + NumberPad.height + 12;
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
    );
  }

  Widget _landscape(GameState game, Widget header) {
    const panelWidth = 400.0, gap = 40.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
          header,
          const SizedBox(height: 16),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final size = math.min(
                  c.maxHeight - 32,
                  c.maxWidth - panelWidth - gap,
                );
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox.square(
                      dimension: size,
                      child: GameBoard(size: size),
                    ),
                    const SizedBox(width: gap),
                    SizedBox(
                      width: panelWidth,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!game.session.zen) ...[
                            _StatusRow(game: game),
                            const SizedBox(height: 16),
                          ],
                          const GameActionBar(),
                          const SizedBox(height: 16),
                          const NumberPad(),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _share(
    BuildContext buttonContext,
    GameState game,
    CompletionSummary? summary,
  ) {
    final box = buttonContext.findRenderObject() as RenderBox?;
    ref.read(shareTextProvider)(
      resultShareText(
        game,
        streak: summary?.streak,
        newRecord: summary?.newRecord ?? false,
      ),
      origin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
  }

  /// Kâbus'ta yanlış hakkı dolunca: aynı bulmacayı baştan dene, yeni Kâbus
  /// bulmacası ya da ana sayfa.
  Future<void> _showLost(GameState game) async {
    final choice = await showDialog<_LostChoice>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        void close(_LostChoice c) => Navigator.of(dialogContext).pop(c);
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: AppColors.cardBorder),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  game.session.subtitle,
                  style: AppText.body(
                    15,
                    weight: FontWeight.w500,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 4),
                Text('Hakların bitti', style: AppText.title(30)),
                const SizedBox(height: 12),
                Text(
                  'Kâbus seviyesinde yalnızca ${game.mistakeLimit} yanlış '
                  'hakkın var. Bu bulmacayı kaybettin.',
                  style: AppText.body(16, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Pill('Süre ${formatClock(game.elapsedSeconds)}'),
                    Pill('${game.filledCount}/81 dolu'),
                  ],
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Baştan dene',
                  onPressed: () => close(_LostChoice.retry),
                ),
                const SizedBox(height: 10),
                OutlineButton(
                  label: 'Yeni bulmaca',
                  onPressed: () => close(_LostChoice.newGame),
                ),
                const SizedBox(height: 10),
                OutlineButton(
                  label: 'Ana sayfa',
                  onPressed: () => close(_LostChoice.home),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    switch (choice) {
      case _LostChoice.retry:
        ref.read(gameControllerProvider.notifier).restart();
      case _LostChoice.newGame:
        GameLauncher.startNew(
          context,
          ref,
          game.puzzle.difficulty,
          confirm: true,
        );
      case _LostChoice.home || null:
        Navigator.of(context).pop();
    }
  }

  Future<void> _showCompleted(GameState game) async {
    final summary = ref.read(gameControllerProvider.notifier).lastCompletion;
    final streak = summary?.streak;
    final newGame = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppColors.cardBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _DoneBadge(),
                  const Spacer(),
                  // Zen'de süre ve hata tutulmadığı için paylaşılacak sonuç yok.
                  if (!game.session.zen)
                    Builder(
                      builder: (buttonContext) => IconButton(
                        tooltip: 'Sonucu paylaş',
                        icon: Icon(Icons.share_outlined, color: AppColors.navy),
                        onPressed: () => _share(buttonContext, game, summary),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                game.session.subtitle,
                style: AppText.body(
                  15,
                  weight: FontWeight.w500,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                summary?.newRecord ?? false
                    ? 'Yeni rekor!'
                    : game.session.zen
                    ? 'Tamamlandı'
                    : 'Tebrikler!',
                style: AppText.title(30),
              ),
              const SizedBox(height: 12),
              Text(
                game.session.zen
                    ? 'Bulmacayı kendi temponda bitirdin.'
                    : summary?.newRecord ?? false
                    ? '${game.puzzle.difficulty.label} seviyesindeki en iyi '
                          'süreni geçtin.'
                    : '${game.session.title} tamamlandı.',
                style: AppText.body(16, color: AppColors.inkSoft),
              ),
              if (!game.session.zen || streak != null) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!game.session.zen) ...[
                      Pill('Süre ${formatClock(game.elapsedSeconds)}'),
                      Pill('${game.mistakes} hata'),
                    ],
                    if (streak != null) Pill('Seri $streak gün'),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Yeni oyun',
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
              const SizedBox(height: 10),
              OutlineButton(
                label: 'Ana sayfa',
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
    // Pencere başka bir yoldan kapandıysa (ör. bildirime dokunulup sayfalar
    // toplu kapatıldıysa) bu ekran artık en üstte değildir; o durumda üstteki
    // yeni sayfayı kapatmamak için hiçbir şey yapma.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (newGame ?? false) {
      // Aynı zorlukta (ve zen ise yine zen) yeni bulmaca, aynı ekranda.
      // Günlük bitince kenarda yarım bir "Yeni oyun" olabilir: silinmeden sor.
      GameLauncher.startNew(
        context,
        ref,
        game.puzzle.difficulty,
        zen: game.session.zen,
        confirm: true,
      );
    } else {
      Navigator.of(context).pop();
    }
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.game, required this.showTimer});

  final GameState game;
  final bool showTimer;

  static const _sideWidth = 112.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        SizedBox(
          width: _sideWidth,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _RoundButton(
              tooltip: 'Geri',
              icon: Icons.arrow_back,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(game.session.title, style: AppText.title(20)),
              ),
              const SizedBox(height: 2),
              Text(
                game.session.subtitle,
                style: AppText.body(
                  13,
                  weight: FontWeight.w500,
                  color: AppColors.inkSoft,
                ),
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
                  style: AppText.body(16, weight: FontWeight.w600).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              // Zen'de süre olmadığı için duraklatmaya da gerek yok.
              if (!game.session.zen) ...[
                const SizedBox(width: 8),
                _RoundButton(
                  tooltip: game.paused ? 'Devam et' : 'Duraklat',
                  icon: game.paused ? Icons.play_arrow : Icons.pause,
                  onPressed: game.over
                      ? null
                      : ref.read(gameControllerProvider.notifier).togglePause,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Açık lacivert zeminli yuvarlak ikon butonu (geri, duraklat).
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        child: Material(
          color: AppColors.navySoft,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 40,
              child: Icon(
                icon,
                size: 22,
                color: enabled ? AppColors.navy : AppColors.disabled,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bitiş penceresindeki onay rozeti: yaylanarak büyür, sonra tik çizilir.
class _DoneBadge extends StatelessWidget {
  const _DoneBadge();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.elasticOut,
      builder: (context, t, child) =>
          Transform.scale(scale: t.clamp(0.0, 1.2), child: child),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.navy,
          shape: BoxShape.circle,
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 350),
          curve: const Interval(0.4, 1, curve: Curves.easeOut),
          builder: (context, t, _) =>
              CustomPaint(painter: _CheckPainter(t, AppColors.onInk)),
        ),
      ),
    );
  }
}

/// [progress] 0→1 arasında tiki baştan sona çizer.
class _CheckPainter extends CustomPainter {
  _CheckPainter(this.progress, this.color);

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.30, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.66)
      ..lineTo(size.width * 0.71, size.height * 0.38);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * progress),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress || old.color != color;
}

enum _LostChoice { retry, newGame, home }

/// "42/81 dolu", Kâbus'ta kalan yanlış hakkı ve giriş modu (sabit rakam,
/// not/sayı).
class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.game});

  final GameState game;

  @override
  Widget build(BuildContext context) {
    final emphasized = game.notesMode || game.brush != 0;
    return Row(
      children: [
        Text(
          '${game.filledCount}/81 dolu',
          style: AppText.body(
            14,
            weight: FontWeight.w500,
            color: AppColors.inkSoft,
          ),
        ),
        if (game.mistakeLimit case final limit?) ...[
          const SizedBox(width: 12),
          _MistakeMeter(used: game.mistakes, limit: limit),
        ],
        const Spacer(),
        Text(
          [
            if (game.brush != 0) '${game.brush} sabit',
            game.notesMode ? 'Not modu' : 'Sayı modu',
          ].join(' · '),
          style: AppText.body(
            14,
            weight: FontWeight.w600,
            color: emphasized ? AppColors.navy : AppColors.inkSoft,
          ),
        ),
      ],
    );
  }
}

/// Kâbus'taki yanlış hakları: her hak bir kalp; kullanılanlar boş.
class _MistakeMeter extends StatelessWidget {
  const _MistakeMeter({required this.used, required this.limit});

  final int used;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final left = (limit - used).clamp(0, limit);
    return Semantics(
      label: 'Yanlış hakkı: $left / $limit kaldı',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var k = 0; k < limit; k++)
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Icon(
                k < left ? Icons.favorite : Icons.favorite_border,
                size: 16,
                color: k < left ? AppColors.accent : AppColors.disabled,
              ),
            ),
        ],
      ),
    );
  }
}
