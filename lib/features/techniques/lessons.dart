import '../../sudoku_core/board.dart' show digitsOf;
import '../../sudoku_core/logic/logic_solver.dart';
import '../../sudoku_core/logic/techniques.dart';

/// Teknikler bölümündeki bir ders: açıklama ve örnek tahta.
class Lesson {
  const Lesson({
    required this.technique,
    required this.title,
    required this.summary,
    required this.body,
    required this.boards,
    this.showCandidates = false,
  });

  final Technique technique;
  final String title;

  /// Listede başlığın altındaki kısa satır.
  final String summary;

  /// Ders sayfasındaki açıklama.
  final String body;

  /// Örnek tahtalar: 81 hane, satır satır, 0 boş hücre. Adaylar tahtadan
  /// hesaplanır; tekniğin bulucusu her birinde bir adım bulur (bkz. testler).
  /// Örnekler uygulamanın üreticisinin bulmacalarından seçildi.
  final List<String> boards;

  /// Tahtada adaylar gösterilsin mi (eleme teknikleri için)?
  final bool showCandidates;

  /// [index]. örneğin tahtası ve tekniğin bu tahtada bulduğu adım.
  LessonExample example([int index = 0]) {
    final board = boards[index % boards.length];
    final grid = Grid([for (final ch in board.split('')) int.parse(ch)]);
    final step = _finders[technique]!(grid.copy());
    if (step == null || step.technique != technique) {
      throw StateError('${technique.name} örneğinde adım bulunamadı');
    }
    return LessonExample(grid, step);
  }
}

class LessonExample {
  const LessonExample(this.grid, this.step);

  final Grid grid;
  final Step step;
}

/// Derslerin teknikleri ve bulucuları ([finders] [Technique] sırasıyla başlar).
final _finders = {
  for (final l in lessons) l.technique: finders[l.technique.index],
};

/// Seviye grupları: listede başlık olarak görünür.
const lessonGroups = {0: 'Temel', 1: 'Orta'};

/// Dersi olan teknik; yoksa null.
Lesson? lessonFor(Technique? t) {
  for (final l in lessons) {
    if (l.technique == t) return l;
  }
  return null;
}

