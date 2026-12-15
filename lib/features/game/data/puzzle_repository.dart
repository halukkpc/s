import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/tr_date.dart';
import '../../../sudoku_core/generate.dart';
import '../../../sudoku_core/rng.dart';
import '../domain/difficulty.dart';
import '../domain/puzzle.dart';

/// Bulmaca kaynağı; ekranlar bu arayüzü kullanır.
abstract interface class PuzzleRepository {
  Future<Puzzle> daily(DateTime date);
  Future<Puzzle> random(Difficulty difficulty);

  /// Günlük bulmacanın zorluğu (bulmacayı üretmeden).
  Difficulty dailyDifficulty(DateTime date);
}

final puzzleRepositoryProvider = Provider<PuzzleRepository>(
  (ref) => GeneratedPuzzleRepository(),
);

/// Günün bulmacası; ana ekran ve arşiv bunu izler.
final dailyPuzzleProvider = FutureProvider.family<Puzzle, DateTime>(
  (ref, date) => ref.watch(puzzleRepositoryProvider).daily(date),
);

/// Bir tohumla bulmaca üreten fonksiyon; varsayılanı ayrı bir isolate'te çalışır.
typedef PuzzleRunner = Future<GeneratedPuzzle> Function(Level level, int seed);

Future<GeneratedPuzzle> _inIsolate(Level level, int seed) => kIsWeb
    ? Future(() => generate(level, seed))
    : Isolate.run(() => generate(level, seed));

Future<GeneratedPuzzle> _inline(Level level, int seed) =>
    Future.sync(() => generate(level, seed));

/// Cihazda üretilen bulmacalar (bkz. `sudoku_core`).
///
/// Günlük bulmaca tarihten türetilen tohumla üretilir: aynı gün her cihazda
/// ve her açılışta aynı, günden güne farklı. Yeni oyun istenince bir sonraki
/// bulmaca aynı zorlukta önceden üretilir; zor seviyeler birkaç yüz deneme
/// gerektirdiği için oyuncu böylece beklemez.
class GeneratedPuzzleRepository implements PuzzleRepository {
  GeneratedPuzzleRepository({Random? random, PuzzleRunner? run})
    : _random = random ?? Random(),
      _run = run ?? _inIsolate;

  /// Isolate kullanmadan, aynı iş parçacığında üretir (widget testleri için:
  /// sahte zamanlı testlerde isolate sonucu hiç gelmez).
  GeneratedPuzzleRepository.inline({Random? random})
    : this(random: random, run: _inline);

  final Random _random;
  final PuzzleRunner _run;

  /// Aynı gün için tek üretim.
  final _daily = <String, Future<Puzzle>>{};

  /// Zorluk başına önceden üretilmiş sıradaki bulmaca.
  final _next = <Difficulty, Future<Puzzle>>{};

  /// Günlük bulmacada çıkabilecek zorluklar.
  static const dailyDifficulties = [
    Difficulty.easy,
    Difficulty.medium,
    Difficulty.hard,
    Difficulty.expert,
  ];

  /// Günün zorluğu rastgele görünür ama yıl boyunca dengelidir: her yılın
  /// bir zorluk takvimi vardır; 365 (artık yılda 366) gün dört zorluğa
  /// olabildiğince eşit bölünür (91–92 gün) ve yıla özgü tohumla karıştırılır.
  /// Aynı gün her cihazda ve her açılışta aynı zorluk çıkar.
  @override
  Difficulty dailyDifficulty(DateTime date) =>
      _yearPlan(date.year)[TrDate.dayOfYear(date) - 1];

  static const _difficultySalt = 0x5BD1E995;

  /// Yılların zorluk takvimleri (bir kez kurulur).
  static final _plans = <int, List<Difficulty>>{};

  static List<Difficulty> _yearPlan(int year) => _plans.putIfAbsent(year, () {
    final days = DateTime.utc(year + 1).difference(DateTime.utc(year)).inDays;
    final rng = Rng(year ^ _difficultySalt);
    // Bölünmeyen artan günler (ör. 365 = 4 × 91 + 1) her yıl farklı
    // zorluklara gitsin diye zorluk sırası da karıştırılır.
    final order = List.of(dailyDifficulties);
    rng.shuffle(order);
    final n = order.length;
    final plan = [
      for (var k = 0; k < n; k++)
        for (var i = 0; i < days ~/ n + (k < days % n ? 1 : 0); i++) order[k],
    ];
    rng.shuffle(plan);
    return List.unmodifiable(plan);
  });

  static int _dailySeed(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  @override
  Future<Puzzle> daily(DateTime date) {
    final key = TrDate.key(date);
    return _daily.putIfAbsent(key, () {
      final future = _make(
        'daily-$key',
        dailyDifficulty(date),
        _dailySeed(date),
      );
      // Hata olursa bir dahaki istekte yeniden denensin.
      future.then<void>(
        (_) {},
        onError: (Object _) {
          _daily.remove(key);
        },
      );
      return future;
    });
  }

  @override
  Future<Puzzle> random(Difficulty difficulty) {
    final current = _next.remove(difficulty) ?? _fresh(difficulty);
    // Sıradakini, bu bulmaca hazır olduktan sonra üret (işlemciyi paylaşmasınlar).
    final next = current.then((_) => _fresh(difficulty));
    _next[difficulty] = next;
    next.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_next[difficulty], next)) _next.remove(difficulty);
      },
    );
    return current;
  }

  Future<Puzzle> _fresh(Difficulty difficulty) {
    final seed = _random.nextInt(1 << 31);
    return _make('gen-${difficulty.name}-$seed', difficulty, seed);
  }

  Future<Puzzle> _make(String id, Difficulty difficulty, int seed) async {
    final p = await _run(Level.values.byName(difficulty.name), seed);
    return Puzzle(
      id: id,
      difficulty: difficulty,
      givens: p.givens,
      solution: p.solution,
    );
  }
}

/// Testler için sabit kaynak: her istekte aynı örnek bulmacayı döndürür.
class SamplePuzzleRepository implements PuzzleRepository {
  const SamplePuzzleRepository();

  static const _givens =
      '530070000'
      '600195000'
      '098000060'
      '800060003'
      '400803001'
      '700020006'
      '060000280'
      '000419005'
      '000080079';

  static const _solution =
      '534678912'
      '672195348'
      '198342567'
      '859761423'
      '426853791'
      '713924856'
      '961537284'
      '287419635'
      '345286179';

  /// Senkron erişim (testlerde doğrudan bulmaca gerektiğinde).
  Puzzle sample(Difficulty difficulty, {String? id}) => Puzzle.fromStrings(
    id: id ?? 'sample-${difficulty.name}',
    difficulty: difficulty,
    givens: _givens,
    solution: _solution,
  );

  @override
  Difficulty dailyDifficulty(DateTime date) => Difficulty.medium;

  @override
  Future<Puzzle> daily(DateTime date) =>
      Future.value(sample(Difficulty.medium, id: 'sample-daily'));

  @override
  Future<Puzzle> random(Difficulty difficulty) =>
      Future.value(sample(difficulty));
}
