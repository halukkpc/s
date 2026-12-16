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
import '../archive/month_sheet.dart';
import '../game/application/game_controller.dart';
import '../game/application/game_state.dart';
import '../game/data/puzzle_repository.dart';
import '../game/presentation/game_launcher.dart';
import '../stats/game_history.dart';
import 'buy_sheet.dart';
import 'greeting.dart';
import 'new_game_sheet.dart';

/// Ana ekran: günlük bulmaca kartı (aynı zamanda arşiv: ay başlığı, hafta
/// şeridi ve oklarla geçmiş günler; büyük tahta ve Başla), altında "Yeni oyun"
/// (yarım oyun varsa önce devam edilsin mi diye sorar). Sağ üstte Satın al.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static final _emptyBoard = List<int>.unmodifiable(List.filled(81, 0));

  /// Hafta şeridinde seçili gün; null ise bugün.
  DateTime? _picked;

  final _random = math.Random();

  /// Gösterilen selamlama ve seçildiği durum: durum aynı kaldıkça her
  /// yeniden çizimde değişmesin diye saklanır.
  Greeting? _greeting;
  String? _greetingKey;

  Greeting _greetingFor(GreetingContext ctx) {
    if (_greetingKey != ctx.key || _greeting == null) {
      _greetingKey = ctx.key;
      _greeting = pickGreeting(ctx, _random);
    }
    return _greeting!;
  }

  /// Arşivde geriye kaç ay gidilebileceği.
  static const monthsBack = 12;

  /// Karttaki tahta önizlemesi: kart içinin yaklaşık dörtte üçü.
  static double _boardSizeFor(double screenWidth) {
    final content = math.min(screenWidth, ContentColumn.maxWidth) - 40 - 34;
    return (content * 0.74).clamp(200.0, 320.0);
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    // Gün değiştiyse eski seçim geçersiz kalabilir; bugünden sonrası seçilemez.
    final selected = _picked != null && !_picked!.isAfter(today)
        ? _picked!
        : today;

    // Arşivin en eski günü: [monthsBack] ay öncesinin ilk günü.
    final earliest = DateTime(today.year, today.month - monthsBack);
    final canGoBack = !_mondayOf(selected)
        .isBefore(_mondayOf(earliest).add(const Duration(days: 7)));

    // Bulmaca hazırlanırken tahta boş görünür.
    final daily = ref.watch(dailyPuzzleProvider(selected)).value;
    final givens = daily?.givens ?? _emptyBoard;
    // Günlük ve "Yeni oyun" ayrı tutulur; biri diğerinin yerine geçmez.
    final dailyGame = ref.watch(unfinishedGameProvider(GameKind.daily));
    final freeGame = ref.watch(unfinishedGameProvider(GameKind.free));
    final records = ref.watch(dailyRecordsProvider);

    final selectedId = GameLauncher.dailyId(selected);
    final open = ref.watch(gameControllerProvider);
    // Tahta önizlemesinde seçili günün oyunu (yarım ya da az önce bitmiş).
    final activeDaily = dailyGame?.session.id == selectedId
        ? dailyGame
        : open?.session.id == selectedId
        ? open
        : null;
    final inProgress = dailyGame?.session.id == selectedId;
    final solved = records.containsKey(TrDate.key(selected)) && !inProgress;

    // Yarım bir "Yeni oyun" varsa "Yeni oyun"a basınca devam edilip
    // edilmeyeceği sorulur. Yarım günlük bulmaca buna karışmaz.
    final unfinished = freeGame;

    // "Süre 05:12 · 3 gün seri": seri yalnızca bugünün kartında. Zorluk
    // yazılmaz.
    final isToday = TrDate.sameDay(selected, today);
    final streak = currentStreak(records, today);
    final summary = [
      if (solved) 'Süre ${formatClock(records[TrDate.key(selected)]!)}',
      if (isToday && streak > 0) '$streak gün seri',
    ].join(' · ');

    void openDaily() => GameLauncher.openDaily(context, ref, selected);

    final greeting = _greetingFor(
      GreetingContext(
        hour: ref.watch(clockProvider)().hour,
        firstVisit:
            records.isEmpty &&
            ref.watch(gameHistoryProvider).isEmpty &&
            open == null &&
            dailyGame == null &&
            freeGame == null,
        solvedToday: records.containsKey(TrDate.key(today)),
        unfinished: dailyGame != null || freeGame != null,
        streak: streak,
      ),
    );

    // Ekran üç bölmedir: üstte selamlama, altta menü (MainShell'deki gezinme
    // çubuğu), arada kalan orta bölmenin tam ortasında günlük kart ve
    // "Yeni oyun". Kartlar sığmazsa (küçük ekran, büyük yazı) sayfa kayar.
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _GreetingHeader(greeting: greeting)),
                  const SizedBox(width: 12),
                  _BuyButton(onPressed: () => showBuySheet(context)),
                ],
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.fromLTRB(10, 16, 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Kart aynı zamanda arşiv: ay başlığı nerede
                          // olunduğunu söyler, dokununca bugüne döner.
                          _MonthTitle(
                            date: selected,
                            onOpen: () => _openMonth(
                              today: today,
                              selected: selected,
                              earliest: earliest,
                              records: records,
                              inProgress: dailyGame?.session.dailyDate,
                            ),
                            onToday: isToday
                                ? null
                                : () => setState(() => _picked = null),
                          ),
                          // Hafta şeridi; oklarla önceki haftalara (en çok
                          // [monthsBack] ay) geçilir, gelecek haftaya gidilemez.
                          Row(
                            children: [
                              _WeekArrow(
                                icon: Icons.chevron_left,
                                tooltip: 'Önceki hafta',
                                onPressed: !canGoBack
                                    ? null
                                    : () => setState(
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
                                  solved: (d) =>
                                      records.containsKey(TrDate.key(d)),
                                  onSelect: (d) => setState(() => _picked = d),
                                ),
                              ),
                              _WeekArrow(
                                icon: Icons.chevron_right,
                                tooltip: 'Sonraki hafta',
                                onPressed:
                                    _mondayOf(selected) == _mondayOf(today)
                                    ? null
                                    : () => setState(() {
                                        final next = DateTime(
                                          selected.year,
                                          selected.month,
                                          selected.day + 7,
                                        );
                                        _picked = next.isAfter(today)
                                            ? today
                                            : next;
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
                                  size: _boardSizeFor(
                                    MediaQuery.sizeOf(context).width,
                                  ),
                                  values: activeDaily?.values ?? givens,
                                  givens: givens,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          // Altta (varsa) tek satırda özet (süre, seri),
                          // altında tam genişlikte buton. Tarih hafta
                          // şeridinde seçili gün olarak zaten görünüyor.
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (summary.isNotEmpty) ...[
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
                                  const SizedBox(height: 12),
                                ],
                                PrimaryButton(
                                  label: solved
                                      ? 'Çözüldü'
                                      : inProgress
                                      ? 'Devam et'
                                      : 'Başla',
                                  centered: true,
                                  height: 52,
                                  icon: solved ? Icons.check : null,
                                  onPressed: openDaily,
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
            ),
          ),
        ],
      ),
    );
  }

  /// Ay takvimini açar; bir gün seçilirse kart o güne geçer.
  Future<void> _openMonth({
    required DateTime today,
    required DateTime selected,
    required DateTime earliest,
    required Map<String, int> records,
    DateTime? inProgress,
  }) async {
    final picked = await showMonthSheet(
      context,
      today: today,
      selected: selected,
      earliest: earliest,
      records: records,
      inProgress: inProgress,
    );
    if (picked == null || !mounted) return;
    setState(() => _picked = TrDate.sameDay(picked, today) ? null : picked);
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
    if (resume) return GameLauncher.resumeKind(context, ref, GameKind.free);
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

/// Ekranın üst solundaki selamlama: "Günaydın" ve altında duruma göre bir satır.
class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.greeting});

  final Greeting greeting;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(greeting.title, style: AppText.title(26)),
            const SizedBox(height: 4),
            Text(
              greeting.line,
              style: AppText.body(15, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartın üstündeki ay başlığı ("Aralık 2026"); dokununca ay takvimi açılır.
/// Geçmiş bir gün seçiliyken yanında "Bugün" görünür; dokununca bugüne dönülür.
class _MonthTitle extends StatelessWidget {
  const _MonthTitle({
    required this.date,
    required this.onOpen,
    required this.onToday,
  });

  final DateTime date;
  final VoidCallback onOpen;
  final VoidCallback? onToday;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(
      button: true,
      hint: 'Ay takvimini aç',
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            // Simge sağda durduğu için solda da aynı boşluk: yazı ortada kalır.
            padding: const EdgeInsets.only(left: 30, right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dar ekran ve büyük yazıda taşmak yerine küçülür.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${TrDate.monthName(date.month)} ${date.year}',
                      maxLines: 1,
                      style: AppText.body(
                        16,
                        weight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more, size: 18, color: AppColors.navy),
              ],
            ),
          ),
        ),
      ),
    );
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Başlık her zaman tam ortada (simetri); "Bugün" sağda durur.
          Semantics(header: true, child: title),
          if (onToday != null)
            Positioned(
              right: 0,
              child: TextButton(
                onPressed: onToday,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  foregroundColor: AppColors.navy,
                ),
                child: Text(
                  'Bugün',
                  style: AppText.body(
                    14,
                    weight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sağ üstteki "Satın al": vurgu renginde, göze çarpan küçük hap düğme.
class _BuyButton extends StatelessWidget {
  const _BuyButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Material(
        color: AppColors.accent,
        shape: const StadiumBorder(),
        elevation: 2,
        shadowColor: AppColors.accent.withValues(alpha: 0.5),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 14, 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.workspace_premium, size: 18, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  'Satın al',
                  style: AppText.body(
                    14,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
