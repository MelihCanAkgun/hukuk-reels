// Güllü kemer (36x44; yanda 14x52): ince ahşap kafes, üstünde sarılan gül.
// Damat elli yıl önce bunun altında bekledi: hafif eskimiş, bakışımsız, bir
// dalı sola sarkık. İç açıklık 18x30'dan dar değildir. Kemerin sağ ucundaki
// güller hikâyede hiç solmaz; onlar kızıl, ötekiler soluk pembedir.

import 'dart:math' as math;

import '../../garden/garden_time.dart';
import '../kit.dart';
import 'shrubs_kit.dart';

const _w = 36, _h = 44;
const _sw = 14, _sh = 52;

const _pale = {'3': Tone.bloom3, '2': Tone.bloom2, '1': Tone.bloom1};
const _vivid = {'3': Tone.roof4, '2': Tone.roof3, '1': Tone.roof2};

/// İlkbaharda roof3/roof4 solgun çiçeğe döner; sağ uç o zaman da kızıl kalır.
Map<String, Tone> _vividIn(GardenSeason s) => s == GardenSeason.spring
    ? const {'3': Tone.bloom1, '2': Tone.roof2, '1': Tone.roof1}
    : _vivid;
const _rose3 = ['33.', '312', '.21'];
const _rose4 = ['.33.', '3123', '3211', '.21.'];
const _bud = ['32', '21'];

/// (x, y, resim, kızıl mı). Önden; arkadan bakınca yerleri aynalanır.
const _roses = [
  (10, 3, _rose4, false),
  (19, 2, _rose3, false),
  (4, 10, _rose3, false),
  (0, 17, _rose3, false),
  (5, 24, _bud, false),
  (2, 33, _rose3, false),
  (16, 6, _bud, false),
  (25, 4, _rose4, true),
  (30, 9, _rose4, true),
  (28, 14, _rose3, true),
  (31, 18, _bud, true),
  (27, 37, _bud, false),
];

/// Yapraklar: arkadakiler önce.
const List<Clump> _vine = [
  (kClumpC, 3, 7, -1),
  (kClumpC, 25, 7, -1),
  (kClumpD, 7, 5, -1),
  (kClumpC, 9, 3, 0),
  (kClumpD, 15, 3, 0),
  (kClumpC, 18, 1, 0),
  (kClumpB, 23, 3, 0),
  (kClumpC, 29, 8, 0),
  (kClumpD, 31, 14, 0),
  (kClumpD, 30, 18, -1),
  (kClumpC, 1, 9, 0),
  (kClumpD, 0, 14, 0),
  (kClumpD, 0, 19, -1),
  (kClumpD, 4, 17, -1),
  (kClumpD, 3, 27, 0),
  (kClumpD, 1, 31, -1),
  (kClumpD, 4, 37, -1),
  (kClumpC, 1, 39, 0),
  (kClumpD, 28, 28, -1),
  (kClumpD, 27, 36, -1),
  (kClumpD, 29, 40, 0),
];

/// Kemer eğrisi: [cx] ortalı, [cy] omuz hizasında yassı kubbe.
void _arc(Art a, double cx, int cy, double rx, double ry, Tone lit, Tone dim) {
  final from = (cx - rx).round(), to = (cx + rx).round();
  int? last;
  for (var x = from; x <= to; x++) {
    final k = ((x - cx).abs() / rx).clamp(0.0, 1.0);
    final y = (cy - ry * math.pow(1 - math.pow(k, 2.6), 1 / 2.6)).round();
    final t = x < cx + 3 ? lit : dim;
    a
      ..dot(x, y, t)
      ..dot(x, y + 1, Tone.wood1);
    // Dik yerlerde eğri kopmasın.
    if (last != null) {
      for (var yy = math.min(last, y) + 1; yy < math.max(last, y); yy++) {
        a.dot(x, yy, t);
      }
    }
    last = y;
  }
}

/// Kafesin ahşabı.
void _frame(Art a, bool back) {
  void post(int x, int top) {
    a
      ..rect(x, top, 1, _h - top, Tone.wood3)
      ..rect(x + 1, top, 1, _h - top, Tone.wood1);
  }

  _arc(a, 17.5, 17, 14.5, 12, Tone.wood4, Tone.wood3);
  _arc(a, 17.5, 18, 10, 9, Tone.wood3, Tone.wood2);
  for (final (x, y, x2, y2) in const [
    (7, 9, 10, 12),
    (13, 7, 14, 10),
    (22, 7, 21, 10),
    (29, 10, 26, 13),
  ]) {
    a.line(x, y, x2, y2, Tone.wood2);
  }
  post(3, 17);
  post(7, 17);
  post(27, 17);
  post(31, 17);
  for (var y = 20; y < 42; y += 6) {
    // Sağda bir lata kırılmış, biri sarkmış.
    final left = back ? y != 32 : true, right = back ? true : y != 32;
    if (left) a.rect(5, y, 2, 1, Tone.wood2);
    if (right) a.rect(29, y, 2, 1, Tone.wood2);
  }
  if (back) {
    a.line(6, 31, 4, 35, Tone.wood2);
  } else {
    a.line(29, 31, 31, 35, Tone.wood2);
  }
}

