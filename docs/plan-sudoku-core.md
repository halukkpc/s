# Plan: Yeni bulmaca çekirdeği (rapor yol haritası, Sürüm 0–3)

Kaynak: "Flutter ile Sudoku: Çözücü, Üretici ve Zorluk Derecelendirici Araştırma Raporu".
Amaç: geçici `generator.dart` yerine tekniğe göre derecelendiren, tohumla tekrarlanabilir
ve arayüzü dondurmayan bir üretici; ipucu özelliğinin aynı mantıksal çözücüye taşınması.

Kapsam dışı (sonraki iş): X-Wing üstü teknikler (XY-Wing, XYZ-Wing, Skyscraper, UR),
önceden üretilmiş bulmaca bankası ve `tool/build_bank.dart`, zincirler.

---

## 1. Bugünkü durum (bağlantı noktaları)

| Yer | Ne yapıyor | Değişecek mi |
|---|---|---|
| `domain/generator.dart` | `dart:math Random(seed)`, ipucu sayısı hedefi, `countSolutions` | Silinir |
| `domain/hints.dart` | Yalnızca tek yer / tek aday; bulamazsa "ileri teknik" deyip cevabı veriyor | Mantıksal çözücüye taşınır |
| `domain/sudoku.dart` | `Sudoku.row/col/box/peers`, `unitsOf` (tahta ızgarası da kullanıyor) | Kalır |
| `data/puzzle_repository.dart` | **Senkron** `daily(date)` / `random(d)`; günlükler bellekte önbellekte | Asenkron olur |
| `home_screen.dart:47`, `archive_screen.dart:205` | `build` içinde `daily(date)` çağırıyor | `FutureProvider` kullanır |
| `game_launcher.dart:30,66` | `daily` / `random` sonucu ile oyunu başlatıyor | `await` eder |
| `game_storage.dart` | Kayıtlı oyun givens + solution'ı kendisi saklıyor | Değişmez (yarım oyunlar korunur) |
| Testler | `generator_test.dart`, `hints_test.dart`, `SamplePuzzleRepository` kullanan testler | Güncellenir |

---

## 2. Yeni yapı

`lib/sudoku_core/` — Flutter'a bağımlı olmayan saf Dart (ileride CLI'dan da çalışacak).

```
lib/sudoku_core/
  rng.dart            xorshift32 + kendi Fisher–Yates karıştırması
  board.dart          bit maskeli tahta, MRV, countSolutions(limit), solve
  generate_grid.dart  rastgele dolu ızgara (MRV + karıştırılmış adaylar)
  dig.dart            180° simetrik çift silme, ardından tekli silme; geri ekleme
  logic/
    candidates.dart   81 hücre × 9 bit aday maskesi, yerleştir/ele
    step.dart         Step: teknik, yerleştirmeler, elemeler, vurgulanacak hücreler
    techniques.dart   her teknik: Candidates → Step?  (kolaydan zora sıralı liste)
    logic_solver.dart nextStep(), solveAll() → adım listesi
  rating.dart         Rating(enZorTeknik, toplamPuan, çözülebildi mi)
  generate.dart       generatePuzzle(level, seed) — üret ve filtrele, düğüm bütçeli
```

### 2.1 Teknikler ve deneme sırası

Çözücü teknikleri bu sırayla dener. Sıra seviye gruplarını izler. X-Wing'in SE puanı
(3.2) Hidden Pair'den (3.4) düşük olsa da Zor grubunda olduğu için çiftlerden sonra gelir.

| Teknik | SE | Ağırlık (toplam puan için) |
|---|---|---|
| Full House | 1.0 | 4 |
| Hidden Single (kutu) | 1.2 | 14 |
| Hidden Single (satır/sütun) | 1.5 | 14 |
| Naked Single | 2.3 | 4 |
| Pointing | 2.6 | 50 |
| Claiming | 2.8 | 50 |
| Naked Pair | 3.0 | 60 |
| Hidden Pair | 3.4 | 70 |
| Naked Triple | 3.6 | 80 |
| Hidden Triple | 4.0 | 100 |
| X-Wing | 3.2 | 140 |
| Swordfish | 3.8 | 150 |

