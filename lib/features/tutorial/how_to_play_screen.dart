import 'package:material_ui/material_ui.dart';

import '../../core/widgets/content_column.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/common.dart';

class HowToPlayScreen extends StatefulWidget {
  const HowToPlayScreen({super.key});

  @override
  State<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends State<HowToPlayScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _duration = Duration(milliseconds: 250);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int page) => _controller.animateToPage(
    page,
    duration: _duration,
    curve: Curves.easeOut,
  );

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _steps.length - 1;

    return ContentColumn(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Kapat',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back, size: 26),
                    ),
                    const Spacer(),
                    Text(
                      'Adım ${_page + 1}/${_steps.length}',
                      style: AppText.body(
                        14,
                        weight: FontWeight.w500,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Nasıl oynanır', style: AppText.title(32)),
                ),
                const SizedBox(height: 8),
                Rule(),
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (p) => setState(() => _page = p),
                    children: [for (final s in _steps) _StepView(step: s)],
                  ),
                ),
                _Dots(count: _steps.length, current: _page),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: OutlineButton(
                        label: 'Geri',
                        onPressed: _page == 0 ? null : () => _go(_page - 1),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: PrimaryButton(
                        label: isLast ? 'Başla' : 'İleri',
                        centered: true,
                        onPressed: isLast
                            ? () => Navigator.of(context).maybePop()
                            : () => _go(_page + 1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Step {
  const _Step({
    required this.title,
    required this.body,
    required this.caption,
    required this.visual,
  });

  final String title;
  final String body;
  final String caption;
  final Widget visual;
}

final _steps = [
  _Step(
    title: 'Tek bir kural var',
    body:
        'Her satıra, her sütuna ve her 3×3 kutuya 1’den 9’a kadar rakamları '
        'birer kez yaz. Toplama ya da matematik yok; sadece mantık.',
    caption: 'Tamamlanmış bir kutu: her rakam bir kez.',
    visual: const _CellGrid(
      cellSize: 78,
      rows: [
        [_C('5'), _C('3'), _C('4')],
        [_C('6'), _C('7'), _C('2')],
        [_C('1'), _C('9'), _C('8')],
      ],
    ),
  ),
  _Step(
    title: 'Eksiği bul',
    body:
        'Bir satırda, sütunda ya da kutuda hangi rakamların zaten olduğuna bak. '
        'Geriye tek seçenek kalıyorsa cevabı buldun.',
    caption: 'Bu satırda eksik olan tek rakam 4.',
    visual: const _CellGrid(
      cellSize: 36,
      rows: [
        [
          _C('5'),
          _C('3'),
          _C('4', answer: true),
          _C('6'),
          _C('7'),
          _C('8'),
          _C('9'),
          _C('1'),
          _C('2'),
        ],
      ],
    ),
  ),
  _Step(
    title: 'Not al',
    body:
        'Emin olmadığın hücrelere aday rakamları not olarak yaz. '
        'Not modunu aç, sonra rakamlara dokun. Aynı rakamı çok yere '
        'yazacaksan rakama basılı tut: sabitlenir, sonra hücrelere dokun.',
    caption: 'Küçük rakamlar not, büyük rakam cevap.',
    visual: const _CellGrid(
      cellSize: 78,
      rows: [
        [_C('2 7', note: true), _C('2 5 9', note: true), _C('9', answer: true)],
      ],
    ),
  ),
  _Step(
    title: 'Takılırsan',
    body:
        'Son hamleni geri alabilir, yanlış rakamı silebilir ya da ipucu ile bir '
        'hücreyi açabilirsin. Süre sadece senin için; acele yok.',
    caption: 'Her bulmacada 3 ipucu hakkın var.',
    visual: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolTile(icon: Icons.undo, label: 'Geri al'),
        SizedBox(width: 12),
        _ToolTile(icon: Icons.backspace_outlined, label: 'Sil'),
        SizedBox(width: 12),
        _ToolTile(icon: Icons.lightbulb_outline, label: 'İpucu'),
      ],
    ),
  ),
];

class _StepView extends StatelessWidget {
  const _StepView({required this.step});

  final _Step step;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 22),
        Text(step.title, style: AppText.title(26)),
        const SizedBox(height: 10),
        Text(
          step.body,
          style: AppText.body(16, color: AppColors.inkSoft, height: 1.5),
        ),
        Expanded(
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: step.visual),
          ),
        ),
        Text(
          step.caption,
          textAlign: TextAlign.center,
          style: AppText.body(14, color: AppColors.inkSoft),
        ),
        const SizedBox(height: 28),
      ],
    );
  }
}

/// Öğretici görsellerdeki tek hücre.
class _C {
  const _C(this.text, {this.answer = false, this.note = false});

  final String text;
  final bool answer;
  final bool note;
}

class _CellGrid extends StatelessWidget {
  const _CellGrid({required this.rows, required this.cellSize});

  final List<List<_C>> rows;
  final double cellSize;

  @override
  Widget build(BuildContext context) {
    final thin = BorderSide(color: AppColors.gridLine, width: 1);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cell,
        border: Border.all(color: AppColors.boardFrame, width: 2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < rows.length; r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var c = 0; c < rows[r].length; c++)
                    Container(
                      width: cellSize,
                      height: cellSize,
                      decoration: BoxDecoration(
                        color: rows[r][c].answer ? AppColors.selected : null,
                        border: Border(
                          right: c < rows[r].length - 1
                              ? thin
                              : BorderSide.none,
                          bottom: r < rows.length - 1 ? thin : BorderSide.none,
                        ),
                      ),
                      child: _content(rows[r][c]),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(_C cell) {
    if (cell.note) {
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.only(top: cellSize * 0.1),
          child: Text(
            cell.text,
            style: AppText.mono(cellSize * 0.18, color: AppColors.muted),
          ),
        ),
      );
    }
    return Center(
      child: Text(
        cell.text,
        style: AppText.digit(
          cellSize * 0.5,
          color: cell.answer ? AppColors.navy : AppColors.ink,
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        color: AppColors.navySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: AppColors.navy),
          const SizedBox(height: 8),
          Text(
            label,
            style: AppText.body(
              13.5,
              weight: FontWeight.w600,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: i == current ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == current ? AppColors.navy : AppColors.cardBorder,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ],
    );
  }
}
