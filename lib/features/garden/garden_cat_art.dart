import 'dart:typed_data';
import 'dart:ui' show Color, Rect;

import '../../core/utils/pixel_canvas.dart';

/// Bahçe kedisinin kareleri: turuncu tekir, beyaz patili ve göğüslü.
///
/// Bu boyda (18×15) her piksel sayılır: baş, gövde ve bacaklar elle
/// yerleştirilmiş piksel haritalarıdır, pozlar bunların birleşimidir. Dış
/// hat ve başın gövdeye düşen gölgesi kendiliğinden eklenir. Kedi tavuktan
/// az büyük, koyundan küçüktür ve kulübesinin kapısından geçer.

enum CatPose {
  walk0,
  walk1,
  walk2,
  walk3,
  walk4,
  walk5,
  walk6,
  walk7,
  sit,
  sitBlink,
  sitTail,
  sitLook,
  sitLookBlink,
  groom0,
  groom1,
  meow,
  sleep0,
  sleep1,
  stretch0,
  stretch1,
  up0,
  up1,
  up2,
  up3,
  up4,
  up5,
  up6,
  up7,
  down0,
  down1,
  down2,
  down3,
  down4,
  down5,
  down6,
  down7,
  sitBack,
  sitBackTail,
  loaf,
  loafBlink,
  roll0,
  roll1,
}

/// Kare boyu; ayakların ortası ([kCatFootX], [kCatH] - 1).
const int kCatW = 18, kCatH = 15, kCatFootX = 9, kCatWalkFrames = 8;

/// Yerdeki gölgenin genişliği: ayakta ve kıvrılıp uyurken.
const double kCatShadowW = 10, kCatSleepShadowW = 14;

/// Bir yürüyüş karesinde alınan yol (birim). Pati, yerdeyken gövdeye göre
/// tam bu kadar geri gider: kedi yürürken ayakları kaymaz.
const double kCatStride = 1;

const _palette = {
  'o': Color(0xFF4A2716), // dış hat
  'f': Color(0xFFF4A64A), // kürk
  'h': Color(0xFFFFCB85), // ışık
  'l': Color(0xFFD9822E), // gölge
  's': Color(0xFFCB6C24), // tekir çizgisi
  'd': Color(0xFFBF6F2C), // uzak bacak, uzak kulak
  'w': Color(0xFFFFF7EC),
  'v': Color(0xFFE0CAB2), // uzak pati
  'p': Color(0xFFFF9FB2), // kulak içi
  'e': Color(0xFF2A1A10), // göz
  'k': Color(0xFF7A4322), // kapalı göz
  'n': Color(0xFFFF7896), // burun, dil
  'm': Color(0xFF8A2D3B), // ağız içi
  'b': Color(0xFFFFAE8A), // yanak
};

// ── Başlar ('.' boş) ──

/// 3/4 sağa bakan baş.
const _head = [
  'd...h.',
  'dd.hph',
  'hshshh',
  'feffef',
  'feffef',
  'bfwnwf',
];
const _headShut = [
  'd...h.',
  'dd.hph',
  'hshshh',
  'ffffff',
  'kkffkk',
  'bfwnwf',
];
const _headLick = [
  'd...h.',
  'dd.hph',
  'hshshh',
  'ffffff',
  'kkffkk',
  'bfwnwf',
  '...nn.',
];
const _headMeow = [
  'd...h.',
  'dd.hph',
  'hshshh',
  'fkffkf',
  'kfkkfk',
  'bfwnwf',
  '...mm.',
];

/// İzleyiciye bakan baş.
const _front = [
  'h.....h',
  'hp...ph',
  'hhsfshh',
  'fefffef',
  'fefffef',
  'bfwnwfb',
];
const _frontShut = [
  'h.....h',
  'hp...ph',
  'hhsfshh',
  'fffffff',
  'kkfffkk',
  'bfwnwfb',
];

