import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/tr_date.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/painters.dart';
import '../game/application/game_controller.dart';
import '../game/data/puzzle_repository.dart';
import '../game/presentation/game_launcher.dart';
import 'daily_records.dart';

enum DayStatus { solved, missed, today, future }

class ArchiveScreen extends ConsumerStatefulWidget {
  const ArchiveScreen({super.key});

  /// Geriye kaç ay gidilebileceği.
  static const monthsBack = 12;

  @override
  ConsumerState<ArchiveScreen> createState() => _ArchiveScreenState();
}

class _ArchiveScreenState extends ConsumerState<ArchiveScreen> {
  late DateTime _month;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    final today = ref.read(todayProvider);
    _month = DateTime(today.year, today.month);
    _selected = _defaultSelection(today, ref.read(dailyRecordsProvider));
  }

  /// Bu aydaki en son kaçırılan gün; yoksa bugün.
  DateTime _defaultSelection(DateTime today, Map<String, int> records) {
    for (var d = today.day - 1; d >= 1; d--) {
      final date = DateTime(today.year, today.month, d);
      if (!records.containsKey(TrDate.key(date))) return date;
    }
    return today;
  }

  DayStatus _status(DateTime date, DateTime today, Map<String, int> records) {
    if (date.isAfter(today)) return DayStatus.future;
    if (records.containsKey(TrDate.key(date))) return DayStatus.solved;
    if (TrDate.sameDay(date, today)) return DayStatus.today;
    return DayStatus.missed;
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final records = ref.watch(dailyRecordsProvider);

    final isCurrentMonth =
        _month.year == today.year && _month.month == today.month;
    final firstMonth = DateTime(
      today.year,
      today.month - ArchiveScreen.monthsBack,
    );
    final canGoBack = _month.isAfter(firstMonth);
    final daysInMonth = TrDate.daysInMonth(_month.year, _month.month);
    final pastDays = isCurrentMonth ? today.day - 1 : daysInMonth;
    var solvedCount = 0;
    for (var d = 1; d <= pastDays; d++) {
      if (records.containsKey(
        TrDate.key(DateTime(_month.year, _month.month, d)),
      )) {
        solvedCount++;
      }
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: 'ARŞİV',
              trailing: '$solvedCount/$pastDays gün çözüldü',
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _NavSquare(
                  icon: Icons.chevron_left,
                  tooltip: 'Önceki ay',
                  onTap: canGoBack ? () => _changeMonth(-1) : null,
                ),
                Expanded(
                  child: Text(
                    '${TrDate.monthName(_month.month)} ${_month.year}',
                    textAlign: TextAlign.center,
                    style: AppText.heading(26),
                  ),
                ),
                _NavSquare(
                  icon: Icons.chevron_right,
                  tooltip: 'Sonraki ay',
                  onTap: isCurrentMonth ? null : () => _changeMonth(1),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _calendar(today, records),
            const SizedBox(height: 18),
            const _Legend(),
            const SizedBox(height: 22),
            const Rule(),
            const SizedBox(height: 16),
            if (_selected != null) _details(_selected!, today, records),
          ],
        ),
      ),
    );
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selected = null;
    });
  }

  Widget _calendar(DateTime today, Map<String, int> records) {
    final leading = DateTime(_month.year, _month.month).weekday - 1;
    final days = TrDate.daysInMonth(_month.year, _month.month);
    final rows = ((leading + days) / 7).ceil();
    const gap = 6.0;

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              Expanded(
                child: Text(
                  TrDate.weekdaysShort[i],
                  textAlign: TextAlign.center,
                  style: AppText.mono(12),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: gap),
            child: Row(
              children: [
                for (var c = 0; c < 7; c++) ...[
                  if (c > 0) const SizedBox(width: gap),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: () {
                        final day = r * 7 + c - leading + 1;
                        if (day < 1 || day > days) {
                          return const SizedBox.shrink();
                        }
                        final date = DateTime(_month.year, _month.month, day);
                        final status = _status(date, today, records);
                        return _DayCell(
                          day: day,
                          status: status,
                          selected:
                              _selected != null &&
                              TrDate.sameDay(date, _selected!),
                          onTap: status == DayStatus.future
                              ? null
                              : () => setState(() => _selected = date),
                        );
                      }(),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _details(DateTime date, DateTime today, Map<String, int> records) {
    final status = _status(date, today, records);
    final puzzle = ref.watch(puzzleRepositoryProvider).daily(date);
    final game = ref.watch(gameControllerProvider);
    final inProgress =
        game != null &&
        game.session.id == GameLauncher.dailyId(date) &&
        !game.completed;

    final (message, label) = switch (status) {
      DayStatus.solved => (
        'Bu bulmacayı ${formatClock(records[TrDate.key(date)]!)} sürede çözdün. '
            'İstersen yeniden çözebilirsin.',
        'Tekrar çöz',
      ),
      DayStatus.today => ('Bugünün bulmacası seni bekliyor.', 'Başla'),
      _ => (
        'Bu günü kaçırdın, sorun değil. Arşivdeki bulmacaları istediğin zaman çözebilirsin.',
        'Şimdi çöz',
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                '${TrDate.dayMonth(date)} ${TrDate.weekday(date)}',
                style: AppText.heading(24),
              ),
            ),
            Text(
              puzzle.difficulty.label,
              style: AppText.mono(13, color: AppColors.ink),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          message,
          style: AppText.body(15.5, color: AppColors.inkSoft, height: 1.5),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: inProgress ? 'Devam et' : label,
          onPressed: () => GameLauncher.openDaily(context, ref, date),
        ),
      ],
    );
  }
}

class _NavSquare extends StatelessWidget {
  const _NavSquare({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? AppColors.disabled : AppColors.ink;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final int day;
  final DayStatus status;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = switch (status) {
      DayStatus.solved => AppColors.onInk,
      DayStatus.future => AppColors.muted,
      _ => AppColors.ink,
    };

    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$day',
            style: AppText.mono(15, weight: FontWeight.w600, color: textColor),
          ),
          if (status == DayStatus.solved)
            Text('✓', style: AppText.body(11, color: textColor, height: 1.1)),
          if (status == DayStatus.today)
            Text(
              'bugün',
              style: AppText.mono(9, weight: FontWeight.w600, color: textColor),
            ),
        ],
      ),
    );

    final inner = switch (status) {
      DayStatus.missed => CustomPaint(
        painter: const DashedBorderPainter(),
        child: Center(child: content),
      ),
      _ => Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: status == DayStatus.solved ? AppColors.ink : null,
          border: switch (status) {
            DayStatus.today => Border.all(color: AppColors.accent, width: 2),
            DayStatus.future => Border.all(
              color: AppColors.futureBorder,
              width: 1.5,
            ),
            _ => null,
          },
          borderRadius: BorderRadius.circular(5),
        ),
        child: content,
      ),
    };

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: '$day, ${_statusLabel(status)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(2.5),
          decoration: selected
              ? BoxDecoration(
                  border: Border.all(color: AppColors.ink, width: 2.5),
                  borderRadius: BorderRadius.circular(7),
                )
              : null,
          child: inner,
        ),
      ),
    );
  }

  static String _statusLabel(DayStatus s) => switch (s) {
    DayStatus.solved => 'çözüldü',
    DayStatus.missed => 'kaçırıldı',
    DayStatus.today => 'bugün',
    DayStatus.future => 'henüz açılmadı',
  };
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget swatch, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(dimension: 16, child: swatch),
        const SizedBox(width: 8),
        Text(label, style: AppText.body(14, color: AppColors.inkSoft)),
      ],
    );

    return Wrap(
      spacing: 22,
      runSpacing: 8,
      children: [
        item(
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          'Çözüldü',
        ),
        item(
          const CustomPaint(
            painter: DashedBorderPainter(
              strokeWidth: 1.2,
              radius: 2,
              dash: 3,
              gap: 2,
            ),
          ),
          'Kaçırıldı',
        ),
        item(
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.accent, width: 2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          'Bugün',
        ),
      ],
    );
  }
}
