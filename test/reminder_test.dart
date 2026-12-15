import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:sudoku/app.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/reminder/reminder_service.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

/// Çağrıları kaydeden sahte servis.
class FakeReminderService implements ReminderService {
  FakeReminderService({this.grant = true});

  bool grant;
  final calls = <String>[];

  @override
  Future<bool> requestPermission() async {
    calls.add('permission');
    return grant;
  }

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {
    if (failSchedule) throw StateError('zamanlanamadı');
    calls.add('schedule $hour:$minute');
  }

  @override
  Future<void> cancel() async => calls.add('cancel');

  bool launched = false;
  void Function()? tap;

  @override
  Future<bool> launchedFromNotification() async => launched;

  @override
  set onTap(void Function()? callback) => tap = callback;

  bool allowed = true;
  bool failSchedule = false;

  @override
  Future<bool> notificationsAllowed() async => allowed;
}

Future<(ProviderContainer, FakeReminderService)> _container({
  bool grant = true,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final fake = FakeReminderService(grant: grant);
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      reminderServiceProvider.overrideWithValue(fake),
    ],
  );
  addTearDown(c.dispose);
  return (c, fake);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('izin verilince 09:00 için kurulur ve kalıcı olur', () async {
    final (c, fake) = await _container();
    expect(
      await c.read(settingsProvider.notifier).setDailyReminder(true),
      true,
    );
    expect(fake.calls, ['permission', 'schedule 9:0']);

    final (again, _) = await _container();
    expect(again.read(settingsProvider).dailyReminder, isTrue);
  });

  test('izin verilmezse kapalı kalır, hiçbir şey kurulmaz', () async {
    final (c, fake) = await _container(grant: false);
    expect(
      await c.read(settingsProvider.notifier).setDailyReminder(true),
      false,
    );
    expect(c.read(settingsProvider).dailyReminder, isFalse);
    expect(fake.calls, ['permission']);
  });

  test('saat değişince plan yenilenir, kapatınca iptal edilir', () async {
    final (c, fake) = await _container();
    final ctrl = c.read(settingsProvider.notifier);
    await ctrl.setReminderTime(20, 30); // Kapalıyken yalnızca kaydedilir.
    expect(fake.calls, isEmpty);
    await ctrl.setDailyReminder(true);
    await ctrl.setReminderTime(7, 15);
    await ctrl.setDailyReminder(false);
    expect(fake.calls, [
      'permission',
      'schedule 20:30',
      'schedule 7:15',
      'cancel',
    ]);
    expect(c.read(settingsProvider).reminderLabel, '07:15');
  });

  test('açılışta yalnızca açıksa yeniden kurulur', () async {
    SharedPreferences.setMockInitialValues({
      'settings.dailyReminder': true,
      'settings.reminderMinutes': 8 * 60 + 5,
    });
    final (c, fake) = await _container();
    await c.read(settingsProvider.notifier).syncReminder();
    expect(fake.calls, ['schedule 8:5']);
  });

  test('sonraki bildirim anı: saat geçtiyse ertesi gün', () {
    tz_data.initializeTimeZones();
    final ist = tz.getLocation('Europe/Istanbul');
    final morning = tz.TZDateTime(ist, 2026, 12, 31, 8, 0);
    expect(nextOccurrence(morning, 9, 0), tz.TZDateTime(ist, 2026, 12, 31, 9));
    final evening = tz.TZDateTime(ist, 2026, 12, 31, 21, 0);
    expect(nextOccurrence(evening, 9, 0), tz.TZDateTime(ist, 2027, 1, 1, 9));
  });

  testWidgets('ayarlardan açma, izin reddi ve saat satırı', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'tutorial.seen': true});
    final prefs = await SharedPreferences.getInstance();
    final fake = FakeReminderService(grant: false);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          puzzleRepositoryProvider.overrideWithValue(
            GeneratedPuzzleRepository.inline(),
          ),
          sharedPreferencesProvider.overrideWithValue(prefs),
          reminderServiceProvider.overrideWithValue(fake),
        ],
        child: const SudokuApp(),
      ),
    );
    await settle();
    await tester.tap(find.text('Ayarlar').last);
    await settle();
    await tester.tap(find.text('Hatırlatma'));
    await settle();
    await tester.ensureVisible(find.text('Günlük hatırlatma'));
    await settle();

    // İzin yok: kapalı kalır, açıklama gösterilir.
    await tester.tap(find.text('Günlük hatırlatma'));
    await settle();
    expect(find.textContaining('Bildirim izni verilmedi'), findsOneWidget);
    expect(find.text('Saat'), findsNothing);

    // İzin var: açılır, saat satırı çıkar.
    fake.grant = true;
    await tester.tap(find.text('Günlük hatırlatma'));
    await settle();
    expect(find.text('Her gün saat 09:00'), findsOneWidget);
    expect(find.text('Saat'), findsOneWidget);

    // Saat seçici Türkçe açılır.
    await tester.ensureVisible(find.text('Saat'));
    await settle();
    await tester.tap(find.text('Saat'));
    await settle();
    expect(find.text('Hatırlatma saati'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await settle();
    expect(find.text('Hatırlatma saati'), findsNothing);
  });

  test('kurulum hata verirse ayar ve saat değişmez', () async {
    final (c, fake) = await _container();
    final ctrl = c.read(settingsProvider.notifier);
    fake.failSchedule = true;
    await expectLater(ctrl.setDailyReminder(true), throwsStateError);
    expect(c.read(settingsProvider).dailyReminder, isFalse);

    fake.failSchedule = false;
    await ctrl.setDailyReminder(true);
    fake.failSchedule = true;
    await expectLater(ctrl.setReminderTime(21, 0), throwsStateError);
    expect(c.read(settingsProvider).reminderLabel, '09:00');
  });

  testWidgets('hata mesajı ve kapalı bildirim uyarısı', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'tutorial.seen': true});
    final prefs = await SharedPreferences.getInstance();
    final fake = FakeReminderService()..failSchedule = true;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          puzzleRepositoryProvider.overrideWithValue(
            GeneratedPuzzleRepository.inline(),
          ),
          sharedPreferencesProvider.overrideWithValue(prefs),
          reminderServiceProvider.overrideWithValue(fake),
        ],
        child: const SudokuApp(),
      ),
    );
    await settle();
    await tester.tap(find.text('Ayarlar').last);
    await settle();
    await tester.tap(find.text('Hatırlatma'));
    await settle();

    // Kurulum başarısız: mesaj çıkar, anahtar kapalı kalır.
    await tester.tap(find.text('Günlük hatırlatma'));
    await settle();
    expect(find.text('Hatırlatma kurulamadı. Lütfen tekrar dene.'), findsOne);
    expect(find.text('Saat'), findsNothing);

    // Açık ama telefon ayarlarından bildirimler kapalı: uyarı görünür.
    fake
      ..failSchedule = false
      ..allowed = false;
    await tester.tap(find.text('Günlük hatırlatma'));
    await settle();
    expect(find.text('Bildirimler kapalı'), findsOneWidget);

    await tester.tap(find.byTooltip('Geri'));
    await settle();
    expect(find.text('Bildirimler telefonda kapalı'), findsOneWidget);
  });
}