const lessons = [
  Lesson(
    technique: Technique.fullHouse,
    title: 'Son boş hücre',
    summary: 'Birimde tek boş hücre kaldıysa',
    body:
        'Bir satır, sütun ya da kutuda sekiz rakam yerleşmişse boş kalan tek '
        'hücreye eksik rakam girer. Tahtayı tararken önce dolmaya yakın '
        'birimlere bak.',
    boards: [
      '100950806600030001000167302060705409004306205005409060206570004400090007507043008',
      '000020090000090007079600201798003102215976308634281579907004010800060000040010000',
      '900070103310009806008001092831907000057000981000100307100400608500210039003790015',
    ],
  ),
  Lesson(
    technique: Technique.hiddenSingleBox,
    title: 'Tek yer (kutu)',
    summary: 'Rakamın kutuda girebileceği tek hücre',
    body:
        'Bir rakam seç ve bir kutuya bak. Kutudaki boş hücrelerin satırında ya '
        'da sütununda o rakam zaten varsa o hücreler elenir. Tek hücre '
        'kalıyorsa rakam oraya girer; hücrenin başka adayları olması önemli '
        'değil.',
    boards: [
      '800045000004000005156832400605074200908256703007180506001528904400000000500490001',
      '478359126900080470000007080000801607750904018102705000000200000003090002214076890',
      '076030000400070000032006000894003001761984532253167894000340120040010005020000400',
    ],
  ),
  Lesson(
    technique: Technique.hiddenSingleLine,
    title: 'Tek yer (satır/sütun)',
    summary: 'Rakamın satırda ya da sütunda girebileceği tek hücre',
    body:
        'Kutudaki yöntemin aynısı, bu kez bir satır ya da sütunda: rakamın '
        'girebileceği hücreleri say. Diğerleri sütunları, satırları ya da '
        'kutuları yüzünden elenip tek hücre kalıyorsa rakam oraya girer.',
    boards: [
      '680090050300000819019000030106005403700639182803410005568000341001000500030050028',
      '005013070100054000040600105090001546350046019416905030504108060000400051021560000',
      '250319070019020030300040000103480000080635010000090483000060049000050820821974365',
    ],
  ),
  Lesson(
    technique: Technique.nakedSingle,
    title: 'Tek aday',
    summary: 'Hücreye yalnızca bir rakam girebiliyor',
    body:
        'Bu kez rakamdan değil hücreden başla. Hücrenin satırı, sütunu ve '
        'kutusunda birlikte sekiz farklı rakam varsa hücreye yalnızca kalan '
        'rakam girebilir.',
    boards: [
      '050030206300059070000860530000003865583070921610508347001045000020900053905080000',
      '760914003304607091910023700001300000089000430003002100007030080130008500806205317',
      '600700010091400070470030820004050190957000683106080540062010030040003251010002068',
    ],
  ),
  Lesson(
    technique: Technique.pointing,
    title: 'Kutu-çizgi kesişimi (Pointing)',
    summary: 'Kutudaki adaylar tek bir satır ya da sütundaysa',
    body:
        'Bir kutuda bir rakamın adayları aynı satırda toplanmışsa rakam o kutuda '
        'bu satıra girecek demektir. Bu yüzden satırın kutu dışındaki '
        'hücrelerinden o aday silinir. Sütun için de aynısı geçerli.',
    boards: [
      '875013006940050001120089000400528067608001204702964008000800070000090010300102609',
      '002901068698000002100628004080506020960000057250003006700860205006000783820307600',
      '020068000846007503100004860002006100008701000014900700497610008285400671001870040',
    ],
    showCandidates: true,
  ),
  Lesson(
    technique: Technique.claiming,
    title: 'Çizgi-kutu kesişimi (Claiming)',
    summary: 'Satır ya da sütundaki adaylar tek kutudaysa',
    body:
        'Bir satırda bir rakamın adayları tek bir kutunun içindeyse rakam o '
        'kutuda bu satıra girecek demektir. Bu yüzden kutunun diğer '
        'hücrelerinden o aday silinir. Sütun için de aynısı geçerli.',
    boards: [
      '974520003158000209236084000005403900020806050001702800000340061603000400500068072',
      '200000070001560020506902081015000090090301060030090710150003240060029158020000037',
      '000026075065470910700500060956802700000060500000005826620004107047201600510687000',
    ],
    showCandidates: true,
  ),
  Lesson(
    technique: Technique.nakedPair,
    title: 'Açık çift',
    summary: 'İki hücre, aynı iki aday',
    body:
        'Bir birimde iki hücrenin adayları aynı iki rakamsa bu iki rakam o iki '
        'hücreye dağılacak demektir. Birimin diğer hücrelerinden bu iki rakam '
        'silinir.',
    boards: [
      '000000080070108500850493020147985060639274815528631479085319046003002000090000000',
      '970050830005908720862000591200004600000000000058109203527000968080795302093826057',
      '000501200301009000026704010807915000103672809000348107030107580000003701718456000',
    ],
    showCandidates: true,
  ),
  Lesson(
    technique: Technique.hiddenPair,
    title: 'Gizli çift',
    summary: 'İki rakam, aynı iki hücre',
    body:
        'Bir birimde iki rakam yalnızca aynı iki hücreye girebiliyorsa o iki '
        'hücre bu iki rakama ayrılmıştır. Bu hücrelerdeki diğer adaylar '
        'silinir.',
    boards: [
      '300201096090763050600000030860130574054600381173000629030010065016905043500306017',
      '061400895090000204005090107854316972623975418009284356902000583006000749030009621',
      '000000004200500060010006009652931487987645321134827596300100070090003002800000000',
    ],
    showCandidates: true,
  ),
];

// --- "Göster"den sonra çıkan açıklama ---

const _unitWords = ['satır', 'sütun', 'kutu'];

String _house(int h) => '${h % 9 + 1}. ${_unitWords[h ~/ 9]}';

/// "4. satırın", "2. sütunun", "7. kutunun"
String _genitive(int h) =>
    '${h % 9 + 1}. ${const ['satırın', 'sütunun', 'kutunun'][h ~/ 9]}';

String _cell(int i) => '${i ~/ 9 + 1}. satır, ${i % 9 + 1}. sütun';

String _digits(int mask) {
  final ds = digitsOf(mask);
  return ds.length == 1
      ? '${ds.first}'
      : '${ds.take(ds.length - 1).join(', ')} ve ${ds.last}';
}

