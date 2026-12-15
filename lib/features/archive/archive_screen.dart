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
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: 'Arşiv',
              trailing: '$solvedCount/$pastDays gün çözüldü',
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                          style: AppText.title(22),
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
                ],
              ),
            ),
            if (_selected != null) ...[
              const SizedBox(height: 16),
              AppCard(child: _details(_selected!, today, records)),
            ],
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
    const gap = 4.0;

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
                  style: AppText.body(
                    13,
                    weight: FontWeight.w500,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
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
    final difficulty = ref
        .watch(puzzleRepositoryProvider)
        .dailyDifficulty(date);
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
          children: [
            Expanded(
              child: Text(
                TrDate.weekday(date),
                style: AppText.body(
                  15,
                  weight: FontWeight.w500,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Pill(difficulty.label),
          ],
        ),
        const SizedBox(height: 6),
        Text(TrDate.dayMonth(date), style: AppText.title(28)),
        const SizedBox(height: 10),
        Text(
          message,
          style: AppText.body(15.5, color: AppColors.inkSoft, height: 1.5),
        ),
        const SizedBox(height: 20),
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
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: enabled ? AppColors.navySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: enabled ? AppColors.navy : AppColors.disabled,
            size: 24,
          ),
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

  static final _radius = BorderRadius.circular(10);

  @override
  Widget build(BuildContext context) {
    final textColor = selected
        ? AppColors.onInk
        : switch (status) {
            DayStatus.solved => AppColors.navy,
            DayStatus.future => AppColors.faint,
            _ => AppColors.ink,
          };

    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        '$day',
        style: AppText.body(
          16,
          weight: status == DayStatus.future
              ? FontWeight.w400
              : FontWeight.w600,
          color: textColor,
          height: 1,
        ),
      ),
    );

    final Widget cell;
    if (status == DayStatus.missed && !selected) {
      cell = CustomPaint(
        painter: DashedBorderPainter(
          color: AppColors.muted,
          strokeWidth: 1.2,
          radius: 10,
        ),
        child: Center(child: content),
      );
    } else {
      cell = AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.navy
              : status == DayStatus.solved
              ? AppColors.navySoft
              : null,
          border: status == DayStatus.today && !selected
              ? Border.all(color: AppColors.navy, width: 2)
              : null,
          borderRadius: _radius,
        ),
        child: content,
      );
    }

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: '$day, ${_statusLabel(status)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: cell,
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
        SizedBox.square(dimension: 14, child: swatch),
        const SizedBox(width: 8),
        Text(label, style: AppText.body(14, color: AppColors.inkSoft)),
      ],
    );

    return Wrap(
      spacing: 20,
      runSpacing: 8,
      children: [
        item(
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.navySoft,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          'Çözüldü',
        ),
        item(
          CustomPaint(
            painter: DashedBorderPainter(
              color: AppColors.muted,
              strokeWidth: 1.2,
              radius: 4,
              dash: 3,
              gap: 2,
            ),
          ),
          'Kaçırıldı',
        ),
        item(
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.navy, width: 2),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          'Bugün',
        ),
      ],
    );
  }
}
