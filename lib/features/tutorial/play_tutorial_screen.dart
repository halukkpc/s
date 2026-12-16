import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Step;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/content_column.dart';
import '../../sudoku_core/board.dart' show digitsOf;
import '../../sudoku_core/logic/logic_solver.dart';
import '../techniques/digit_row.dart';
import '../techniques/lessons.dart';
import '../techniques/technique_board.dart';

/// İlk açılıştaki öğretici: anlatmak yerine oynatır. Üç küçük görev
/// (eksik rakam, kutuda tek yer, not almak) ve kısa bir özet. Her an
/// "Atla" ile geçilebilir; sunum hâli Ayarlar › Yardım'da durur.
class PlayTutorialScreen extends StatefulWidget {
  const PlayTutorialScreen({super.key});

  @override
  State<PlayTutorialScreen> createState() => _PlayTutorialScreenState();
}

enum _Task { rule, box, notes, summary }

class _PlayTutorialScreenState extends State<PlayTutorialScreen> {
  var _task = _Task.rule;

  late final _rule = lessonFor(Technique.fullHouse)!.example();
  late final _box = lessonFor(Technique.hiddenSingleBox)!.example();
  late final _pair = lessonFor(Technique.nakedPair)!.example();

  int? _selected;
  String? _feedback;
  var _done = false;

  /// Kutu görevinde bir yanlıştan sonra yardım (desen) gösterilir.
  var _helped = false;

  // Not görevi
  var _notesMode = false;
  var _noteMask = 0;

  /// Tam iki adaylı ilk boş hücre (önce çiftin hücreleri).
  late final int _noteCell =
      [..._pair.step.cells, for (var i = 0; i < 81; i++) i].firstWhere(
        (i) =>
            _pair.grid.values[i] == 0 &&
            digitsOf(_pair.grid.cand[i]).length == 2,
      );
  int get _noteTarget => _pair.grid.cand[_noteCell];

  void _next() => setState(() {
    _task = _Task.values[_task.index + 1];
    _selected = null;
    _feedback = null;
    _done = false;
  });

  void _close() => Navigator.of(context).maybePop();

  LessonExample get _placeExample => _task == _Task.rule ? _rule : _box;

  void _tapCell(int i) {
    if (_done || _placeExample.grid.values[i] != 0) return;
    setState(() {
      _feedback = null;
      _selected = _selected == i ? null : i;
    });
  }

  void _pickDigit(int d) {
    final problem = checkPlacement(_placeExample.step, _selected!, d);
    setState(() {
      if (problem == null) {
        _done = true;
        _selected = null;
        _feedback = null;
      } else {
        _feedback = problem.replaceAll(
          "Takılırsan Adım adım göster'e bas.",
          'Daire içindeki hücreye bak.',
        );
        _helped = true;
      }
    });
  }

