import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/tr_date.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/painters.dart';
import '../game/domain/difficulty.dart';
import 'stats_data.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final today = ref.watch(todayProvider);
    final days = [
      for (var i = 6; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: 'İSTATİSTİK',
              trailing: _rangeLabel(days.first, days.last),
            ),
            const SizedBox(height: 28),
            _StatTiles(stats: stats),
            const SizedBox(height: 18),
            Text(
              'En uzun serin ${stats.longestStreak} gün. Bu ay ${stats.restDaysLeft} '
              'dinlenme günü hakkın var; o günler seriyi bozmaz.',
              style: AppText.body(15.5, color: AppColors.inkSoft, height: 1.5),
            ),
            const SizedBox(height: 30),
            Text('Son 7 gün · çözüm süresi', style: AppText.heading(23)),
            const SizedBox(height: 22),
            _WeekChart(days: days, minutes: stats.lastSevenDaysMinutes),
            const SizedBox(height: 30),
            _LevelTable(levels: stats.levels),
          ],
        ),
      ),
    );
  }

  static String _rangeLabel(DateTime from, DateTime to) =>
      from.month == to.month
      ? '${from.day}–${to.day} ${TrDate.monthName(to.month)}'
      : '${TrDate.dayMonth(from)} – ${TrDate.dayMonth(to)}';
}

class _StatTiles extends StatelessWidget {
  const _StatTiles({required this.stats});

  final StatsSnapshot stats;

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: AppColors.ink, width: 1.5);
    final tiles = [
      ('${stats.solved}', 'çözülen'),
      ('${stats.streak}', 'günlük seri'),
      ('%${stats.flawlessPercent}', 'hatasız'),
    ];

    return Container(
      decoration: const BoxDecoration(
        border: Border.symmetric(horizontal: side),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < tiles.length; i++)
              Expanded(
                child: Container(
                  padding: EdgeInsets.fromLTRB(i == 0 ? 0 : 16, 20, 8, 18),
                  decoration: i == 0
                      ? null
                      : const BoxDecoration(border: Border(left: side)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          tiles[i].$1,
                          style: AppText.body(
                            40,
                            weight: FontWeight.w700,
                            height: 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tiles[i].$2,
                        style: AppText.body(15, color: AppColors.inkSoft),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.days, required this.minutes});

  final List<DateTime> days;
  final List<int?> minutes;

  static const _barArea = 150.0;

  @override
  Widget build(BuildContext context) {
    final max = minutes.whereType<int>().fold<int>(1, (a, b) => b > a ? b : a);

    return Column(
      children: [
        SizedBox(
          height: _barArea + 24,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                Expanded(child: _bar(minutes[i], max, isToday: i == 6)),
              ],
            ],
          ),
        ),
        const Rule(thickness: 2.5),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 14),
              Expanded(
                child: Text(
                  TrDate.weekdayInitial(days[i]),
                  textAlign: TextAlign.center,
                  style: AppText.mono(
                    12.5,
                    weight: i == 6 ? FontWeight.w700 : FontWeight.w400,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _bar(int? value, int max, {required bool isToday}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(value == null ? '—' : '$value dk', style: AppText.mono(11)),
        const SizedBox(height: 6),
        if (value == null)
          const SizedBox(
            height: 10,
            width: double.infinity,
            child: CustomPaint(
              painter: DashedBorderPainter(strokeWidth: 1.2, radius: 0),
            ),
          )
        else
          Container(
            height: _barArea * value / max,
            decoration: BoxDecoration(
              color: isToday ? AppColors.accent : AppColors.ink,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(2),
              ),
            ),
          ),
      ],
    );
  }
}

class _LevelTable extends StatelessWidget {
  const _LevelTable({required this.levels});

  final Map<Difficulty, LevelStats> levels;

  static const _flex = [4, 3, 3, 3];

  @override
  Widget build(BuildContext context) {
    String time(int? s) => s == null ? '—' : formatClock(s);

    Widget row(List<Widget> cells) => Row(
      children: [
        for (var i = 0; i < cells.length; i++)
          Expanded(
            flex: _flex[i],
            child: Align(
              alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight,
              child: cells[i],
            ),
          ),
      ],
    );

    final headerStyle = AppText.body(14.5, weight: FontWeight.w700);
    final numStyle = AppText.mono(15, color: AppColors.ink);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row([
          Text('Seviye', style: headerStyle),
          Text('Çözülen', style: headerStyle),
          Text('En iyi', style: headerStyle),
          Text('Ortalama', style: headerStyle),
        ]),
        const SizedBox(height: 10),
        const Rule(),
        for (final d in Difficulty.values)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.ink, width: 1),
              ),
            ),
            child: row([
              Text(d.label, style: AppText.heading(19)),
              Text('${levels[d]?.solved ?? 0}', style: numStyle),
              Text(time(levels[d]?.bestSeconds), style: numStyle),
              Text(time(levels[d]?.averageSeconds), style: numStyle),
            ]),
          ),
      ],
    );
  }
}
