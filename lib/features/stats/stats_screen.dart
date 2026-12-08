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
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: 'İstatistik',
              trailing: _rangeLabel(days.first, days.last),
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _StatTiles(stats: stats),
                  const SizedBox(height: 16),
                  Rule(),
                  const SizedBox(height: 14),
                  Text(
                    stats.longestStreak == 0
                        ? 'Henüz seri yok. Günün bulmacasını her gün çözerek '
                              'seri başlatabilirsin.'
                        : 'En uzun serin ${stats.longestStreak} gün.',
                    style: AppText.body(
                      14.5,
                      color: AppColors.inkSoft,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Son 7 gün',
                    style: AppText.body(
                      15,
                      weight: FontWeight.w500,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Çözüm süresi', style: AppText.title(24)),
                  const SizedBox(height: 16),
                  if (stats.lastSevenDaysMinutes.every((m) => m == null))
                    Text(
                      'Bu hafta henüz süreli bir oyun bitirmedin. Bitirdiğin '
                      'oyunların süreleri burada görünecek.',
                      style: AppText.body(
                        14.5,
                        color: AppColors.inkSoft,
                        height: 1.5,
                      ),
                    )
                  else
                    _WeekChart(days: days, minutes: stats.lastSevenDaysMinutes),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
              child: _LevelTable(levels: stats.levels),
            ),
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
    final side = BorderSide(color: AppColors.cardBorder);
    final tiles = [
      ('${stats.solved}', 'çözülen'),
      ('${stats.streak}', 'günlük seri'),
      (
        stats.flawlessPercent == null ? '—' : '%${stats.flawlessPercent}',
        'hatasız',
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0)
            Container(
              width: side.width,
              height: 64,
              margin: const EdgeInsets.only(right: 14),
              color: side.color,
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tiles[i].$1,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: AppText.title(32, color: AppColors.navy),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tiles[i].$2,
                    style: AppText.body(14, color: AppColors.inkSoft),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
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
        Rule(color: AppColors.boardFrame, thickness: 1.5),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 14),
              Expanded(
                child: Text(
                  TrDate.weekdayInitial(days[i]),
                  textAlign: TextAlign.center,
                  style: AppText.body(
                    13,
                    weight: i == 6 ? FontWeight.w700 : FontWeight.w500,
                    color: i == 6 ? AppColors.ink : AppColors.inkSoft,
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
        Text(
          value == null ? '—' : '$value dk',
          style: AppText.body(11.5, color: AppColors.inkSoft),
        ),
        const SizedBox(height: 6),
        if (value == null)
          SizedBox(
            height: 10,
            width: double.infinity,
            child: CustomPaint(
              painter: DashedBorderPainter(
                color: AppColors.muted,
                strokeWidth: 1.2,
                radius: 4,
              ),
            ),
          )
        else
          Container(
            height: _barArea * value / max,
            decoration: BoxDecoration(
              color: isToday ? AppColors.navy : AppColors.navySoft,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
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

    final headerStyle = AppText.body(
      13.5,
      weight: FontWeight.w500,
      color: AppColors.inkSoft,
    );
    final numStyle = AppText.body(15, color: AppColors.ink);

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
        Rule(),
        for (final d in Difficulty.values)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.cardBorder)),
            ),
            child: row([
              Text(d.label, style: AppText.body(16, weight: FontWeight.w600)),
              Text('${levels[d]?.solved ?? 0}', style: numStyle),
              Text(time(levels[d]?.bestSeconds), style: numStyle),
              Text(time(levels[d]?.averageSeconds), style: numStyle),
            ]),
          ),
      ],
    );
  }
}
