import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/domain/difficulty.dart';
import '../settings/settings_controller.dart';

/// Bitirilen tek bir oyunun özeti.
class FinishedGame {
  const FinishedGame({
    required this.date,
    required this.difficulty,
    required this.seconds,
    required this.mistakes,
    required this.zen,
  });

  /// Oyunun bitirildiği gün (saat bilgisi olmadan).
  final DateTime date;
  final Difficulty difficulty;
  final int seconds;
  final int mistakes;

  /// Zen'de süre tutulmaz; süre istatistiklerine katılmaz.
  final bool zen;

  Map<String, Object> toJson() => {
    'date': date.toIso8601String(),
    'difficulty': difficulty.name,
    'seconds': seconds,
    'mistakes': mistakes,
    'zen': zen,
  };

  /// Bozuk ya da tanınmayan kayıtta null döner.
  static FinishedGame? tryParse(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final difficulty = Difficulty.values.asNameMap()[j['difficulty']];
      if (difficulty == null) return null;
      return FinishedGame(
        date: DateTime.parse(j['date'] as String),
        difficulty: difficulty,
        seconds: (j['seconds'] as num).toInt(),
        mistakes: (j['mistakes'] as num).toInt(),
        zen: j['zen'] as bool? ?? false,
      );
    } on Object {
      return null;
    }
  }
}

/// Bitirilen tüm oyunlar, eskiden yeniye. Cihazda saklanır.
final gameHistoryProvider =
    NotifierProvider<GameHistoryController, List<FinishedGame>>(
      GameHistoryController.new,
    );

class GameHistoryController extends Notifier<List<FinishedGame>> {
  static const storageKey = 'stats.games';

  @override
  List<FinishedGame> build() {
    final raw = ref.watch(sharedPreferencesProvider).getStringList(storageKey);
    return [...?raw?.map(FinishedGame.tryParse).nonNulls];
  }

  void add(FinishedGame game) {
    state = [...state, game];
    ref.read(sharedPreferencesProvider).setStringList(storageKey, [
      for (final g in state) jsonEncode(g.toJson()),
    ]);
  }

  /// Tüm geçmişi siler.
  void clear() {
    ref.read(sharedPreferencesProvider).remove(storageKey);
    state = const [];
  }
}