Ağırlıklar HoDoKu'nun mantığını izleyen başlangıç değerleri; kalibrasyon Sürüm 4'te.
Rapordaki "Direct" varyantları (Direct Pointing vb.) eklenmiyor; gereksiz karmaşıklık.

### 2.2 Seviye eşlemesi (mevcut 6 seviye korunur)

Kayıtlı oyunlar, istatistikler ve ayarlar `Difficulty.name` kullandığı için enum değişmez.

| Seviye | Koşul | Üretim |
|---|---|---|
| Çok kolay | Yalnızca tekliler, en zor adım ≤ Hidden Single | Minimal bulmacaya çözümden ipucu geri eklenir (hedef ~40–45) |
| Kolay | Yalnızca tekliler (Naked Single dahil) | Minimal bulmaca, filtre |
| Orta | En zor adım Pointing/Claiming/çiftler | Üret ve filtrele |
| Zor | En zor adım üçlüler / X-Wing / Swordfish | Üret ve filtrele |
| Uzman | Bizim teknik setimizle çözülemiyor (ama tek çözümlü) | Geçici: üret ve filtrele, en az ipuçlu aday seçilir |
| Kâbus | Uzman ile aynı koşul, ek olarak ≤ 24 ipucu tercih edilir | Geçici, aynı |

Uzman/Kâbus, Sürüm 4'teki teknikler ve banka gelene kadar "en iyi çaba"dır: tahmin
gerektirebilir. Bunu bilerek kabul ediyoruz.

### 2.3 Tekrarlanabilirlik

- Tüm rastgelelik `Rng`'den gelir; `dart:math`, `List.shuffle`, `Set`/`Map` sırası kullanılmaz.
- Süreye bağlı sınır yok; her seviye için **deneme sayısı** ve **düğüm bütçesi** var.
  Böylece aynı tohum her cihazda ve her Dart sürümünde aynı bulmacayı verir.
- Bütçe dolarsa o ana kadar bulunan en yakın aday döner (Zor istenip Orta çıkarsa
  bulmaca yine de geçerli olur, `difficulty` alanı istenen seviyeyi taşır). Bu durumların
  ne kadar sık olduğunu ölçüm testiyle görürüz.

### 2.4 Asenkron depo ve isolate

```dart
abstract interface class PuzzleRepository {
  Future<Puzzle> daily(DateTime date);
  Future<Puzzle> random(Difficulty difficulty);
}
```

- `GeneratedPuzzleRepository` üretimi `Isolate.run` içinde yapar; günlükleri
  `Map<String, Future<Puzzle>>` olarak önbellekler (aynı gün için tek üretim).
- `dailyPuzzleProvider = FutureProvider.family<Puzzle, DateTime>`; ana ekran ve arşiv bunu
  izler. Yüklenirken küçük tahta yerine boş tahta + ilerleme göstergesi.
- `GameLauncher.openDaily/openNew/startNew` `await` eder; yükleme sırasında buton kilitlenir.
- Uygulama açılırken bugünün bulmacası önceden istenir, böylece ana ekranda bekleme olmaz.
- `SamplePuzzleRepository` `Future.value` döndürür; widget testleri `pumpAndSettle` ile çalışır.

### 2.5 İpucu (hint)

Arayüz bugün "hücre + rakam + gerekçe" gösterip ikinci basışta yazıyor; bu akış korunur.

1. Yanlış girilmiş rakam varsa önce o (bugünkü davranış).
2. Adaylar **oyuncunun notlarından değil**, verililer + doğru girişlerden hesaplanır.
3. Seçili hücre boşsa: mantıksal çözücü o hücreye bir yerleştirme bulana kadar ilerletilir.
4. Değilse: çözücünün bir sonraki yerleştirmesi alınır.
5. Yerleştirmeden önce eleme adımları (Pointing, Pair, X-Wing…) gerektiyse gerekçe
   bunları söyler, örn. *"Kutu 4'teki 7'ler aynı satırda (Pointing). Bu yüzden bu satırda
   7 yalnızca buraya girebilir."* Gerekçe zinciri en fazla 2 eleme adımını anar.
6. Çözücü takılırsa (Uzman/Kâbus) bugünkü yedek metin kalır.