Art archArt(int dir, GardenSeason s) =>
    dir == 1 ? _side(s) : _front(dir == 2, s);

Art _front(bool back, GardenSeason s) {
  final a = Art(_w, _h);
  _frame(a, back);
  int fx(int x, int w) => back ? _w - x - w : x;
  // Sarmaşığın gövdesi direklere dolanır.
  for (final (x0, y0, x1, y1) in const [
    (2, 43, 8, 36),
    (8, 36, 3, 29),
    (3, 29, 8, 22),
    (8, 22, 3, 14),
    (31, 43, 28, 34),
    (28, 34, 32, 27),
  ]) {
    a.line(fx(x0, 1), y0, fx(x1, 1), y1,
        s == GardenSeason.winter ? Tone.wood0 : Tone.leaf1);
  }
  if (s == GardenSeason.winter) return _winterFront(a, fx);
  final clumps = back ? flipClumps(_vine, _w) : _vine;
  for (final (i, (rows, x, y, lift)) in clumps.indexed) {
    // Sonbaharda sarmaşık seyrelir.
    if (s == GardenSeason.autumn && (i == 2 || i == 13 || i == 15)) continue;
    stampClump(a, x, y, rows, lift);
  }
  // Sola sarkan dal.
  for (final (x, y) in const [(1, 24), (1, 25), (2, 26), (2, 27), (1, 28)]) {
    a.dot(fx(x, 1), y, Tone.leaf2);
  }
  a
    ..sprite(fx(0, 2), 26, const ['33', '.2'], _leaf)
    ..sprite(fx(1, 2), 29, const ['32', '2.'], _leaf);
  for (final (i, (x, y, rows, vivid)) in _roses.indexed) {
    if (s == GardenSeason.autumn && !vivid && i.isOdd) continue;
    a.sprite(fx(x, rows.first.length), y, rows, vivid ? _vividIn(s) : _pale);
  }
  return a;
}

const _leaf = {'3': Tone.leaf3, '2': Tone.leaf2};

/// Yapraksız, güllü dalları kurumuş; tepesinde ve diplerinde kar.
Art _winterFront(Art a, int Function(int x, int w) fx) {
  for (final (x0, y0, x1, y1) in const [
    (3, 14, 9, 8),
    (9, 8, 16, 6),
    (16, 6, 24, 7),
    (24, 7, 32, 14),
    (3, 14, 1, 24),
    (1, 24, 2, 30),
    (30, 12, 34, 20),
    (12, 7, 10, 3),
    (25, 7, 28, 2),
  ]) {
    a.line(fx(x0, 1), y0, fx(x1, 1), y1, Tone.wood1);
  }
  // Kubbenin üstüne oturan kar: her sütunun tepesine.
  for (var x = 4; x <= 31; x++) {
    for (var y = 0; y < 20; y++) {
      if (a.at(x, y) == Tone.none) continue;
      a.dot(x, y - 1, Tone.cream);
      a.dot(x, y, x % 9 < 6 ? Tone.cream : Tone.stone4);
      if (x > 9 && x < 26 && x % 5 < 3) a.dot(x, y - 2, Tone.cream);
      break;
    }
  }
  for (final (x, y, w) in const [
    (2, 16, 4),
    (6, 16, 3),
    (27, 16, 3),
    (31, 16, 3),
    (0, 23, 3),
    (32, 19, 3),
  ]) {
    snowCap(a, fx(x, w), y, w);
  }
  snowMound(a, fx(6, 1) + .0, _h - 1, 5, 3);
  snowMound(a, fx(29, 1) + .0, _h - 1, 4.5, 3);
  // Sağ uç hiç solmaz: karın ortasında üç kızıl gül ve ufak yapraklar.
  for (final (x, y) in const [(23, 7), (28, 7), (33, 12), (26, 13), (31, 17)]) {
    a.sprite(fx(x, 3), y, const ['22.', '.11'], _darkLeaf, flip: x != fx(x, 3));
  }
  for (final (x, y) in const [(25, 3), (30, 9), (27, 15)]) {
    a.sprite(fx(x, 4), y, _rose4, _vivid);
  }
  return a;
}

const _darkLeaf = {'2': Tone.leaf2, '1': Tone.leaf1};