/// Arkadan baş.
const _back = [
  'h.....h',
  'hh...hl',
  'hhfsffl',
  'hfsfsfl',
  'fffsffl',
  '.fffff.',
];

/// Harf ızgarası.
class _Grid {
  final cells = Uint8List(kCatW * kCatH);

  int at(int x, int y) =>
      x < 0 || y < 0 || x >= kCatW || y >= kCatH ? 0 : cells[y * kCatW + x];

  void set(int x, int y, int ch) {
    if (x < 0 || y < 0 || x >= kCatW || y >= kCatH) return;
    cells[y * kCatW + x] = ch;
  }

  void put(List<String> rows, int x, int y) {
    for (var r = 0; r < rows.length; r++) {
      for (var i = 0; i < rows[r].length; i++) {
        final ch = rows[r].codeUnitAt(i);
        if (ch != _dot) set(x + i, y + r, ch);
      }
    }
  }

  /// Baş: arkasında kalan gövdeye ince gölge düşürür, böylece başla gövde
  /// aynı renkte birbirine karışmaz.
  void head(List<String> rows, int x, int y) {
    for (var r = 1; r < rows.length; r++) {
      for (var i = 0; i < rows[r].length; i++) {
        if (rows[r].codeUnitAt(i) == _dot) continue;
        for (final (dx, dy) in const [(-1, 0), (1, 0), (0, 1)]) {
          final c = at(x + i + dx, y + r + dy);
          if (c == _f || c == _h || c == _s) set(x + i + dx, y + r + dy, _l);
        }
      }
    }
    put(rows, x, y);
  }

  /// İki piksel kalın bacak: kalçadan ([x], 11) patiye; [dx] patinin öne
  /// kayması, [up] yerden kaç piksel kalktığı.
  void leg(int x, int dx, int up, {bool far = false}) {
    final fur = far ? _d : _f, paw = far ? _v : _w;
    final last = 13 - up;
    for (var y = 10; y <= last; y++) {
      final o = (dx * (y - 10) / (last - 10)).round();
      set(x + o, y, y == last ? paw : fur);
      set(x + o + 1, y, y == last ? paw : (far ? _d : (y > 10 ? _l : _f)));
    }
  }
}

const _dot = 0x2E, _f = 0x66, _h = 0x68, _s = 0x73, _l = 0x6C;
const _d = 0x64, _w = 0x77, _v = 0x76, _o = 0x6F;

/// Bir kedi karesi; [tint] gün evresi gölgelemesi.
PixelCanvas paintCat(CatPose pose, Color Function(Color) tint) {
  final g = _Grid();
  final i = pose.index;
  if (i <= CatPose.walk7.index) {
    _walk(g, i);
  } else if (i >= CatPose.up0.index && i <= CatPose.up7.index) {
    _walkUp(g, i - CatPose.up0.index);
  } else if (i >= CatPose.down0.index && i <= CatPose.down7.index) {
    _walkDown(g, i - CatPose.down0.index);
  } else {
    switch (pose) {
      case CatPose.sleep0 || CatPose.sleep1:
        _sleep(g, pose == CatPose.sleep1);
      case CatPose.stretch0 || CatPose.stretch1:
        _stretch(g, pose == CatPose.stretch1);
      case CatPose.sitBack || CatPose.sitBackTail:
        _sitBack(g, pose == CatPose.sitBackTail);
      case CatPose.loaf || CatPose.loafBlink:
        _loaf(g, pose == CatPose.loafBlink);
      case CatPose.roll0 || CatPose.roll1:
        _roll(g, pose == CatPose.roll1);
      case _:
        _sit(g, pose);
    }
  }
  final colors = {
    for (final e in _palette.entries) e.key.codeUnitAt(0): tint(e.value)
  };
  final c = PixelCanvas(kCatW, kCatH);
  for (var y = 0; y < kCatH; y++) {
    for (var x = 0; x < kCatW; x++) {
      var ch = g.at(x, y);
      if (ch == 0) {
        if (g.at(x - 1, y) == 0 &&
            g.at(x + 1, y) == 0 &&
            g.at(x, y - 1) == 0 &&
            g.at(x, y + 1) == 0) {
          continue;
        }
        ch = _o;
      }
      c.fillRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), colors[ch]!);
    }
  }
  return c;
}

