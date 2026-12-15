import 'dart:typed_data';

import '../board.dart';

/// 27 birim (house): 0–8 satırlar, 9–17 sütunlar, 18–26 kutular.
final List<Uint8List> houses = List.unmodifiable([
  for (final h in _houseLists) Uint8List.fromList(h),
]);

final _houseLists = [
  for (var r = 0; r < 9; r++) [for (var c = 0; c < 9; c++) r * 9 + c],
  for (var c = 0; c < 9; c++) [for (var r = 0; r < 9; r++) r * 9 + c],
  for (var b = 0; b < 9; b++)
    [
      for (var k = 0; k < 9; k++)
        ((b ~/ 3) * 3 + k ~/ 3) * 9 + (b % 3) * 3 + k % 3,
    ],
];

/// Hücrenin satır, sütun ve kutu birimleri.
List<int> housesOf(int i) => [rowOf(i), 9 + colOf(i), 18 + boxOf(i)];

/// Her hücrenin aynı birimdeki diğer 20 hücresi.
final List<Uint8List> peers = List.unmodifiable([
  for (final p in _peerLists) Uint8List.fromList(p),
]);

final _peerLists = [
  for (var i = 0; i < 81; i++)
    [
      for (var j = 0; j < 81; j++)
        if (j != i &&
            (rowOf(i) == rowOf(j) ||
                colOf(i) == colOf(j) ||
                boxOf(i) == boxOf(j)))
          j,
    ],
];

/// Mantıksal çözücünün tahtası: değerler ve her boş hücrenin aday maskesi.
class Grid {
  /// Adaylar verili rakamlardan hesaplanır.
  Grid(List<int> start)
    : values = Uint8List.fromList(start),
      cand = Uint16List(81) {
    for (var i = 0; i < 81; i++) {
      if (values[i] != 0) continue;
      var used = 0;
      for (final p in peers[i]) {
        if (values[p] != 0) used |= 1 << (values[p] - 1);
      }
      cand[i] = allDigits & ~used;
    }
  }

  Grid._(this.values, this.cand);

  final Uint8List values;

  /// Aday maskeleri; dolu hücrede 0.
  final Uint16List cand;

  Grid copy() => Grid._(Uint8List.fromList(values), Uint16List.fromList(cand));

  bool get solved => !values.contains(0);

  /// Adayı kalmamış boş hücre var mı (çelişki)?
  bool get broken {
    for (var i = 0; i < 81; i++) {
      if (values[i] == 0 && cand[i] == 0) return true;
    }
    return false;
  }

  bool has(int i, int d) => cand[i] & (1 << (d - 1)) != 0;

  void place(int i, int d) {
    values[i] = d;
    cand[i] = 0;
    final keep = ~(1 << (d - 1));
    for (final p in peers[i]) {
      cand[p] &= keep;
    }
  }

  void eliminate(int i, int d) => cand[i] &= ~(1 << (d - 1));
}
