import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Şu anki saat. Testlerde sabit bir anla override edilir.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Günün bölümü: selamlamanın ilk satırı buna göre seçilir.
enum DayPart {
  morning, // 05:00–11:59
  afternoon, // 12:00–17:59
  evening, // 18:00–22:59
  night; // 23:00–04:59

  static DayPart of(int hour) => switch (hour) {
    >= 5 && < 12 => morning,
    >= 12 && < 18 => afternoon,
    >= 18 && < 23 => evening,
    _ => night,
  };
}

/// Ana ekranın durumunun selamlamayı etkileyen kısmı.
class GreetingContext {
  const GreetingContext({
    required this.hour,
    required this.firstVisit,
    required this.solvedToday,
    required this.unfinished,
    required this.streak,
  });

  final int hour;

  /// Hiç bulmaca bitirilmemiş ve oynanan oyun yok.
  final bool firstVisit;

  /// Bugünün bulmacası çözüldü.
  final bool solvedToday;

  /// Yarım kalmış bir oyun var.
  final bool unfinished;

  /// Kesintisiz çözülen gün sayısı (bugün dahil, çözüldüyse).
  final int streak;

  DayPart get part => DayPart.of(hour);

  /// Aynı anahtarlı durumlarda seçilen selamlama korunur; anahtar değişince
  /// (gün bölümü ya da durum değişti) yeniden seçilir.
  String get key => '${part.name}|$_situation|$streak';

  String get _situation => firstVisit
      ? 'first'
      : solvedToday
      ? 'solved'
      : unfinished
      ? 'unfinished'
      : streak >= 2
      ? 'streak'
      : 'default';
}

/// Ekranda gösterilen selamlama: büyük başlık ve altında kısa bir satır.
class Greeting {
  const Greeting(this.title, this.line);

  final String title;
  final String line;
}

/// Günün bölümüne özgü başlıklar. "Merhaba" gibi saatten bağımsız
/// selamlar burada yok: "İyi akşamlar" ile aynı yerde dönüşümlü çıkmasın.
const _titles = {
  DayPart.morning: [
    'Günaydın',
    'Günaydın!',
    'Güzel bir sabah',
    'Hayırlı sabahlar',
  ],
  DayPart.afternoon: ['İyi günler', 'Tünaydın'],
  DayPart.evening: ['İyi akşamlar', 'Akşamın hayrolsun', 'Keyifli akşamlar'],
  DayPart.night: [
    'İyi geceler',
    'Selam, gece kuşu',
    'Geç oldu ama…',
    'Gece sessizliği',
  ],
};

/// Gün bölümünden bağımsız, her zaman uygun başlıklar.
const _welcome = ['Hoş geldin', 'Tekrar hoş geldin', 'Selam'];

const _lines = {
  DayPart.morning: [
    'Güne bir bulmacayla başla.',
    'Sabah zihni en keskin zihindir.',
    'Kahve hazırsa bulmaca da hazır.',
  ],
  DayPart.afternoon: [
    'Kısa bir mola, bir bulmaca.',
    'Öğleden sonra zihnini tazele.',
    'Bugünün bulmacası seni bekliyor.',
  ],
  DayPart.evening: [
    'Günü bir bulmacayla bitir.',
    'Akşam için güzel bir meydan okuma.',
    'Bugünün bulmacası seni bekliyor.',
  ],
  DayPart.night: [
    'Uyumadan önce bir bulmaca?',
    'Sakin bir gece, sakin bir zihin.',
    'Günü kapatmadan son bir bulmaca.',
  ],
};

/// [ctx] durumuna uygun bir selamlamayı [random] ile seçer.
Greeting pickGreeting(GreetingContext ctx, Random random) {
  T pick<T>(List<T> list) => list[random.nextInt(list.length)];

  if (ctx.firstVisit) {
    return Greeting(
      pick(['Hoş geldin', 'Hoş geldin!', 'Merhaba, hoş geldin']),
      pick([
        'İlk bulmacan seni bekliyor.',
        'Hazırsan ilk bulmacayla başlayalım.',
        'Kolaydan başla, kendi hızında ilerle.',
      ]),
    );
  }

  // Başlık çoğunlukla günün bölümüne göre, bazen genel bir karşılama.
  final title = random.nextInt(4) == 0
      ? pick(_welcome)
      : pick(_titles[ctx.part]!);

  final String line;
  if (ctx.solvedToday) {
    line = ctx.streak >= 2
        ? pick([
            '${ctx.streak} gündür aralıksız çözüyorsun.',
            'Seri ${ctx.streak} güne çıktı, böyle devam.',
          ])
        : pick([
            'Bugünün bulmacası tamam, tebrikler.',
            'Günlük bulmacayı çözdün. Biraz daha?',
          ]);
  } else if (ctx.unfinished) {
    line = pick([
      'Yarım kalan bulmacan seni bekliyor.',
      'Kaldığın yerden devam etmeye ne dersin?',
    ]);
  } else if (ctx.streak >= 2) {
    line = pick([
      '${ctx.streak} günlük serini bugün de sürdür.',
      'Serin ${ctx.streak} günde; bugünü de ekle.',
    ]);
  } else {
    line = pick(_lines[ctx.part]!);
  }
  return Greeting(title, line);
}