/// Patinin kalçaya göre yeri: 5 kare yerde birer piksel geri gider, 3 kare
/// havada öne döner. [k] 0: pati öne yeni bastı.
(int, int) _paw(int k) => const [
      (2, 0),
      (1, 0),
      (0, 0),
      (-1, 0),
      (-2, 0),
      (-1, 1),
      (0, 1),
      (2, 1),
    ][k % 8];

/// Adım açıkken (temas kareleri) gövde bir piksel çöker.
int _sink(int k) => k % 4 == 2 ? 1 : 0;

void _walk(_Grid g, int k) {
  final b = _sink(k);
  void leg(int x, int phase, bool far) {
    final (dx, up) = _paw(k + phase);
    g.leg(x, dx, up, far: far);
  }

  leg(5, 2, true);
  leg(10, 6, true);
  // Kuyruk ucu adımla hafifçe sallanır.
  g.put(
      k < 4
          ? const ['.fs', 'hf.', 's..', 'ff.', '.sf']
          : const ['fs.', 'hf.', 's..', 'ff.', '.sf'],
      1,
      2 + b);
  g.put(const [
    '.hhhhhhh.',
    'hfsfsfsff',
    'ffsfsfsfw',
    'fffffffww',
    'lfwwwwffw',
  ], 3, 6 + b);
  leg(4, 6, false);
  leg(9, 2, false);
  g.head(_head, 10, 1 + b);
}

void _sit(_Grid g, CatPose pose) {
  g.put(const [
    '....hfffw.',
    '...hffffww',
    '..hfsffwww',
    '.hffsfffwf',
    '.fsffffflf',
    'ffsffflflf',
    'fffffwwlww',
  ], 4, 7);
  if (pose == CatPose.sitTail) {
    g.put(const ['.sf', '.f.', 'fs.', 'ff.', '.fs'], 1, 9);
  } else {
    g.put(const ['sfsff'], 1, 13);
  }
  switch (pose) {
    case CatPose.sitLook:
      g.head(_front, 7, 1);
    case CatPose.sitLookBlink:
      g.head(_frontShut, 7, 1);
    case CatPose.meow:
      g.head(_headMeow, 8, 1);
    case CatPose.groom0 || CatPose.groom1:
      final up = pose == CatPose.groom1;
      g.head(up ? _headShut : _headLick, 8, 2);
      // Kaldırdığı pati ağzının önünde.
      g.put(const ['ww', 'wf', 'ff', 'f.'], 13, up ? 6 : 8);
    case CatPose.sitBlink:
      g.head(_headShut, 8, 1);
    case _:
      g.head(_head, 8, 1);
  }
}

void _sleep(_Grid g, bool breath) {
  if (breath) g.put(const ['hhhhh'], 4, 7);
  g.put([
    breath ? '.hhfsfsfhh.' : '..hhhhhhh..',
    'hffsfsfsffhh',
    'fffsfsfsffff',
    'ffffffffffff',
    'lfffffffffff',
    '.sffsffsffww',
  ], 1, 8);
  g.head(_headShut, 10, 7);
  g.put(const ['ww'], 13, 13);
}

void _stretch(_Grid g, bool deep) {
  g.put(const ['dd', 'dd', 'dd', 'vv'], 5, 10);
  g.put(
      deep
          ? const ['sf', 'f.', 's.', 'f.', 'ff']
          : const ['.s', 'ff', 's.', 'f.', 'ff'],
      2,
      1);
  g.put(const [
    '.hhhh......',
    'hffsfhh....',
    'ffsffshh...',
    'fffffsffh..',
    'fff.lfffff.',
    'ff...lfffff',
    'ff....lffff',
    'ww......lff',
  ], 2, 6);
  g.put(deep ? const ['ffww'] : const ['fww'], 13, 13);
  g.head(deep ? _headLick : _head, 10, deep ? 7 : 6);
}

