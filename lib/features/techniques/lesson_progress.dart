import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sudoku_core/logic/step.dart' show Technique;
import '../settings/settings_controller.dart';

/// Oyuncunun "Sen bul" ile kendisi çözdüğü dersler. Cihazda saklanır.
final lessonProgressProvider =
    NotifierProvider<LessonProgressController, Set<Technique>>(
      LessonProgressController.new,
    );

class LessonProgressController extends Notifier<Set<Technique>> {
  static const storageKey = 'lessons.done';

  @override
  Set<Technique> build() {
    final names = Technique.values.asNameMap();
    final raw = ref.watch(sharedPreferencesProvider).getStringList(storageKey);
    return {for (final n in raw ?? const <String>[]) ?names[n]};
  }

  void complete(Technique t) {
    if (state.contains(t)) return;
    state = {...state, t};
    ref.read(sharedPreferencesProvider).setStringList(storageKey, [
      for (final t in state) t.name,
    ]);
  }

  /// Tüm ilerlemeyi siler.
  void clear() {
    ref.read(sharedPreferencesProvider).remove(storageKey);
    state = const {};
  }
}
