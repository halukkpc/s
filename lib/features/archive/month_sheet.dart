import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/tr_date.dart';

/// Arşivin ay görünümü: ana ekrandaki ay başlığına dokununca alttan açılır.
/// Bir güne dokununca o gün seçilir ve pencere kapanır (seçilen gün döner).
///
/// Çözülen günler dolu, yarım kalan günlük bulmaca açık renkli görünür;
/// kaçırılan günler bilerek işaretlenmez (boş gün sade kalır).
Future<DateTime?> showMonthSheet(
  BuildContext context, {
  required DateTime today,
  required DateTime selected,
  required DateTime earliest,
  required Map<String, int> records,
  DateTime? inProgress,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => MonthSheet(
      today: today,
      selected: selected,
      earliest: earliest,
      records: records,
      inProgress: inProgress,
    ),
  );
}

class MonthSheet extends StatefulWidget {
  const MonthSheet({
    super.key,
    required this.today,
    required this.selected,
    required this.earliest,
    required this.records,
    this.inProgress,
  });

  final DateTime today;
  final DateTime selected;

  /// Seçilebilen en eski gün; daha öncesi soluk görünür.
  final DateTime earliest;

  /// Çözülen günler: tarih anahtarı → en iyi süre.
  final Map<String, int> records;

  /// Yarım kalan günlük bulmacanın günü.
  final DateTime? inProgress;

  @override
  State<MonthSheet> createState() => _MonthSheetState();
}

class _MonthSheetState extends State<MonthSheet> {
  /// Gösterilen ayın ilk günü.
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);

  DateTime get _firstMonth =>
      DateTime(widget.earliest.year, widget.earliest.month);
  DateTime get _lastMonth => DateTime(widget.today.year, widget.today.month);

  void _shift(int months) =>
      setState(() => _month = DateTime(_month.year, _month.month + months));

  @override
  Widget build(BuildContext context) {
    final canPrev = _month.isAfter(_firstMonth);
    final canNext = _month.isBefore(_lastMonth);
    final daysInMonth = TrDate.daysInMonth(_month.year, _month.month);
    final solvedCount = [
      for (var d = 1; d <= daysInMonth; d++)
        if (widget.records.containsKey(
          TrDate.key(DateTime(_month.year, _month.month, d)),
        ))
          d,
    ].length;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _Arrow(
                  icon: Icons.chevron_left,
                  tooltip: 'Önceki ay',
                  onPressed: canPrev ? () => _shift(-1) : null,
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      '${TrDate.monthName(_month.month)} ${_month.year}',
                      textAlign: TextAlign.center,
                      style: AppText.title(22),
                    ),
                  ),
                ),
                _Arrow(
                  icon: Icons.chevron_right,
                  tooltip: 'Sonraki ay',
                  onPressed: canNext ? () => _shift(1) : null,
                ),
              ],
            ),
            const SizedBox(height: 16),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: _MonthGrid(
                month: _month,
                today: widget.today,
                selected: widget.selected,
                earliest: widget.earliest,
                records: widget.records,
                inProgress: widget.inProgress,
                onSelect: (d) => Navigator.of(context).pop(d),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              solvedCount == 0
                  ? 'Bu ay henüz çözülen gün yok'
                  : 'Bu ay $solvedCount gün çözüldü',
              textAlign: TextAlign.center,
              style: AppText.body(
                14,
                weight: FontWeight.w500,
                color: AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 10),
            _Legend(
              // "Yarım kaldı" yalnızca bu ayda yarım bir gün varsa açıklanır.
              showInProgress:
                  widget.inProgress != null &&
                  widget.inProgress!.year == _month.year &&
                  widget.inProgress!.month == _month.month,
            ),
          ],
        ),
      ),
    );
  }
}

/// Pazartesiden başlayan ay ızgarası; ayın dışındaki hücreler boştur.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.today,
    required this.selected,
    required this.earliest,
    required this.records,
    required this.inProgress,
    required this.onSelect,
  });

  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final DateTime earliest;
  final Map<String, int> records;
  final DateTime? inProgress;
  final ValueChanged<DateTime> onSelect;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final offset =
        month.weekday - 1; // ayın ilk günü pazartesiden kaç gün sonra
    final days = TrDate.daysInMonth(month.year, month.month);
    final rows = ((offset + days) / 7).ceil();

    Widget row(List<Widget> cells) => Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          Expanded(child: cells[i]),
        ],
      ],
    );

    return Column(
      children: [
        row([
          for (final initial in TrDate.weekdayInitials)
            ExcludeSemantics(
              child: Text(
                initial,
                textAlign: TextAlign.center,
                style: AppText.body(
                  13,
                  weight: FontWeight.w600,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
        ]),
        for (var r = 0; r < rows; r++) ...[
          const SizedBox(height: _gap),
          row([
            for (var c = 0; c < 7; c++) _cell(r * 7 + c - offset + 1, days),
          ]),
        ],
      ],
    );
  }

  Widget _cell(int day, int days) {
    if (day < 1 || day > days) return const SizedBox(height: 44);
    final date = DateTime(month.year, month.month, day);
    return _DayCell(
      date: date,
      isToday: TrDate.sameDay(date, today),
      isSelected: TrDate.sameDay(date, selected),
      enabled: !date.isAfter(today) && !date.isBefore(earliest),
      solvedSeconds: records[TrDate.key(date)],
      inProgress: inProgress != null && TrDate.sameDay(date, inProgress!),
      onTap: () => onSelect(date),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.enabled,
    required this.solvedSeconds,
    required this.inProgress,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final bool enabled;
  final int? solvedSeconds;
  final bool inProgress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Yarım oyun, eski bir çözümün üstüne yeniden oynanıyor olabilir: önce o.
    final solved = solvedSeconds != null && !inProgress;
    final Color fill;
    final Color text;
    if (!enabled) {
      fill = Colors.transparent;
      text = AppColors.faint;
    } else if (solved) {
      fill = AppColors.navy;
      text = AppColors.onInk;
    } else if (inProgress) {
      fill = AppColors.navySoft;
      text = AppColors.navy;
    } else {
      fill = Colors.transparent;
      text = AppColors.ink;
    }

    final status = [
      if (isToday) 'bugün',
      if (solved) 'çözüldü, süre ${formatClock(solvedSeconds!)}',
      if (inProgress) 'yarım kaldı',
    ].join(', ');

    return Semantics(
      button: enabled,
      enabled: enabled,
      selected: isSelected,
      label: [
        '${TrDate.dayMonth(date)} ${TrDate.weekday(date)}',
        if (status.isNotEmpty) status,
      ].join(', '),
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: isSelected
              ? BorderSide(color: AppColors.ink, width: 2)
              : isToday
              ? BorderSide(color: AppColors.cardBorder, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: 44,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${date.day}',
                  maxLines: 1,
                  style: AppText.body(
                    16,
                    weight: isToday || isSelected || solved
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: text,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Takvimin altındaki küçük açıklama: dolu = çözüldü, açık = yarım.
class _Legend extends StatelessWidget {
  const _Legend({required this.showInProgress});

  final bool showInProgress;

  @override
  Widget build(BuildContext context) {
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppText.body(13, color: AppColors.inkSoft)),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 20,
        runSpacing: 6,
        children: [
          item(AppColors.navy, 'Çözüldü'),
          if (showInProgress) item(AppColors.navySoft, 'Yarım kaldı'),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      icon: Icon(
        icon,
        size: 24,
        color: onPressed == null ? AppColors.faint : AppColors.navy,
      ),
    );
  }
}
