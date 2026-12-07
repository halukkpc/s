import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/tr_date.dart';

/// Çözülen günlük bulmacalar: tarih anahtarı → en iyi süre (saniye).
final dailyRecordsProvider =
    NotifierProvider<DailyRecordsController, Map<String, int>>(
      DailyRecordsController.new,
    );

class DailyRecordsController extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() {
    // TODO: Kalıcı kayıt eklenene kadar tasarımdaki örnek veri:
    // bu ayın bugüne kadarki günleri çözülmüş, 2'si kaçırılmış.
    final today = ref.watch(todayProvider);
    return {
      for (var d = 1; d < today.day; d++)
        if (d != 2)
          TrDate.key(DateTime(today.year, today.month, d)): 300 + d * 47,
    };
  }

  void markSolved(DateTime date, int seconds) {
    final key = TrDate.key(date);
    final previous = state[key];
    if (previous != null && previous <= seconds) return;
    state = {...state, key: seconds};
  }
}
