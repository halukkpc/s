import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bugünün tarihi (saat bilgisi olmadan). Testlerde override edilebilir.
///
/// Gece yarısı kendini yeniler. Uygulama arka plandayken zamanlayıcı
/// çalışmayabileceği için uygulama öne gelince de yenilenir (bkz. MainShell).
final todayProvider = Provider<DateTime>((ref) {
  final now = DateTime.now();
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(tomorrow.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return TrDate.dateOnly(now);
});

abstract final class TrDate {
  static const months = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];
  static const weekdays = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  static const weekdaysShort = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];
  static const weekdayInitials = ['P', 'S', 'Ç', 'P', 'C', 'C', 'P'];

  static String monthName(int month) => months[month - 1];
  static String weekday(DateTime d) => weekdays[d.weekday - 1];
  static String weekdayShort(DateTime d) => weekdaysShort[d.weekday - 1];
  static String weekdayInitial(DateTime d) => weekdayInitials[d.weekday - 1];

  /// "7 Aralık"
  static String dayMonth(DateTime d) => '${d.day} ${monthName(d.month)}';

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static int dayOfYear(DateTime d) =>
      DateTime.utc(
        d.year,
        d.month,
        d.day,
      ).difference(DateTime.utc(d.year)).inDays +
      1;

  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  /// "2026-12-07": kayıt anahtarı olarak kullanılır.
  static String key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// 252 → "04:12", 3725 → "1:02:05"
String formatClock(int totalSeconds) {
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
}