/// Yandan: yakın ayak altta, açık ve kalın; uzak ayak bir basamak koyu ve
/// yukarıda. İkisini tepede kısa bir kavis bağlar, aralarından çimen görünür.
/// Önü sağa bakar, kızıl güller uzak uçtadır.
Art _side(GardenSeason s) {
  final a = Art(_sw, _sh);
  final winter = s == GardenSeason.winter;
  // Uzak ayak.
  a
    ..rect(9, 9, 1, 32, Tone.wood2)
    ..rect(11, 9, 1, 32, Tone.wood1);
  for (var y = 14; y < 38; y += 7) {
    a.rect(10, y, 1, 1, Tone.wood1);
  }
  // Kavis: yakın ayağın tepesinden uzak ayağınkine.
  const bow = [(1, 18), (2, 12), (4, 8), (6, 5), (8, 5), (10, 7), (11, 10)];
  for (var i = 1; i < bow.length; i++) {
    final (x0, y0) = bow[i - 1];
    final (x1, y1) = bow[i];
    final far = i > 4;
    a
      ..line(x0 + 1, y0 + 1, x1 + 1, y1 + 1, far ? Tone.wood0 : Tone.wood1)
      ..line(x0, y0, x1, y1, far ? Tone.wood2 : Tone.wood4);
  }
  // Yakın ayak: iki dikme ve sık latalar.
  a
    ..rect(0, 18, 1, _sh - 18, Tone.wood4)
    ..rect(1, 18, 1, _sh - 18, Tone.wood3)
    ..rect(4, 19, 1, _sh - 19, Tone.wood4)
    ..rect(5, 19, 1, _sh - 19, Tone.wood2);
  for (var y = 21; y < _sh - 2; y += 4) {
    a.rect(2, y, 2, 1, Tone.wood3);
  }
  // Ayaklara dolanan gövde.
  final stem = winter ? Tone.wood0 : Tone.leaf1;
  for (final (x0, y0, x1, y1) in const [
    (1, 50, 5, 44),
    (5, 44, 1, 37),
    (1, 37, 5, 29),
    (5, 29, 2, 22),
    (11, 38, 9, 31),
    (9, 31, 11, 23),
    (11, 23, 9, 16),
  ]) {
    a.line(x0, y0, x1, y1, stem);
  }
  if (winter) {
    // Kavisin ve ayakların üstünde kar.
    for (var x = 2; x < 12; x++) {
      for (var y = 0; y < 16; y++) {
        if (a.at(x, y) == Tone.none) continue;
        a.dot(x, y - 1, Tone.cream);
        a.dot(x, y, x % 5 < 3 ? Tone.cream : Tone.stone4);
        break;
      }
    }
    snowCap(a, 0, 18, 3);
    snowCap(a, 0, 33, 3);
    snowCap(a, 4, 27, 3);
    snowCap(a, 9, 27, 3);
    snowMound(a, 11, 41, 3, 2);
    snowMound(a, 3.5, _sh - 1, 3.5, 3);
    for (final (x, y) in const [(8, 9), (12, 8), (8, 16)]) {
      a.sprite(x, y, const ['22', '.1'], _darkLeaf);
    }
    for (final (x, y, rows) in const [
      (6, 2, _rose4),
      (9, 9, _rose4),
      (7, 14, _rose3),
    ]) {
      a.sprite(x, y, rows, _vivid);
    }
    return a;
  }
  final thin = s == GardenSeason.autumn;
  for (final (i, (rows, x, y, lift)) in const [
    (kClumpD, 8, 24, -1),
    (kClumpD, 8, 34, -1),
    (kClumpD, 2, 8, 0),
    (kClumpD, 5, 2, 0),
    (kClumpD, 9, 6, 0),
    (kClumpD, 8, 14, 0),
    (kClumpD, 0, 15, 0),
    (kClumpD, 1, 26, 0),
    (kClumpD, 0, 35, 0),
    (kClumpD, 2, 43, 0),
    (kClumpD, 0, 48, -1),
  ].indexed) {
    if (thin && (i == 1 || i == 7)) continue;
    stampClump(a, x, y, rows, lift);
  }
  for (final (i, (x, y, rows, vivid)) in const [
    (6, 2, _rose4, true),
    (9, 9, _rose4, true),
    (7, 14, _rose3, true),
    (2, 7, _rose3, false),
    (0, 22, _rose3, false),
    (3, 32, _bud, false),
    (1, 40, _rose3, false),
    (8, 29, _bud, false),
  ].indexed) {
    if (thin && !vivid && i.isOdd) continue;
    a.sprite(x, y, rows, vivid ? _vividIn(s) : _pale);
  }
  return a;
}
