/// Tohumla tekrarlanabilir rastgele sayı üreteci (xorshift32).
///
/// `dart:math` [Random] dizisinin Dart sürümleri arasında aynı kalması garanti
/// edilmediği için günlük bulmaca gibi her cihazda aynı çıkması gereken
/// üretimler bunu kullanır. Karıştırma da `List.shuffle` yerine [shuffle] ile
/// yapılır.
class Rng {
  Rng(int seed) : _s = _mix(seed);

  int _s;

  /// Küçük ve birbirine yakın tohumlar (ör. 20261215, 20261216) ilk
  /// çıktılarda benzer diziler vermesin diye tohum karıştırılır (murmur3 fmix32).
  static int _mix(int seed) {
    var x = seed & 0xFFFFFFFF;
    x ^= x >> 16;
    x = (x * 0x85EBCA6B) & 0xFFFFFFFF;
    x ^= x >> 13;
    x = (x * 0xC2B2AE35) & 0xFFFFFFFF;
    x ^= x >> 16;
    return x == 0 ? 0x9E3779B9 : x;
  }

  int nextUint32() {
    var x = _s;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    return _s = x;
  }

  /// 0 ≤ sonuç < [n]. Küçük [n] için modülo yanlılığı ihmal edilebilir.
  int nextInt(int n) => nextUint32() % n;

  /// Fisher–Yates karıştırması.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final t = list[i];
      list[i] = list[j];
      list[j] = t;
    }
  }
}
