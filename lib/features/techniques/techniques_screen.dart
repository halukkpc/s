import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/content_column.dart';
import '../settings/widgets/settings_rows.dart';
import 'digit_row.dart';
import 'lesson_progress.dart';
import 'lessons.dart';
import 'technique_board.dart';

/// Teknikler: seviyelere göre gruplanmış ders listesi. Kendi çözülen
/// derslerde tik görünür.
class TechniquesScreen extends ConsumerWidget {
  const TechniquesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.watch(lessonProgressProvider);
    return SettingsPage(
      title: 'Teknikler',
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Takıldığında işine yarayacak çözüm yolları. Her derste önce '
            'kendin bulmayı dene.',
            style: AppText.body(15, color: AppColors.inkSoft),
          ),
        ),
        for (final MapEntry(key: tier, value: name) in lessonGroups.entries)
          SettingsGroup(
            label:
                '$name · ${lessons.where((l) => l.technique.tier == tier && done.contains(l.technique)).length}'
                '/${lessons.where((l) => l.technique.tier == tier).length}',
            rows: [
              for (final l in lessons)
                if (l.technique.tier == tier)
                  SettingsLinkRow(
                    icon: done.contains(l.technique)
                        ? Icons.check_circle_outline
                        : tier == 0
                        ? Icons.looks_one_outlined
                        : Icons.filter_2_outlined,
                    title: l.title,
                    subtitle: done.contains(l.technique)
                        ? '${l.summary} · Çözüldü'
                        : l.summary,
                    onTap: () =>
                        SettingsPage.open(context, LessonScreen(lesson: l)),
                  ),
            ],
          ),
      ],
    );
  }
}

/// Bir dersin sayfası: açıklama, örnek tahta, "Sen bul" ve adım adım
/// gösterim. "Başka örnek" aynı tekniği başka bir tahtada açar.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.lesson});

  final Lesson lesson;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  var _index = 0;
  late var _example = widget.lesson.example();

  /// 0: işaret yok … 3: sonuç (bkz. [TechniqueBoard.stage]).
  var _stage = 0;

  /// Oyuncu doğru cevabı kendisi buldu.
  var _solved = false;

  int? _selected;
  final _marked = <int>{};
  String? _feedback;

  bool get _finished => _solved || _stage >= 3;

  void _nextExample() => setState(() {
    _index++;
    _example = widget.lesson.example(_index);
    _stage = 0;
    _solved = false;
    _selected = null;
    _marked.clear();
    _feedback = null;
  });

  void _nextStage() => setState(() {
    _stage++;
    _feedback = null;
    if (_stage >= 3) {
      _selected = null;
      _marked.clear();
    }
  });

  void _tapCell(int i) {
    if (_finished || _example.grid.values[i] != 0) return;
    setState(() {
      _feedback = null;
      if (_example.step.isPlacement) {
        _selected = _selected == i ? null : i;
      } else if (!_marked.remove(i)) {
        _marked.add(i);
      }
    });
  }

  void _pickDigit(int d) {
    final problem = checkPlacement(_example.step, _selected!, d);
    problem == null ? _succeed() : setState(() => _feedback = problem);
  }

  void _checkMarks() {
    final problem = checkEliminations(_example.step, _marked);
    problem == null ? _succeed() : setState(() => _feedback = problem);
  }

  void _succeed() {
    ref.read(lessonProgressProvider.notifier).complete(widget.lesson.technique);
    setState(() {
      _solved = true;
      _stage = 3;
      _selected = null;
      _marked.clear();
      _feedback = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final step = _example.step;
    final width = math.min(
      MediaQuery.sizeOf(context).width,
      ContentColumn.maxWidth,
    );
    final boardSize = math.min(width - 40, 420.0);
    final texts = stageTexts(step);

    final String message;
    final Color messageColor;
    if (_solved) {
      message = 'Doğru! ${texts[2]}';
      messageColor = AppColors.navy;
    } else if (_feedback != null) {
      message = _feedback!;
      messageColor = AppColors.accent;
    } else if (_stage > 0) {
      message = texts[_stage - 1];
      messageColor = AppColors.ink;
    } else {
      message = lessonTask(step);
      messageColor = AppColors.inkSoft;
    }

    return SettingsPage(
      title: lesson.title,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            lesson.body,
            style: AppText.body(16, color: AppColors.ink, height: 1.45),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text(
              'Örnek ${_index % lesson.boards.length + 1}/${lesson.boards.length}',
              style: AppText.body(
                14,
                weight: FontWeight.w600,
                color: AppColors.inkSoft,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: _nextExample,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: AppColors.navy,
              ),
              child: Text(
                'Başka örnek',
                style: AppText.body(
                  14,
                  weight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Center(
          child: TechniqueBoard(
            size: boardSize,
            grid: _example.grid,
            step: step,
            stage: _stage,
            showCandidates: lesson.showCandidates,
            marked: _marked,
            selected: _selected,
            onTapCell: _finished ? null : _tapCell,
          ),
        ),
        const SizedBox(height: 12),
        if (step.isPlacement && _selected != null && !_finished) ...[
          DigitRow(onDigit: _pickDigit),
          const SizedBox(height: 12),
        ],
        Semantics(
          liveRegion: true,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body(
              15,
              weight: _stage > 0 || _solved || _feedback != null
                  ? FontWeight.w600
                  : FontWeight.w400,
              color: messageColor,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!_finished && !step.isPlacement) ...[
          PrimaryButton(
            label: 'Kontrol et',
            centered: true,
            height: 52,
            onPressed: _marked.isEmpty ? null : _checkMarks,
          ),
          const SizedBox(height: 10),
        ],
        if (_finished)
          PrimaryButton(
            label: 'Başka örnek',
            centered: true,
            height: 52,
            onPressed: _nextExample,
          )
        else
          OutlineButton(
            label: _stage == 0
                ? 'Adım adım göster'
                : 'Sonraki adım (${_stage + 1}/3)',
            height: 52,
            onPressed: _nextStage,
          ),
      ],
    );
  }
}