/// Örnekteki adımın açıklaması.
String explainStep(Step s) {
  final n = s.eliminations.length;
  return switch (s.technique) {
    Technique.fullHouse =>
      '${_house(s.houses.first)}da boş kalan tek hücre: ${_cell(s.cell!)}. '
          'Eksik rakam ${s.digit}.',
    Technique.hiddenSingleBox || Technique.hiddenSingleLine =>
      '${_house(s.houses.first)}da ${s.digit} yalnızca ${_cell(s.cell!)} '
          'hücresine girebilir.',
    Technique.nakedSingle =>
      '${_cell(s.cell!)} hücresine yalnızca ${s.digit} girebilir.',
    Technique.pointing =>
      '${_house(s.houses[0])}daki ${_digits(s.digits)} adayları '
          '${_house(s.houses[1])}da. ${_genitive(s.houses[1])} kutu dışındaki '
          'hücrelerinden $n aday silinir.',
    Technique.claiming =>
      '${_house(s.houses[0])}daki ${_digits(s.digits)} adayları '
          '${_house(s.houses[1])}da. ${_genitive(s.houses[1])} diğer '
          'hücrelerinden $n aday silinir.',
    Technique.nakedPair =>
      '${_house(s.houses.first)}da iki hücrenin adayları ${_digits(s.digits)}. '
          'Birimin diğer hücrelerinden $n aday silinir.',
    Technique.hiddenPair =>
      '${_house(s.houses.first)}da ${_digits(s.digits)} yalnızca iki hücreye '
          'girebiliyor. Bu hücrelerdeki diğer $n aday silinir.',
    _ => s.technique.label,
  };
}

// --- Aşama aşama gösterim ve "Sen bul" metinleri ---

/// "4. satıra", "2. sütuna", "7. kutuya"
String _dative(int h) =>
    '${h % 9 + 1}. ${const ['satıra', 'sütuna', 'kutuya'][h ~/ 9]}';

/// "5'ler", "6'lar": rakamın okunuşuna göre çoğul eki.
String digitPlural(int d) => "$d'${const {6, 9}.contains(d) ? 'lar' : 'ler'}";

/// Oyuncunun ders tahtasında yapacağı iş.
String lessonTask(Step s) => s.isPlacement
    ? 'Rakamın gireceği hücreye dokun, sonra rakamı seç.'
    : 'Adayın silineceği hücrelere dokun, sonra Kontrol et\'e bas.';

/// Üç aşamanın açıklamaları: nereye bakmalı, desen, sonuç.
List<String> stageTexts(Step s) => [_look(s), _pattern(s), explainStep(s)];

String _look(Step s) {
  if (s.technique == Technique.nakedSingle) {
    return 'Bir hücrenin satırına, sütununa ve kutusuna birlikte bak.';
  }
  final hs = [for (final h in s.houses) _dative(h)];
  return 'Önce ${hs.join(' ve ')} bak.';
}

String _pattern(Step s) {
  final h = s.houses.isEmpty ? 0 : s.houses.first;
  return switch (s.technique) {
    Technique.fullHouse =>
      '${_house(h)}da sekiz rakam yerleşmiş; yalnızca daire içindeki hücre '
          'boş.',
    Technique.hiddenSingleBox || Technique.hiddenSingleLine =>
      'Tahtadaki ${digitPlural(s.digit!)} ${_genitive(h)} diğer boş '
          'hücrelerini kapatıyor. Geriye daire içindeki hücre kalıyor.',
    Technique.nakedSingle =>
      'Satırda, sütunda ve kutuda birlikte sekiz farklı rakam var; daire '
          'içindeki hücreye tek rakam kalıyor.',
    Technique.pointing || Technique.claiming =>
      '${_house(s.houses[0])}da ${_digits(s.digits)} adayları yalnızca daire '
          'içindeki hücrelerde ve hepsi ${_house(s.houses[1])}da.',
    Technique.nakedPair =>
      'Daire içindeki iki hücrenin adayları yalnızca ${_digits(s.digits)}.',
    Technique.hiddenPair =>
      '${_digits(s.digits)}, ${_house(h)}da yalnızca daire içindeki iki '
          'hücreye girebiliyor.',
    _ => s.technique.label,
  };
}

/// "Sen bul"da yerleştirme denemesinin sonucu; doğruysa null.
String? checkPlacement(Step s, int cell, int digit) {
  if (cell != s.cell) {
    return 'Bu hücre değil. Takılırsan Adım adım göster\'e bas.';
  }
  if (digit != s.digit) {
    return '$digit buraya girmez. Satırına, sütununa ve kutusuna bir daha '
        'bak.';
  }
  return null;
}

/// Silinecek adayların bulunduğu hücreler.
Set<int> eliminationCells(Step s) => {for (final (i, _) in s.eliminations) i};

/// "Sen bul"da işaretlenen hücrelerin sonucu; doğruysa null.
String? checkEliminations(Step s, Set<int> marked) {
  final target = eliminationCells(s);
  final extra = marked.difference(target);
  final missing = target.difference(marked);
  if (extra.isNotEmpty) {
    return extra.length == 1
        ? 'İşaretlediğin bir hücrede silinecek aday yok.'
        : 'İşaretlediğin ${extra.length} hücrede silinecek aday yok.';
  }
  if (missing.isNotEmpty) {
    return 'Doğru yoldasın; ${missing.length} hücre daha var.';
  }
  return null;
}
