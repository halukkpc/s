import 'grid.dart';
import 'step.dart';
import 'techniques.dart';

export 'grid.dart';
export 'step.dart';

/// Sıradaki adım: kolaydan zora ilk bulunan teknik; takılırsa null.
Step? nextStep(Grid g) {
  for (final find in finders) {
    final step = find(g);
    if (step != null) return step;
  }
  return null;
}

/// Mantıksal çözümün sonucu: atılan adımlar ve tahtanın son hali.
class LogicResult {
  const LogicResult(this.steps, this.grid);

  final List<Step> steps;
  final Grid grid;

  bool get solved => grid.solved;
}

/// [givens]'ı insan teknikleriyle olabildiğince çözer. [grid] verilirse
/// (ör. oyuncunun doğru girişleriyle) oradan devam eder ve onu değiştirir.
LogicResult solveLogically(List<int> givens, {Grid? grid}) {
  final g = grid ?? Grid(givens);
  final steps = <Step>[];
  while (!g.solved && !g.broken) {
    final step = nextStep(g);
    if (step == null) break;
    step.applyTo(g);
    steps.add(step);
  }
  return LogicResult(steps, g);
}
