// Yarım kalan oyunun kaydı: tahta, notlar, hamle geçmişi, bekleyen ipucu,
// süre ve sayaçlar aynen geri gelmeli; bozuk ya da eksik kayıtta uygulama
// çökmemeli ve güvenli bir duruma düşmeli.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sudoku/features/game/application/game_controller.dart';
import 'package:sudoku/features/game/application/game_state.dart';
import 'package:sudoku/features/game/application/game_storage.dart';
import 'package:sudoku/features/game/data/puzzle_repository.dart';
import 'package:sudoku/features/game/domain/difficulty.dart';
import 'package:sudoku/features/settings/settings_controller.dart';

final _puzzle = const SamplePuzzleRepository().sample(Difficulty.hard);
final _empties = [
  for (var i = 0; i < 81; i++)
    if (_puzzle.givens[i] == 0) i,
];
const _session = GameSession(id: 't', title: 'Test', subtitle: 'Zor');

/// Kayıtlı bir oyunun JSON'u; [edit] ile bozulup yeniden kodlanır.
String _saved(GameState s, [void Function(Map<String, dynamic> m)? edit]) {
  final m = jsonDecode(GameStorage.encode(s)) as Map<String, dynamic>;
  edit?.call(m);
  return jsonEncode(m);
}

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  ProviderContainer open() {
    final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// Notlar, yanlış ve doğru girişler, silme ve gösterilmiş bir ipucu içeren oyun.
  GameState playSome(ProviderContainer c) {
    final ctrl = c.read(gameControllerProvider.notifier)
      ..start(_session, _puzzle);
    final a = _empties[0], b = _empties[1], d = _empties[2];
    ctrl
      ..select(a)
      ..toggleNotes()
      ..input(1)
      ..input(9)
      ..toggleNotes()
      ..select(b)
      ..input(_puzzle.solution[b] % 9 + 1) // yanlış
      ..input(_puzzle.solution[b])
      ..select(d)
      ..input(_puzzle.solution[d])
      ..erase()
      ..toggleNotes() // not modu açık kaydedilsin
      ..select(_empties[5])
      ..hint(); // gösterildi, henüz yazılmadı
    return c.read(gameControllerProvider)!;
  }

  group('kaydet ve geri yükle', () {
    test(
      'tahta, notlar, geçmiş, ipucu, süre ve sayaçlar birebir geri gelir',
      () {
        final c = open();
        final played = playSome(c).copyWith(elapsedSeconds: 347);
        final back = GameStorage.decode(GameStorage.encode(played))!;

        expect(back.values, played.values);
        expect(back.notes, played.notes);
        expect(back.selected, played.selected);
        expect(back.notesMode, isTrue);
        expect(back.hintsLeft, played.hintsLeft);
        expect(back.elapsedSeconds, 347);
        expect(back.mistakes, 1);
        expect(back.paused, isTrue, reason: 'açılışta duraklatılmış gelir');
        expect(back.completed, isFalse);
        expect(back.session.id, _session.id);
        expect(back.session.zen, isFalse);
        expect(back.puzzle.difficulty, Difficulty.hard);

        expect(back.history.length, played.history.length);
        for (var k = 0; k < played.history.length; k++) {
          expect(
            back.history[k].values,
            played.history[k].values,
            reason: '$k',
          );
          expect(back.history[k].notes, played.history[k].notes, reason: '$k');
        }

        final hint = played.pendingHint!;
        expect(back.pendingHint?.cell, hint.cell);
        expect(back.pendingHint?.digit, hint.digit);
        expect(back.pendingHint?.reason, hint.reason);
        expect(back.pendingHint?.technique, hint.technique);
        expect(back.pendingHint?.support, hint.support);
      },
    );

    test(
      'yeniden açılınca geri al, kapanmadan önceki hamleleri sırayla geri alır',
      () {
        final first = open();
        final played = playSome(first);
        final history = played.history;

        final second = open();
        final ctrl = second.read(gameControllerProvider.notifier)..resume();
        for (var k = history.length - 1; k >= 0; k--) {
          ctrl.undo();
          final s = second.read(gameControllerProvider)!;
          expect(s.values, history[k].values, reason: '$k');
          expect(s.notes, history[k].notes, reason: '$k');
        }
        expect(second.read(gameControllerProvider)!.canUndo, isFalse);
      },
    );

    test(
      'kapanmadan önce gösterilen ipucu, açılınca hak harcamadan yazılır',
      () {
        final played = playSome(open());
        final hint = played.pendingHint!;
        final second = open();
        second.read(gameControllerProvider.notifier)
          ..resume()
          ..hint(); // bekleyen ipucu varken ikinci basış yazar
        final s = second.read(gameControllerProvider)!;
        expect(s.values[hint.cell], hint.digit);
        expect(s.hintsLeft, played.hintsLeft);
      },
    );

    test('Zen ve günlük oturum bilgisi korunur', () {
      final s = GameState.initial(
        GameSession(
          id: 'daily-2026-12-08',
          title: 'Günün bulmacası',
          subtitle: 'Zor',
          dailyDate: DateTime(2026, 12, 8),
          zen: true,
        ),
        _puzzle,
      );
      final back = GameStorage.decode(GameStorage.encode(s))!;
      expect(back.session.zen, isTrue);
      expect(back.session.dailyDate, DateTime(2026, 12, 8));
      expect(back.session.title, 'Günün bulmacası');
    });

    test('süre ilerlerken kayıt 10 saniyede bir güncellenir', () {
      final c = open();
      c.read(gameControllerProvider.notifier).start(_session, _puzzle);
      int savedSeconds() =>
          GameStorage.decode(prefs.getString(GameStorage.key))!.elapsedSeconds;

      final ctrl = c.read(gameControllerProvider.notifier);
      void tick() => ctrl.state = ctrl.state!.copyWith(
        elapsedSeconds: ctrl.state!.elapsedSeconds + 1,
      );
      for (var k = 0; k < 9; k++) {
        tick();
      }
      expect(savedSeconds(), 0);
      tick();
      expect(savedSeconds(), 10);
      // Hamle anında süre de yazılır.
      tick();
      ctrl
        ..select(_empties.first)
        ..input(_puzzle.solution[_empties.first]);
      expect(savedSeconds(), 11);
    });

    test('oyun bitince ya da atılınca kayıt silinir', () {
      final c = open();
      final ctrl = c.read(gameControllerProvider.notifier)
        ..start(_session, _puzzle);
      ctrl
        ..select(_empties.first)
        ..input(1);
      expect(prefs.getString(GameStorage.key), isNotNull);
      ctrl.discard();
      expect(prefs.getString(GameStorage.key), isNull);
    });

    test('eski sürüm (1) kaydı geçmişsiz olarak yüklenir', () {
      final played = playSome(open());
      final raw = _saved(played, (m) {
        m['v'] = 1;
        m.remove('history');
        m.remove('hint');
      });
      final back = GameStorage.decode(raw)!;
      expect(back.values, played.values);
      expect(back.notes, played.notes);
      expect(back.history, isEmpty);
      expect(back.pendingHint, isNull);
    });
  });

  group('bozuk ya da eksik kayıt', () {
    late GameState played;
    setUp(() => played = playSome(open()));

    test('oyunu geçersiz kılan bozulmalarda null döner (çökmez)', () {
      final cases = <String, void Function(Map<String, dynamic>)>{
        'bilinmeyen sürüm': (m) => m['v'] = 99,
        'sürüm yok': (m) => m.remove('v'),
        'tahta eksik': (m) => m.remove('values'),
        'tahta kısa': (m) => m['values'] = '123',
        'tahtada harf': (m) =>
            m['values'] = 'x${(m['values'] as String).substring(1)}',
        'tahta sayı türünde': (m) => m['values'] = 5,
        'notlar eksik': (m) => m.remove('notes'),
        'notlar 80 tane': (m) => m['notes'] = List.filled(80, 0),
        'notlar metin': (m) => m['notes'] = 'abc',
        'bulmaca yok': (m) => m.remove('puzzle'),
        'bilinmeyen zorluk': (m) =>
            (m['puzzle'] as Map)['difficulty'] = 'efsane',
        'çözümde boş hücre': (m) => (m['puzzle'] as Map)['solution'] =
            '0${((m['puzzle'] as Map)['solution'] as String).substring(1)}',
        'verilen hücre değişmiş': (m) {
          final v = (m['values'] as String).split('');
          final i = _puzzle.givens.indexWhere((x) => x != 0);
          v[i] = '${_puzzle.givens[i] % 9 + 1}';
          m['values'] = v.join();
        },
        'oturum yok': (m) => m.remove('session'),
        'süre metin': (m) => m['elapsed'] = 'on',
        'süre negatif': (m) => m['elapsed'] = -5,
        'hata sayısı negatif': (m) => m['mistakes'] = -1,
        'zen türü yanlış': (m) => (m['session'] as Map)['zen'] = 'evet',
      };
      for (final MapEntry(key: name, value: edit) in cases.entries) {
        expect(GameStorage.decode(_saved(played, edit)), isNull, reason: name);
      }
      for (final raw in ['', 'null', '[]', '{', '"metin"', '{"v":2}']) {
        expect(GameStorage.decode(raw), isNull, reason: raw);
      }
    });

    test('bitmiş bir oyunun kaydı geri getirilmez', () {
      final raw = _saved(played, (m) => m['values'] = _puzzle.solution.join());
      expect(GameStorage.decode(raw), isNull);
    });

    test('yalnızca geçmiş bozuksa oyun yüklenir, geçmiş boş olur', () {
      final cases = <String, Object?>{
        'liste değil': 'bozuk',
        'öğe türü yanlış': [1, 2],
        'kısa tahta': [
          {'v': '12', 'n': List.filled(81, 0)},
        ],
        'verilen hücre değişmiş': [
          {'v': List.filled(81, 0).join(), 'n': List.filled(81, 0)},
        ],
        'notlar eksik': [
          {'v': _puzzle.givens.join()},
        ],
      };
      for (final MapEntry(key: name, value: history) in cases.entries) {
        final back = GameStorage.decode(
          _saved(played, (m) => m['history'] = history),
        );
        expect(back, isNotNull, reason: name);
        expect(back!.values, played.values, reason: name);
        expect(back.history, isEmpty, reason: name);
      }
    });

    test('tutarsız bekleyen ipucu atılır, oyun yüklenir', () {
      final hint = played.pendingHint!;
      final given = _puzzle.givens.indexWhere((v) => v != 0);
      final cases = <String, Object?>{
        'nesne değil': 3,
        'hücre aralık dışı': {'cell': 81, 'digit': 1, 'reason': 'x'},
        'verilen hücre': {
          'cell': given,
          'digit': _puzzle.solution[given],
          'reason': 'x',
        },
        'yanlış rakam': {
          'cell': hint.cell,
          'digit': hint.digit % 9 + 1,
          'reason': 'x',
        },
        'gerekçe yok': {'cell': hint.cell, 'digit': hint.digit},
      };
      for (final MapEntry(key: name, value: raw) in cases.entries) {
        final back = GameStorage.decode(_saved(played, (m) => m['hint'] = raw));
        expect(back, isNotNull, reason: name);
        expect(back!.pendingHint, isNull, reason: name);
      }
      // Bilinmeyen teknik adı: ipucu kalır, yalnızca teknik bilinmez.
      final back = GameStorage.decode(
        _saved(played, (m) => (m['hint'] as Map)['technique'] = 'yokBöyle'),
      )!;
      expect(back.pendingHint?.cell, hint.cell);
      expect(back.pendingHint?.technique, isNull);
    });

    test('aralık dışı değerler güvenli değere çekilir', () {
      final back = GameStorage.decode(
        _saved(played, (m) {
          m['selected'] = 500;
          m['hintsLeft'] = 99;
          m['notes'] = [for (var i = 0; i < 81; i++) 0xFFFF];
        }),
      )!;
      expect(back.selected, -1);
      expect(back.hintsLeft, GameState.maxHints);
      // Not maskesinde yalnızca 1..9 rakamlarının bitleri kalır.
      expect(back.notes.every((n) => n == 0x3FE), isTrue);
      expect(back.notesOf(0), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
    });

    test(
      'bozuk kayıtla açılış çökmez, kayıt silinir ve yeni oyun kaydedilebilir',
      () {
        prefs.setString(GameStorage.key, _saved(played, (m) => m['v'] = 99));
        final c = open();
        expect(c.read(gameControllerProvider), isNull);
        expect(prefs.getString(GameStorage.key), isNull);

        c.read(gameControllerProvider.notifier)
          ..start(_session, _puzzle)
          ..select(_empties.first)
          ..input(1);
        expect(GameStorage.decode(prefs.getString(GameStorage.key)), isNotNull);
      },
    );
  });
}
