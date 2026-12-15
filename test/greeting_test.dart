// Ana ekran selamlaması: günün saatine ve duruma göre rastgele seçim.
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/app.dart';
import 'package:sudoku/core/widgets/app_nav_bar.dart';
import 'package:sudoku/core/widgets/common.dart';
import 'package:sudoku/core/utils/tr_date.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/home/greeting.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

GreetingContext _ctx({
  int hour = 9,
  bool firstVisit = false,
  bool solvedToday = false,
  bool unfinished = false,
  int streak = 0,
}) => GreetingContext(
  hour: hour,
  firstVisit: firstVisit,
  solvedToday: solvedToday,
  unfinished: unfinished,
  streak: streak,
);

/// Bir durum için çok sayıda seçimde çıkan tüm başlıklar ve satırlar.
(Set<String>, Set<String>) _all(GreetingContext ctx) {
  final titles = <String>{}, lines = <String>{};
  for (var seed = 0; seed < 300; seed++) {
    final g = pickGreeting(ctx, Random(seed));
    titles.add(g.title);
    lines.add(g.line);
  }
  return (titles, lines);
}

const _welcome = {'Hoş geldin', 'Tekrar hoş geldin', 'Selam'};

void main() {
  test('günün bölümleri saat sınırlarında doğru', () {
    expect(DayPart.of(4), DayPart.night);
    expect(DayPart.of(5), DayPart.morning);
    expect(DayPart.of(11), DayPart.morning);
    expect(DayPart.of(12), DayPart.afternoon);
    expect(DayPart.of(17), DayPart.afternoon);
    expect(DayPart.of(18), DayPart.evening);
    expect(DayPart.of(22), DayPart.evening);
    expect(DayPart.of(23), DayPart.night);
    expect(DayPart.of(0), DayPart.night);
  });

  test('başlık saate uygun: sabah "Günaydın", gece asla "Günaydın" değil', () {
    final (morning, _) = _all(_ctx(hour: 8));
    expect(morning, contains('Günaydın'));
    expect(
      morning.difference(_welcome).every((t) => !t.contains('akşam')),
      isTrue,
    );

    for (final hour in [13, 20, 2]) {
      final (titles, _) = _all(_ctx(hour: hour));
      expect(
        titles.any((t) => t.startsWith('Günaydın')),
        isFalse,
        reason: '$hour',
      );
    }
    final (evening, _) = _all(_ctx(hour: 20));
    expect(evening, contains('İyi akşamlar'));
    final (night, _) = _all(_ctx(hour: 1));
    expect(night, contains('İyi geceler'));
  });

  test('seçim rastgele: aynı durumda birden çok farklı yazı çıkar', () {
    final (titles, lines) = _all(_ctx(hour: 9));
    expect(titles.length, greaterThan(3));
    expect(lines.length, greaterThan(1));
    // Aynı tohum aynı sonucu verir (yalnızca seçim kaynağı rastgele).
    expect(
      pickGreeting(_ctx(), Random(7)).title,
      pickGreeting(_ctx(), Random(7)).title,
    );
  });

  test('ilk açılışta her zaman karşılama', () {
    for (final hour in [3, 9, 15, 21]) {
      final (titles, lines) = _all(_ctx(hour: hour, firstVisit: true));
      expect(titles.every((t) => t.contains('oş geldin')), isTrue);
      expect(
        lines.every((l) => l.contains('lk bulmaca') || l.contains('Kolaydan')),
        isTrue,
      );
    }
  });

  test('satır duruma göre: çözüldü, yarım oyun, seri', () {
    final (_, solved) = _all(_ctx(solvedToday: true, unfinished: true));
    expect(
      solved.every((l) => l.contains('tamam') || l.contains('çözdün')),
      isTrue,
      reason: 'çözüldüyse yarım oyundan önce gelir',
    );

    final (_, solvedStreak) = _all(_ctx(solvedToday: true, streak: 5));
    expect(solvedStreak.every((l) => l.contains('5')), isTrue);

    final (_, unfinished) = _all(_ctx(unfinished: true, streak: 4));
    expect(
      unfinished.every((l) => l.contains('Yarım') || l.contains('Kaldığın')),
      isTrue,
    );

    final (_, streak) = _all(_ctx(streak: 3));
    expect(streak.every((l) => l.contains('3')), isTrue);
  });

  test('durum anahtarı: gün bölümü ya da durum değişince değişir', () {
    expect(_ctx(hour: 8).key, _ctx(hour: 10).key);
    expect(_ctx(hour: 8).key, isNot(_ctx(hour: 13).key));
    expect(_ctx().key, isNot(_ctx(solvedToday: true).key));
    expect(_ctx(streak: 2).key, isNot(_ctx(streak: 3).key));
  });

  group('ana ekranda', () {
    Future<void> pump(
      WidgetTester tester,
      DateTime now, [
      Map<String, Object> values = const {},
    ]) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      SharedPreferences.setMockInitialValues({
        'tutorial.seen': true,
        ...values,
      });
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            puzzleRepositoryProvider.overrideWithValue(
              GeneratedPuzzleRepository.inline(),
            ),
            sharedPreferencesProvider.overrideWithValue(prefs),
            todayProvider.overrideWithValue(TrDate.dateOnly(now)),
            clockProvider.overrideWithValue(() => now),
          ],
          child: const SudokuApp(),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pump();
    }

    testWidgets('ilk açılışta üst solda karşılama gösterilir', (tester) async {
      await pump(tester, DateTime(2026, 12, 8, 8, 30));
      final title = find.textContaining('oş geldin');
      expect(title, findsOneWidget);
      // Üstte ve solda: günlük kartının üstünde, ekranın sol yarısında.
      final rect = tester.getRect(title);
      expect(rect.left, lessThan(60));
      expect(rect.top, lessThan(tester.getRect(find.text('Başla')).top));
    });

    for (final (size, name) in [
      (const Size(390, 844), 'telefon'),
      (const Size(412, 915), 'büyük telefon'),
      (const Size(820, 1180), 'tablet'),
    ]) {
      testWidgets(
        'kartlar selamlama ile menü arasındaki bölmenin ortasında: $name',
        (tester) async {
          await pump(tester, DateTime(2026, 12, 8, 8, 30));
          tester.view.physicalSize = size;
          await tester.pump();

          // Orta bölme: selamlamanın altı (+20 boşluk) ile menünün üstü (-20).
          final greeting = tester.getRect(
            find
                .ancestor(
                  of: find.textContaining('oş geldin'),
                  matching: find.byType(Column),
                )
                .first,
          );
          final menuTop = tester.getRect(find.byType(AppNavBar)).top;
          final cardTop = tester.getRect(find.byType(AppCard)).top;
          final buttonBottom = tester
              .getRect(find.byType(OutlineButton))
              .bottom;

          final above = cardTop - (greeting.bottom + 20);
          final below = (menuTop - 20) - buttonBottom;
          expect(above, greaterThan(0));
          expect(
            (above - below).abs(),
            lessThan(1),
            reason: 'üst $above, alt $below',
          );
        },
      );
    }

    testWidgets('bugün çözüldüyse sabah selamı ve tebrik satırı', (
      tester,
    ) async {
      await pump(tester, DateTime(2026, 12, 8, 9), {
        'records.daily': '{"2026-12-08":200}',
      });
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .toList();
      expect(
        texts.any((t) => t.contains('tamam') || t.contains('çözdün')),
        isTrue,
        reason: texts.take(6).join(' | '),
      );
    });
  });
}
