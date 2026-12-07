import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/tr_date.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mini_board.dart';
import '../archive/daily_records.dart';
import '../game/application/game_controller.dart';
import '../game/application/game_state.dart';
import '../game/data/puzzle_repository.dart';
import '../game/presentation/game_launcher.dart';
import 'new_game_sheet.dart';

/// Ana ekran: başlık + tarih, günün bulmacası, "Yeni oyun" ve varsa yarım oyun.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final daily = ref.watch(puzzleRepositoryProvider).daily(today);
    final game = ref.watch(gameControllerProvider);
    final records = ref.watch(dailyRecordsProvider);

    final isTodayDaily =
        game != null && game.session.id == GameLauncher.dailyId(today);
    final activeDaily = isTodayDaily ? game : null;
    final dailyInProgress = activeDaily != null && !activeDaily.completed;
    final solvedToday = records.containsKey(TrDate.key(today));

    // Bellekte tek bir aktif oyun tutulur; bugünün bulmacası değilse ve
    // bitmemişse alttaki "Yarım oyun" satırında gösterilir.
    final unfinished = game != null && !game.completed && !isTodayDaily
        ? game
        : null;

    void openDaily() => GameLauncher.openDaily(context, ref, today);

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, c) {
          const pad = EdgeInsets.fromLTRB(20, 28, 20, 24);

          return SingleChildScrollView(
            padding: pad,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: c.maxHeight - pad.vertical,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('SUDOKU', style: AppText.display(50)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${TrDate.dayMonth(today)} ${TrDate.weekday(today)}',
                      style: AppText.mono(13),
                    ),
                    const SizedBox(height: 10),
                    const Rule(),
                    const Spacer(),
                    const SizedBox(height: 28),
                    _DailySection(
                      meta: [
                        'Günün bulmacası',
                        daily.difficulty.label,
                        if (_streak(records, today) case final s when s > 0)
                          '$s günlük seri',
                      ].join(' · '),
                      board: MiniBoard(
                        size: 200,
                        values: activeDaily?.values ?? daily.givens,
                        givens: daily.givens,
                      ),
                      inProgress: dailyInProgress,
                      solved: solvedToday && !dailyInProgress,
                      onTap: openDaily,
                    ),
                    const Spacer(),
                    const SizedBox(height: 28),
                    const Rule(thickness: 1),
                    _HomeRow(
                      title: 'Yeni oyun',
                      icon: Icons.add,
                      onTap: () => showNewGameSheet(context, ref),
                    ),
                    const Rule(thickness: 1),
                    if (unfinished != null)
                      _HomeRow(
                        title: _unfinishedLabel(unfinished),
                        icon: Icons.arrow_forward,
                        muted: true,
                        onTap: () => GameLauncher.resume(context),
                      ),
                    const Spacer(flex: 2),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Bugünden (bugün henüz çözülmediyse dünden) geriye kesintisiz çözülen gün sayısı.
int _streak(Map<String, int> records, DateTime today) {
  var day = records.containsKey(TrDate.key(today))
      ? today
      : today.subtract(const Duration(days: 1));
  var count = 0;
  while (records.containsKey(TrDate.key(day))) {
    count++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return count;
}

/// "Yarım oyun · Orta 9×9" (Zen ise sonuna eklenir).
String _unfinishedLabel(GameState g) {
  final zen = g.session.zen ? ' · Zen' : '';
  return 'Yarım oyun · ${g.puzzle.difficulty.label} 9×9$zen';
}

class _DailySection extends StatelessWidget {
  const _DailySection({
    required this.meta,
    required this.board,
    required this.inProgress,
    required this.solved,
    required this.onTap,
  });

  final String meta;
  final Widget board;
  final bool inProgress;
  final bool solved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(meta, textAlign: TextAlign.center, style: AppText.mono(12.5)),
        const SizedBox(height: 12),
        Center(
          child: GestureDetector(onTap: onTap, child: board),
        ),
        const SizedBox(height: 18),
        if (solved)
          OutlineButton(
            label: 'Çözüldü',
            icon: Icons.check,
            height: 52,
            onPressed: onTap,
          )
        else
          PrimaryButton(
            label: inProgress ? 'Devam et' : 'Başla',
            height: 52,
            onPressed: onTap,
          ),
      ],
    );
  }
}

/// Ana ekranın alt kısmındaki ince çizgili düz satır.
class _HomeRow extends StatelessWidget {
  const _HomeRow({
    required this.title,
    required this.icon,
    required this.onTap,
    this.muted = false,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final color = muted ? AppColors.muted : AppColors.ink;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: muted ? 12 : 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted
                      ? AppText.body(14, color: color)
                      : AppText.heading(20, color: color),
                ),
              ),
              Icon(icon, color: color, size: muted ? 20 : 24),
            ],
          ),
        ),
      ),
    );
  }
}
