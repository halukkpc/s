import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/tr_date.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/content_column.dart';
import '../../core/widgets/mini_board.dart';
import '../archive/daily_records.dart';
import '../game/application/game_controller.dart';
import '../game/application/game_state.dart';
import '../game/data/puzzle_repository.dart';
import '../game/presentation/game_launcher.dart';
import 'new_game_sheet.dart';

/// Ana ekran: günlük bulmaca kartı (hafta şeridi, büyük tahta, tarih ve Başla),
/// altında "Yeni oyun" (yarım oyun varsa önce devam edilsin mi diye sorar).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static final _emptyBoard = List<int>.unmodifiable(List.filled(81, 0));

  /// Hafta şeridinde seçili gün; null ise bugün.
  DateTime? _picked;

  /// Karttaki tahta önizlemesi: kart içinin yaklaşık üçte ikisi.
  static double _boardSizeFor(double screenWidth) {
    final content = math.min(screenWidth, ContentColumn.maxWidth) - 40 - 34;
    return (content * 0.63).clamp(180.0, 270.0);
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    // Gün değiştiyse eski seçim geçersiz kalabilir; bugünden sonrası seçilemez.
    final selected = _picked != null && !_picked!.isAfter(today)
        ? _picked!
        : today;

    // Bulmaca hazırlanırken tahta boş görünür; zorluk üretimden bağımsızdır.
    final daily = ref.watch(dailyPuzzleProvider(selected)).value;
    final difficulty = ref
        .watch(puzzleRepositoryProvider)
        .dailyDifficulty(selected);
    final givens = daily?.givens ?? _emptyBoard;
    final game = ref.watch(gameControllerProvider);
    final records = ref.watch(dailyRecordsProvider);

    final isSelectedDaily =
        game != null && game.session.id == GameLauncher.dailyId(selected);
    final activeDaily = isSelectedDaily ? game : null;
    final inProgress = activeDaily != null && !activeDaily.completed;
    final solved = records.containsKey(TrDate.key(selected)) && !inProgress;

    // Bellekte tek bir aktif oyun tutulur; seçili günün bulmacası değilse ve
    // bitmemişse "Yeni oyun"a basınca devam edilip edilmeyeceği sorulur.
    final unfinished = game != null && !game.completed && !isSelectedDaily
        ? game
        : null;

    // "Kolay · Süre 05:12 · 3 gün seri": seri yalnızca bugünün kartında.
    final isToday = TrDate.sameDay(selected, today);
    final streak = currentStreak(records, today);
    final summary = [
      difficulty.label,
      if (solved) 'Süre ${formatClock(records[TrDate.key(selected)]!)}',
      if (isToday && streak > 0) '$streak gün seri',
    ].join(' · ');

    void openDaily() => GameLauncher.openDaily(context, ref, selected);

    return SafeArea(
      child: SingleChildScrollView(
        // Üstte biraz nefes payı.
        padding: const EdgeInsets.fromLTRB(20, 52, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppCard(
              padding: const EdgeInsets.fromLTRB(10, 16, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hafta şeridi; oklarla önceki haftalara geçilir, gelecek
                  // haftaya gidilemez.
                  Row(
                    children: [
                      _WeekArrow(
                        icon: Icons.chevron_left,
                        tooltip: 'Önceki hafta',
                        onPressed: () => setState(
                          () => _picked = DateTime(
                            selected.year,
                            selected.month,
                            selected.day - 7,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _WeekStrip(
                          today: today,
                          selected: selected,
                          solved: (d) => records.containsKey(TrDate.key(d)),
                          onSelect: (d) => setState(() => _picked = d),
                        ),
                      ),
                      _WeekArrow(
                        icon: Icons.chevron_right,
                        tooltip: 'Sonraki hafta',
                        onPressed: _mondayOf(selected) == _mondayOf(today)
                            ? null
                            : () => setState(() {
                                final next = DateTime(
                                  selected.year,
                                  selected.month,
                                  selected.day + 7,
                                );
                                _picked = next.isAfter(today) ? today : next;
                              }),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 14, 0, 16),
                    child: Rule(),
                  ),
                  // Büyük tahta önizlemesi; dokununca bulmaca açılır.
                  Center(
                    child: Semantics(
                      button: true,
                      label: 'Bulmacayı aç',
                      child: GestureDetector(
                        onTap: openDaily,
                        child: MiniBoard(
                          size: _boardSizeFor(MediaQuery.sizeOf(context).width),
                          values: activeDaily?.values ?? givens,
                          givens: givens,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Altta solda tarih ve özet, sağda buton.
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  TrDate.dayMonth(selected),
                                  maxLines: 1,
                                  style: AppText.title(28),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.body(
                                  14,
                                  weight: FontWeight.w500,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 148,
                          child: PrimaryButton(
                            label: solved
                                ? 'Çözüldü'
                                : inProgress
                                ? 'Devam et'
                                : 'Başla',
                            height: 52,
                            icon: solved ? Icons.check : null,
                            onPressed: openDaily,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlineButton(
              label: 'Yeni oyun',
              height: 62,
              onPressed: () => _newGame(unfinished),
            ),
          ],
        ),
      ),
    );
  }

  /// Yarım oyun varsa önce sorar: kaldığı yerden devam mı, yeni oyun mu?
  /// Yeni oyun seçilirse yarım oyunun silineceği bu pencerede söylendiği için
  /// zorluk seçildikten sonra ayrıca sorulmaz.
  Future<void> _newGame(GameState? unfinished) async {
    if (unfinished == null) return showNewGameSheet(context, ref);
    final resume = await showChoiceDialog(
      context,
      title: 'Yarım oyunun var',
      message:
          '${_unfinishedName(unfinished)}${_unfinishedSummary(unfinished)}. '
          'Kaldığın yerden devam edebilir ya da yeni oyun başlatabilirsin; '
          'yeni oyun yarım oyunu siler.',
      cancelLabel: 'Yeni oyun',
      confirmLabel: 'Devam et',
    );
    if (resume == null || !mounted) return;
    if (resume) return GameLauncher.resume(context);
    return showNewGameSheet(context, ref, replaceConfirmed: true);
  }
}

/// "Orta · 04:12 · 42/81" (Zen'de süre tutulmaz: "Zen · Orta · 42/81").
String _unfinishedSummary(GameState g) => [
  if (g.session.zen) 'Zen',
  g.puzzle.difficulty.label,
  if (!g.session.zen) formatClock(g.elapsedSeconds),
  '${g.filledCount}/81',
].join(' · ');

/// Pazartesiden pazara bu haftanın günleri. Gelecek günler soluk ve seçilemez,
/// çözülmüş günlerin altında küçük bir nokta vardır.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.today,
    required this.selected,
    required this.solved,
    required this.onSelect,
  });

  final DateTime today;
  final DateTime selected;
  final bool Function(DateTime) solved;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    // Seçili günün haftası (oklarla önceki haftalara geçilebilir).
    final monday = _mondayOf(selected);
    final days = [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
    // Yedi gün yan yana sığmalı: yazı büyütmesi sınırlı, taşan yazı küçülür.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(children: [for (final d in days) Expanded(child: _day(d))]),
    );
  }

  Widget _day(DateTime d) {
    final isSelected = TrDate.sameDay(d, selected);
    final isToday = TrDate.sameDay(d, today);
    final future = d.isAfter(today);
    final numberColor = future ? AppColors.faint : AppColors.inkSoft;

    return Semantics(
      button: !future,
      selected: isSelected,
      label: '${TrDate.dayMonth(d)} ${TrDate.weekday(d)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: future ? null : () => onSelect(d),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                TrDate.weekdayInitial(d),
                maxLines: 1,
                style: AppText.body(
                  13,
                  weight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday ? AppColors.ink : AppColors.inkSoft,
                ),
              ),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              // En çok 40; dar ekranda sütuna sığacak kadar daralır.
              constraints: const BoxConstraints(maxWidth: 40),
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.navy : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
              ),
              // Kenarlarda boşluk: dar ekranda iki haneli tarihler birbirine değmez.
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${d.day}',
                  maxLines: 1,
                  style: AppText.body(
                    18,
                    weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? AppColors.onInk : numberColor,
                    height: 1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: solved(d) ? AppColors.navy : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [d] gününün haftasının pazartesisi.
DateTime _mondayOf(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - 1));

/// Hafta şeridinin iki ucundaki oklar.
class _WeekArrow extends StatelessWidget {
  const _WeekArrow({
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
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 32, height: 44),
      icon: Icon(
        icon,
        size: 22,
        color: onPressed == null ? AppColors.faint : AppColors.navy,
      ),
    );
  }
}

/// Pencerede yarım oyunun adı: günlük/arşiv bulmacasıysa tarihi, değilse boş
/// (özet zaten zorluğu söyler).
String _unfinishedName(GameState g) {
  final date = g.session.dailyDate;
  return date == null ? '' : '${TrDate.dayMonth(date)} bulmacası · ';
}