/// Arkadan yürüyüş (yukarı doğru uzaklaşma, 8 kare).
void _walkUp(_Grid g, int k) {
  final b = _sink(k);
  // Basılı bacağa doğru kalça bir piksel kayar.
  final sway = k == 0 || k == 7 || k == 1 ? 1 : (k >= 3 && k <= 5 ? -1 : 0);
  _pair(g, k, 6, 11, far: false);
  g.put(const [
    '.hffff.',
    'hfsfsfl',
    'hffffff',
    'fsfffsl',
    'ffffffl',
    'lfffffl',
  ], 6, 6 + b);
  g.head(_back, 6, 1 + b);
  // Kuyruk: kalçadan yukarı kıvrılır, ucu sallanır.
  g.put(
      switch (sway) {
        1 => const ['..s', '..f', '.fs', '.f.', 'l..'],
        -1 => const ['.s.', '.ff', '..s', '.f.', 'l..'],
        _ => const ['.sf', '..f', '..s', '.f.', 'l..'],
      },
      12,
      5 + b);
}

/// Önden yürüyüş (izleyiciye doğru, 8 kare).
void _walkDown(_Grid g, int k) {
  final b = _sink(k);
  _pair(g, k + 4, 5, 12, far: true);
  g.put(
      k < 4
          ? const ['.s', '.f', 'fs', 'f.', 'f.']
          : const ['s.', 'ff', '.s', 'f.', 'f.'],
      13,
      4 + b);
  g.put(const [
    'hfwwwfl',
    'hfwwwfl',
    'ffwwwff',
    'fffwffl',
    'lfflffl',
  ], 6, 7 + b);
  _pair(g, k, 7, 10, far: false);
  g.head(_front, 6, 1 + b);
}

/// Önden ya da arkadan görünen iki bacak: sırayla kalkar.
void _pair(_Grid g, int k, int left, int right, {required bool far}) {
  int lifted(int k) => const [2, 1, 0, 0, 0, 0, 0, 1][k % 8];
  g.leg(left, 0, lifted(k), far: far);
  g.leg(right, 0, lifted(k + 4), far: far);
}

void _sitBack(_Grid g, bool tailUp) {
  g.put(const [
    '...hffff...',
    '..hfsfsfl..',
    '..hffffff..',
    '.hfsfffsfl.',
    '.hffffffff.',
    '.fsfffffsl.',
    '.lffffffll.',
  ], 4, 7);
  g.put(
      tailUp
          ? const ['...s', '...f', '..fs', 'ffs.']
          : const ['....', '....', '....', 'ffsfs'],
      12,
      10);
  g.head(_back, 6, 1);
}

void _loaf(_Grid g, bool blink) {
  g.put(const [
    '..hhhhhhhh..',
    '.hsfffffsfl.',
    'hfffffffffsl',
    'fsffwwwffsfl',
    'ffffwwwfffff',
    'lfwwflfwwffl',
  ], 3, 8);
  g.put(const ['fs'], 14, 13);
  g.head(blink ? _frontShut : _front, 6, 4);
}

void _roll(_Grid g, bool other) {
  // Sırtüstü: göbek yukarıda, patiler havada oynar.
  g.put(other ? const ['ww..', 'ff.w', '.fff'] : const ['..ww', 'w.ff', 'fff.'],
      2, 7);
  g.put(
      other ? const ['.ww', '.ff', 'ff.'] : const ['ww.', 'ff.', '.ff'], 7, 7);
  g.put(const [
    '.hwwwwwwwf',
    'hfwwwwwwff',
    'ffsfwwfsff',
    'lffsffsfff',
  ], 2, 10);
  g.put(const ['sf'], 0, 13);
  g.head(_head, 11, other ? 7 : 8);
}