`HintStep`'e `technique` alanı eklenir (testler ve ileride vurgulama için); mevcut alanlar aynı kalır.

---

## 3. Uygulama adımları

1. **Çekirdek (`rng`, `board`, `generate_grid`, `dig`)** ve birim testleri.
   `generator.dart`'taki `countSolutions` kullanımları `board.dart`'a yönlendirilir.
2. **Mantıksal çözücü**: adaylar, `Step`, teknikler tek tek; her teknik için doğruluk testi.
3. **Derecelendirici ve `generatePuzzle(level, seed)`**; seviye dağılımı ve süre ölçümü.
4. **Asenkron depo + isolate**; ana ekran, arşiv, başlatıcı ve testlerin güncellenmesi.
   `generator.dart` silinir.
5. **İpucunun mantıksal çözücüye taşınması**; `hints_test.dart` güncellenir.
6. `flutter analyze` + `flutter test`; uygulamayı açıp günlük bulmaca, yeni oyun ve ipucunu
   elle denemek.

Her adım ayrı commit; testler her adımda yeşil kalır.

## 4. Testler

- `countSolutions`: bilinen bulmacada 1; bir ipucu silinmiş minimal bulmacada 2;
  boş ızgarada `limit`'te durur; çakışan ipucunda 0.
- `Rng`: ilk 5 çıktı sabit "altın" listeyle aynı; aynı tohum → aynı bulmaca (her seviye).
- Her teknik: 200 rastgele bulmaca üzerinde çözücü koşturulur; hiçbir eleme çözümdeki
  rakamı silmez, hiçbir yerleştirme çözümle çelişmez.
- Derecelendirici: Kolay seviyede üretilen bulmacalar yalnızca teklilerle çözülür; Orta/Zor
  bulmacalarda en zor teknik seviyenin aralığında.
- Üretim süresi: seviye başına 10 tohum, ortalama süre testte raporlanır; Kolay/Orta/Zor için
  makul bir üst sınır (ilk ölçümden sonra belirlenecek).
- Mevcut widget/akış testleri asenkron depoyla geçer.

## 5. Riskler ve kararlar

| Konu | Etki | Öneri |
|---|---|---|
| Geçmiş günlerin bulmacaları değişir | Arşivde "çözüldü" görünen bir gün açılınca farklı bulmaca çıkar. Yarım kalan oyun etkilenmez (givens kayıtta). | Uygulama yayında değilse kabul et. Yayındaysa çözülmüş günlerin süresi korunur, yalnız bulmaca değişir. |
| Uzman/Kâbus tahmin gerektirebilir | Oyuncu takılabilir, ipucu "ileri teknik" der | Sürüm 4 ve bankaya kadar kabul |
| Zor seviye bütçe içinde bulunamayabilir | Daha kolay bir bulmaca verilir | Ölçüm testinde oranı izle; gerekirse deneme sayısını artır |
| Ana ekran ilk açılışta bekler | Kısa yükleme göstergesi | Açılışta önceden üretim |
| Web hedefi | Isolate yok | Android hedefi için sorun değil; web'de `Isolate.run` yerine doğrudan çalıştırma yedeği |

---

## 6. Uygulama notları (2026-12-15)

- Ölçüm (1000 tohum, simetrik silme): %65 yalnızca tekliler, %10 kesişim/çift,
  **%0,5 üçlü/balık**, %24 bizim setin ötesi. Zor seviye ortalama ~300 deneme istiyor
  (masaüstü JIT ~0,3 sn, en kötü ~1 sn). Deneme sınırı 1500; depo sıradaki bulmacayı
  önceden üretiyor. İpucu geri ekleyerek "setin ötesi"nden Zor'a inme denendi:
  bulmacalar çoğunlukla doğrudan tekliler grubuna düşüyor, işe yaramadı.
- Uzman ve Kâbus şimdilik "setin ötesi" bulmacalar (bkz. Bölüm 2.2); Sürüm 4'teki
  XY-Wing, XYZ-Wing vb. eklendiğinde bu gruptan bir kısmı Zor'a/Uzman'a dağılacak.
- Seçili hücre henüz tekliyle çözülemiyorsa ipucu yine o hücrenin cevabını verir;
  metin "önce başka hücreler çözülmeli" der (eskiden yanlış olarak "ileri teknik" diyordu).
