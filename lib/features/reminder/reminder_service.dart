import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Günlük hatırlatma bildirimini planlar ya da iptal eder.
abstract interface class ReminderService {
  /// Bildirim izni ister; izin verildiyse true döner.
  Future<bool> requestPermission();

  /// Her gün [hour]:[minute]'te tekrarlanan bildirimi kurar (öncekinin yerine).
  Future<void> scheduleDaily({required int hour, required int minute});

  Future<void> cancel();

  /// Uygulama, kapalıyken bildirime dokunularak açıldıysa true.
  Future<bool> launchedFromNotification();

  /// Uygulama açıkken (ya da arka plandayken) bildirime dokunulunca çağrılır.
  set onTap(void Function()? callback);

  /// Bildirimlere izin var mı? Kullanıcı telefon ayarlarından kapatmış
  /// olabilir; bilinmiyorsa true döner.
  Future<bool> notificationsAllowed();
}

/// Testlerde ve bildirimi olmayan platformlarda kullanılır: hiçbir şey yapmaz.
class NoopReminderService implements ReminderService {
  const NoopReminderService();

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {}

  @override
  Future<void> cancel() async {}

  @override
  Future<bool> launchedFromNotification() async => false;

  @override
  set onTap(void Function()? callback) {}

  @override
  Future<bool> notificationsAllowed() async => true;
}

/// Hatırlatma bildirimine dokunulduğunu bildirir. Ana iskelet dinler,
/// günün bulmacasını açar ve isteği tüketir.
final openDailyRequestProvider = NotifierProvider<OpenDailyRequest, bool>(
  OpenDailyRequest.new,
);

class OpenDailyRequest extends Notifier<bool> {
  @override
  bool build() => false;

  void request() => state = true;

  void consume() => state = false;
}

/// Bildirim izninin şu anki durumu. Uygulama öne gelince yenilenir
/// (bkz. MainShell); izin kapalıyken ayarlar uyarı gösterir.
final notificationsAllowedProvider = FutureProvider<bool>(
  (ref) => ref.watch(reminderServiceProvider).notificationsAllowed(),
);

/// main() içinde [LocalReminderService] ile override edilir.
final reminderServiceProvider = Provider<ReminderService>(
  (ref) => const NoopReminderService(),
);

/// flutter_local_notifications ile cihazda yerel bildirim.
class LocalReminderService implements ReminderService {
  LocalReminderService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _id = 1;
  static const _title = 'Günün bulmacası hazır';
  static const _body = 'Bugünün bulmacası seni bekliyor.';

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _ready;

  Future<void> _init() => _ready ??= () async {
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } on Object catch (e) {
      // Saat dilimi bulunamazsa UTC kalır; bildirim yine de çalışır.
      debugPrint('Saat dilimi alınamadı: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_notify'),
        // İzin açılışta değil, kullanıcı hatırlatmayı açınca istenir.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (_) => _onTap?.call(),
    );
  }();

  void Function()? _onTap;

  @override
  set onTap(void Function()? callback) => _onTap = callback;

  @override
  Future<bool> launchedFromNotification() async {
    await _init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    return details?.didNotificationLaunchApp ?? false;
  }

  @override
  Future<bool> notificationsAllowed() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.areNotificationsEnabled() ?? true;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return (await ios.checkPermissions())?.isEnabled ?? true;
    }
    return true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {
    await _init();
    await _plugin.zonedSchedule(
      id: _id,
      title: _title,
      body: _body,
      scheduledDate: nextOccurrence(tz.TZDateTime.now(tz.local), hour, minute),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          'Günlük hatırlatma',
          channelDescription: 'Günün bulmacası için her gün bir hatırlatma',
          // Durum çubuğu için tek renkli ikon; vurgu rengi lacivert.
          icon: 'ic_stat_notify',
          color: Color(0xFF203C87),
        ),
        iOS: DarwinNotificationDetails(),
      ),
      // Tam zamanlı alarm izni gerektirmez; birkaç dakika kayabilir.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(id: _id);
  }
}

/// [now]'dan sonraki ilk [hour]:[minute] anı (bugün geçtiyse yarın).
@visibleForTesting
tz.TZDateTime nextOccurrence(tz.TZDateTime now, int hour, int minute) {
  var next = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );
  if (!next.isAfter(now)) {
    next = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + 1,
      hour,
      minute,
    );
  }
  return next;
}
