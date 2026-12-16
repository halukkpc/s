import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/settings_controller.dart';

/// Oyunda gerektiği anda bir kez çıkan ipuçları.
enum GameTip {
  /// Kâbus'u ilk açışta: yanlış hakkı.
  nightmare,

  /// İlk yanlış girişte: yanlışın nasıl görüneceği ve düzeltilmesi.
  firstMistake,

  /// Uzun süre ilerleme olmadığında: ipucu ve Teknikler.
  stuck,

  /// Orta ve üstü seviyede takılınca: kesişim dersi.
  stuckIntersections,
}

/// Şu an gösterilen ipucu; yoksa null. Gösterilen ipucu bir daha çıkmaz.
final gameTipProvider = NotifierProvider<GameTipController, GameTip?>(
  GameTipController.new,
);

class GameTipController extends Notifier<GameTip?> {
  static const storageKey = 'tips.seen';

  @override
  GameTip? build() => null;

  Set<String> get _seen => {
    ...?ref.read(sharedPreferencesProvider).getStringList(storageKey),
  };

  bool seen(GameTip tip) => _seen.contains(tip.name);

  /// [tip] daha önce gösterilmediyse gösterir ve görüldü sayar.
  void show(GameTip tip) {
    if (state != null || seen(tip)) return;
    ref.read(sharedPreferencesProvider).setStringList(storageKey, [
      ..._seen,
      tip.name,
    ]);
    state = tip;
  }

  void dismiss() => state = null;
}
