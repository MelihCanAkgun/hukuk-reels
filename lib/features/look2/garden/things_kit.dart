// Eşya çizimlerinin ortak gereçleri: tahta rampaları, kar ve düşen yaprak.

import '../kit.dart';

/// Ahşap: A en açık, E en koyu.
const kWoodKey = {
  'A': Tone.wood4,
  'B': Tone.wood3,
  'C': Tone.wood2,
  'D': Tone.wood1,
  'E': Tone.wood0,
};

/// Güneşte ağarmış eski tahta: a en açık, d en koyu.
const kOldKey = {
  'a': Tone.earth3,
  'b': Tone.earth2,
  'c': Tone.earth1,
  'd': Tone.earth0,
};

/// Taş ve demir: 4 en açık, 0 en koyu.
const kStoneKey = {
  '4': Tone.stone4,
  '3': Tone.stone3,
  '2': Tone.stone2,
  '1': Tone.stone1,
  '0': Tone.stone0,
};

/// En uç basamakları komşularına katar: parça kılavuzdaki ton sayısını aşmaz.
void calm(Art a, Map<Tone, Tone> into) {
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      final t = into[a.at(x, y)];
      if (t != null) a.dot(x, y, t);
    }
  }
}

/// Yatık yüzeyde kar. [profile] sütun sütun kalınlıktır (1–3, nokta boş);
/// [y] yüzeyin en üst satırı. Alt satır gölgelidir, kenar kendiliğinden
/// yumuşar.
void drift(Art a, int x, int y, String profile) {
  for (var i = 0; i < profile.length; i++) {
    final d = profile.codeUnitAt(i) - 48;
    if (d < 1 || d > 4) continue;
    for (var k = 0; k < d; k++) {
      a.dot(x + i, y - k, k == 0 && d > 1 ? Tone.stone4 : Tone.cream);
    }
  }
}

/// [x0]–[x1] sütunlarında en tepedeki yüzeye kar: çatının eğimini izler,
/// kalınlığı düzensiz değişir (1–3 piksel), düz beyaz çizgi ya da diş olmaz.
/// [thin]: küçük çatılar tümden beyaza gömülmesin diye bir piksel ince.
void frost(Art a, int x0, int x1, {bool thin = false}) {
  const depth = '22333221122222333222112';
  for (var x = x0; x <= x1; x++) {
    for (var y = 0; y < a.h; y++) {
      if (a.at(x, y) == Tone.none) continue;
      var d = depth.codeUnitAt(x % depth.length) - 48;
      if (thin && d > 1) d--;
      for (var k = 0; k < d; k++) {
        a.dot(x, y + k, k == d - 1 && d > 1 ? Tone.stone4 : Tone.cream);
      }
      break;
    }
  }
}

/// Derinliğe uzanan yüzeyde kar öbeği: [rows] satır satır harita; `W` kar,
/// `w` gölgesi.
void patch(Art a, int x, int y, List<String> rows) =>
    a.sprite(x, y, rows, const {'W': Tone.cream, 'w': Tone.stone4});

/// Sonbaharda düşmüş tek yaprak (3×2).
void leaf(Art a, int x, int y, {bool red = false}) => a.sprite(
    x,
    y,
    const ['gg.', '.oo'],
    red
        ? const {'g': Tone.roof3, 'o': Tone.roof2}
        : const {'g': Tone.gold1, 'o': Tone.gold0});

/// İlkbaharda dipte biten küçük çiçek (3×3).
void bloom(Art a, int x, int y, {bool pink = false}) => a.sprite(x, y, const [
      '.p.',
      'pop',
      '.s.'
    ], {
      'p': pink ? Tone.bloom2 : Tone.cream,
      'o': Tone.gold1,
      's': Tone.leaf3,
    });