- `Rng` yalnızca native (Android) hedefte tekrarlanabilir; web'de 32 bit çarpma farklı
  sonuç verir. Web hedeflenirse `_mix` yeniden yazılmalı.

## 7. Sürüm 4 (2026-12-15)

- Yeni teknikler: Açık/Gizli dörtlü (Zor grubu), Skyscraper, 2-String Kite, XY-Wing,
  XYZ-Wing, Benzersiz dikdörtgen (tip 1), Basit boyama (renk çakışması ve renk tuzağı)
  (Uzman grubu). 2000 rastgele bulmacada hiçbir adım çözümle çelişmedi.
- Gruplar: 0 tekliler, 1 kesişim/çift, 2 üçlü/dörtlü/balık, 3 kanat/desen/UR,
  4 setin ötesi. Seviyeler: Uzman = grup 3, Kâbus = grup 4 (zincir ya da tahmin
  gerekir, ≤ 24 ipucu tercih edilir).
- Ölçüm (1000 tohum, simetrik silme): %64 / %10 / %0,5 / %12 / %13. Üretim süresi
  (masaüstü JIT, 40 tohum ortalaması): Uzman ~36 ms, Kâbus ~37 ms, Zor ~410 ms
  (en kötü ~1,8 sn; 40'ta 1 kez sınır doldu ve Orta verildi).
- İpucu: oyuncu hücreleri farklı sırayla doldurunca benzersiz dikdörtgen gibi desenler
  kaybolabiliyor ve çözücü takılıyordu (Uzman'da 676 ipucunda 1). Takılınca verililerden
  yapılan çözümün elemeleri yedek olarak kullanılıyor.
- Yapılmadı: HoDoKu/Sudoku Explainer ile 100+ bulmacalık kalibrasyon (araçları indirip
  çalıştırmak gerekiyor). Ağırlıklar ve SE değerleri yaklaşık.

## 8. Karar: bulmaca bankası yok (2026-12-15)

Oyunda önceden üretilmiş bulmaca bankası olmayacak; tüm bulmacalar (günlükler dahil)
cihazda `sudoku_core` ile üretilmeye devam edecek. Rapordaki Sürüm 5 (`tool/build_bank.dart`,
asset olarak gömülü bulmacalar, tarih → indeks eşlemesi) uygulanmayacak. Sonuçları:

- Günlük bulmacanın her cihazda aynı çıkması `Rng` ve üretim kodunun değişmemesine bağlı;
  `generate`, teknikler ya da seviye eşiklerinde yapılan her değişiklik geçmiş günlerin
  bulmacalarını değiştirir. `board_test.dart`'taki altın liste bu yüzden korunmalı.
- Zor seviye cihazda üretilmeye devam ediyor (ortalama ~300 deneme); önceden üretme ve
  "hazırlanıyor" penceresi bu yüzden kalıcı.

## 9. Sürüm 6: zincirler (2026-12-15)

- Alternatif çıkarım zinciri (AIC) araması eklendi: güçlü bağla başlayıp biten, en fazla
  11 bağlı en kısa zincir. Tek rakamlı olanlar X-Chain, yalnızca iki adaylı hücrelerden
  geçenler XY-Chain, diğerleri "Zincir (AIC)" diye adlandırılıyor. 1500 rastgele
  bulmacada hiçbir adım çözümle çelişmedi.
- Gruplar: 4 zincirler, 5 setin ötesi. Setin ötesi %13'ten %1–6'ya indi.
- Kâbus artık grup 4: zincir gerektiren, tamamen mantıkla çözülebilen bulmacalar (≤ 24
  ipucu tercih edilir). İpucu, 12 Kâbus bulmacasının tamamında (695 ipucu) mantıkla çözüm
  buldu.
- Hız: üretimde derecelendirme hedefin bir üst grubunda kesiliyor; çözüm sayacı tablolarla
  hızlandı (çıktılar birebir aynı). Zor ~0,32 sn ortalama, en kötü ~1,4 sn (masaüstü JIT).
- Günlükler değişmedi: 2026-09-01'den itibaren 120 günün günlük bulmacası Sürüm 4 ile
  birebir aynı.