  void _noteDigit(int d) {
    if (_done) return;
    setState(() {
      if (!_notesMode) {
        _feedback =
            'Önce Not\'u aç: not kapalıyken rakam cevap olarak yazılır.';
        return;
      }
      _feedback = null;
      _noteMask ^= 1 << (d - 1);
      if (_noteMask == _noteTarget) _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = math.min(
      MediaQuery.sizeOf(context).width,
      ContentColumn.maxWidth,
    );
    final boardSize = math.min(width - 40, 400.0);
    final count = _Task.values.length;

    return ContentColumn(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'Adım ${_task.index + 1}/$count',
                      style: AppText.body(
                        14,
                        weight: FontWeight.w600,
                        color: AppColors.inkSoft,
                      ),
                    ),
                    const Spacer(),
                    if (_task != _Task.summary)
                      TextButton(
                        onPressed: _close,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 44),
                          foregroundColor: AppColors.navy,
                        ),
                        child: Text(
                          'Atla',
                          style: AppText.body(
                            15,
                            weight: FontWeight.w600,
                            color: AppColors.navy,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                ...switch (_task) {
                  _Task.rule => _placeTask(
                    boardSize,
                    title: 'Tek bir kural',
                    text:
                        'Her satır, sütun ve 3×3 kutuda 1’den 9’a kadar her '
                        'rakam bir kez bulunur. Boyalı birimde tek hücre boş: '
                        'ona dokun ve eksik rakamı seç.',
                    stage: 2,
                  ),
                  _Task.box => _placeTask(
                    boardSize,
                    title: 'Rakamın tek yeri',
                    text:
                        'Bu kutuda ${_box.step.digit} henüz yok. Tahtadaki '
                        '${digitPlural(_box.step.digit!)} kendi satır ve '
                        'sütunlarını kapatır. Kutuda ${_box.step.digit} '
                        'nereye girebilir? Hücreye dokun, rakamı seç.',
                    stage: _helped ? 2 : 1,
                  ),
                  _Task.notes => _notesTask(boardSize),
                  _Task.summary => _summary(),
                },
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Semantics(header: true, child: Text(text, style: AppText.title(28))),
  );

  Widget _text(String text) =>
      Text(text, style: AppText.body(16, color: AppColors.ink, height: 1.45));

  Widget _message() {
    final String text;
    final Color color;
    if (_done) {
      text = _task == _Task.notes
          ? 'Harika. Notlar küçük, cevaplar büyük yazılır.'
          : 'Doğru!';
      color = AppColors.navy;
    } else if (_feedback != null) {
      text = _feedback!;
      color = AppColors.accent;
    } else {
      return const SizedBox(height: 0);
    }
    return Semantics(
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppText.body(16, weight: FontWeight.w600, color: color),
      ),
    );
  }

  Widget _continue() => PrimaryButton(
    label: 'Devam',
    centered: true,
    height: 52,
    onPressed: _done ? _next : null,
  );

  List<Widget> _placeTask(
    double boardSize, {
    required String title,
    required String text,
    required int stage,
  }) {
    final ex = _placeExample;
    return [
      _title(title),
      _text(text),
      const SizedBox(height: 16),
      Center(
        child: TechniqueBoard(
          size: boardSize,
          grid: ex.grid,
          step: ex.step,
          stage: _done ? 3 : stage,
          showCandidates: false,
          selected: _selected,
          onTapCell: _done ? null : _tapCell,
        ),
      ),
      const SizedBox(height: 12),
      if (_selected != null && !_done) ...[
        DigitRow(onDigit: _pickDigit),
        const SizedBox(height: 12),
      ],
      _message(),
      const SizedBox(height: 16),
      _continue(),
    ];
  }

  List<Widget> _notesTask(double boardSize) {
    final digits = digitsOf(_noteTarget);
    return [
      _title('Not almak'),
      _text(
        'Emin olmadığın hücreye aday rakamları not olarak yazabilirsin. '
        'Seçili hücreye yalnızca ${digits.join(' ve ')} girebilir: Not\'u aç '
        've ikisini de yaz.',
      ),
      const SizedBox(height: 16),
      Center(
        child: TechniqueBoard(
          size: boardSize,
          grid: _pair.grid,
          step: _pair.step,
          stage: 0,
          showCandidates: false,
          selected: _noteCell,
          notes: {_noteCell: _noteMask},
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: Semantics(
              toggled: _notesMode,
              child: Material(
                color: _notesMode ? AppColors.navy : AppColors.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: AppColors.cardBorder),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _done
                      ? null
                      : () => setState(() {
                          _notesMode = !_notesMode;
                          _feedback = null;
                        }),
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: _notesMode ? AppColors.onInk : AppColors.navy,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _notesMode ? 'Not açık' : 'Not kapalı',
                          style: AppText.body(
                            15,
                            weight: FontWeight.w600,
                            color: _notesMode
                                ? AppColors.onInk
                                : AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      DigitRow(onDigit: _noteDigit, active: _noteMask),
      const SizedBox(height: 12),
      _message(),
      const SizedBox(height: 16),
      _continue(),
    ];
  }

  List<Widget> _summary() => [
    _title('Hazırsın'),
    _text('Oyunda işine yarayacak birkaç şey:'),
    const SizedBox(height: 16),
    _tip(Icons.undo, 'Geri al', 'Son hamleni geri alır.'),
    _tip(
      Icons.lightbulb_outline,
      'İpucu',
      'Her bulmacada 3 hakkın var. İpucu nedenini de söyler.',
    ),
    _tip(
      Icons.touch_app_outlined,
      'Rakamı sabitle',
      'Bir rakama basılı tut, sonra hücrelere dokun: aynı rakamı hızlıca '
          'yazarsın.',
    ),
    _tip(
      Icons.school_outlined,
      'Teknikler',
      'Takıldığında Ayarlar › Teknikler’de çözüm yollarını örneklerle öğren.',
    ),
    const SizedBox(height: 24),
    PrimaryButton(
      label: 'Oynamaya başla',
      centered: true,
      height: 52,
      onPressed: _close,
    ),
  ];

  Widget _tip(IconData icon, String title, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.navySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: AppColors.navy),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.body(
                  16,
                  weight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                style: AppText.body(14, color: AppColors.inkSoft, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
