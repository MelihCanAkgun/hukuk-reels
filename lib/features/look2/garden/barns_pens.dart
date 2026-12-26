// İnek ahırı ve koyun ağılı: avlu, çit ve arkadaki sığınak.
//
// Avlu ile çit her yönde aynı yerdedir; hayvanları motor avlunun içine eski
// yerlerine göre çizer. Yalnız sığınak ve bahçe kapısı döner.
//
// Parçalar `wild` pişirilir: avlunun çimeni ve toprağı mevsimle birlikte
// bahçenin zeminine uyar. Avlu dolu çizilir, çünkü motor yan yönlerde
// saydam avluyu baştan başa gölgeler.

import 'dart:math' as math;

import '../kit.dart';
import 'barns_coop.dart' show shingleRoof;
import 'homes_parts.dart';

/// Tuval ve ayak: eski çizimin kutusuyla aynı.
const cowBox = (w: 68, h: 58, ax: 34, ay: 57);
const sheepBox = (w: 62, h: 50, ax: 31, ay: 49);

/// Avlunun yeri: çitin sol ve sağ dışı, arka çitin ve ön çitin ayak satırı.
typedef _Yard = ({int x0, int x1, int back, int front});

const _Yard _cowYard = (x0: 6, x1: 62, back: 32, front: 57);
const _Yard _sheepYard = (x0: 6, x1: 56, back: 26, front: 49);

Art cowShedArt(int level, int dir, S s) {
  final a = Art(cowBox.w, cowBox.h);
  final lv = level.clamp(1, 5);
  const y = _cowYard;
  _ground(a, y, lv, s, dir, doorX: dir == 1 ? 40 : 26);
  _backFence(a, y, lv, s, sheep: false);
  _sideFences(a, y, lv, s, sheep: false, gate: dir == 1);
  switch (dir) {
    case 1:
      _cowSide(a, lv, s);
    case 2:
      _cowBack(a, lv, s);
    default:
      _cowFront(a, lv, s);
  }
  _cowThings(a, lv, dir, s);
  _frontFence(a, y, lv, s, sheep: false, gate: dir == 0);
  _spring(a, s);
  return a;
}

Art sheepPenArt(int level, int dir, S s) {
  final a = Art(sheepBox.w, sheepBox.h);
  final lv = level.clamp(1, 5);
  const y = _sheepYard;
  _ground(a, y, lv, s, dir, doorX: dir == 1 ? 36 : 23);
  _backFence(a, y, lv, s, sheep: true);
  _sideFences(a, y, lv, s, sheep: true, gate: dir == 1);
  switch (dir) {
    case 1:
      _sheepSide(a, lv, s);
    case 2:
      _sheepBack(a, lv, s);
    default:
      _sheepFront(a, lv, s);
  }
  _sheepThings(a, lv, dir, s);
  _frontFence(a, y, lv, s, sheep: true, gate: dir == 0);
  _spring(a, s);
  return a;
}

/// Parça `wild` pişer; bahar ise kiremidin açık tonlarını çiçek rengine
/// çevirir. Yerlerine mevsimle değişmeyen en yakın tonlar konur.
void _spring(Art a, S s) {
  if (s != S.spring) return;
  for (var y = 0; y < a.h; y++) {
    for (var x = 0; x < a.w; x++) {
      final t = a.at(x, y);
      if (t == Tone.roof3) a.dot(x, y, Tone.skin0);
      if (t == Tone.roof4) a.dot(x, y, Tone.skin1);
    }
  }
}

// ── Avlu ──

/// Çimen ve çiğnenmiş toprak; seviye arttıkça toprak küçülür, çimen gürleşir.
void _ground(Art a, _Yard yd, int lv, S s, int dir, {required int doorX}) {
  final top = yd.back - 1, h = yd.front - top;
  a.rect(yd.x0, top, yd.x1 - yd.x0, h, Tone.grass3);
  void blob(int cx, int cy, int rx, int ry, Tone t) {
    for (var y = cy - ry; y <= cy + ry; y++) {
      // Kenar ikişer satırda bir kayar; düz elips gibi durmasın.
      final jag = ((hash2(y ~/ 2, cx, 5) - .5) * 4).round();
      for (var x = cx - rx - 2; x <= cx + rx + 2; x++) {
        if (x < yd.x0 || x >= yd.x1 || y < top || y >= yd.front) continue;
        final dx = (x + jag - cx) / rx, dy = (y - cy) / (ry + .4);
        if (dx * dx + dy * dy <= 1) a.dot(x, y, t);
      }
    }
  }

  final w = yd.x1 - yd.x0;
  blob(yd.x1 - 14, yd.front - 9, 9, 3, Tone.grass4);
  blob(yd.x0 + 11, yd.back + 9, 7, 2, Tone.grass2);
  blob(yd.x0 + w ~/ 2, yd.front - 8, 6, 2, Tone.grass2);
  // Kapının önü çiğnenmiş.
  final rx = 16 - lv * 2, ry = lv >= 4 ? 3 : 4;
  blob(doorX, yd.back + 9, rx - 1, ry + 1, Tone.earth2);
  blob(doorX - rx ~/ 2, yd.back + 7, rx ~/ 2 + 2, 2, Tone.earth2);
  blob(doorX + rx ~/ 2 + 1, yd.back + 11, rx ~/ 2 + 1, 2, Tone.earth2);
  blob(doorX - 2, yd.back + 8, rx - 6, ry - 1, Tone.earth3);
  for (final (dx, dy) in [(rx + 3, 7), (-rx - 2, 12), (3, ry + 12)]) {
    a.rect(doorX + dx, yd.back + dy, 3, 1, Tone.earth2);
    a.rect(doorX + dx + 1, yd.back + dy - 1, 2, 1, Tone.earth2);
  }
  if (dir == 2) blob(yd.x0 + 9, yd.back + 6, 6, 3, Tone.earth2);
  if (lv == 1) {
    blob(yd.x1 - 11, yd.front - 10, 6, 2, Tone.earth2);
    blob(yd.x0 + 10, yd.front - 9, 4, 2, Tone.earth2);
  }
  // Ot tutamları.
  for (final (x, y) in [
    (yd.x0 + 4, yd.front - 9),
    (yd.x1 - 9, yd.back + 12),
    (yd.x0 + w ~/ 2 + 7, yd.front - 11),
    if (lv >= 3) (yd.x0 + 15, yd.front - 8),
    if (lv >= 4) (yd.x1 - 18, yd.front - 8),
  ]) {
    a.sprite(x, y, const ['d..d', '.dd.'], const {'d': Tone.grass1});
  }
  switch (s) {
    case S.spring:
      for (final (i, (x, y)) in [
        (yd.x0 + 6, yd.front - 12),
        (yd.x1 - 8, yd.front - 9),
        (yd.x1 - 15, yd.back + 14),
      ].indexed) {
        a.rect(x, y, 2, 2, i.isEven ? Tone.cream : Tone.bloom2);
      }
    case S.autumn:
      for (final (x, y) in [
        (yd.x0 + 5, yd.front - 10),
        (yd.x1 - 13, yd.front - 11),
        (yd.x0 + 18, yd.back + 15),
      ]) {
        a.sprite(x, y, const [' oo  r', 'oo  rr'],
            const {'o': Tone.gold0, 'r': Tone.roof2});
      }
    case S.summer || S.winter:
  }
}

// ── Çit ──

/// Çitin boyu (ayaktan üste) ve malzemesi.
typedef _Fence = ({Tone lit, Tone body, Tone dim});

_Fence _fence(int lv, bool sheep) => switch (lv) {
      1 => (lit: Tone.wood3, body: Tone.wood2, dim: Tone.wood1),
      5 when !sheep => (
          lit: Tone.plaster3,
          body: Tone.plaster2,
          dim: Tone.plaster0
        ),
      _ => (lit: Tone.wood4, body: Tone.wood3, dim: Tone.wood1),
    };

/// Yatay çit parçası, ayak satırı [y]. Koyun ağılında örme dal, ahırda tahta
/// korkuluk; 4. seviyeden sonra altı taş duvar.
void _run(Art a, int x0, int x1, int y, int lv, S s,
    {required bool sheep, bool low = false}) {
  final m = _fence(lv, sheep);
  final tall = low ? 4 : 6;
  final stone = lv >= 4;
  if (stone) {
    a.rect(x0, y - 2, x1 - x0, 3, Tone.stone2);
    a.rect(x0, y - 2, x1 - x0, 1, Tone.stone3);
    a.rect(x0, y, x1 - x0, 1, Tone.stone1);
    for (var x = x0 + 4, i = 0; x < x1 - 2; i++) {
      a.rect(x, y - 1, 1, 2, Tone.stone1);
      x += 5 + i % 3;
    }
  }
  final base = stone ? y - 3 : y;
  if (sheep) {
    // Örme dal: dallar kazıkların bir önünden bir ardından geçer.
    final rows = low || stone ? 2 : 3;
    for (var r = 0; r < rows; r++) {
      final yy = base - 1 - r * 2;
      for (var x = x0; x < x1; x++) {
        final over = ((x - x0 + 2) ~/ 4 + r).isEven;
        a.dot(x, yy, over ? m.lit : m.dim);
        a.dot(x, yy + 1, over ? m.body : m.dim);
      }
    }
    for (var x = x0; x < x1 - 1; x += 8) {
      final h = rows * 2 + 1 + (lv == 1 ? (x ~/ 8) % 2 : 0);
      a.rect(x, base - h, 2, h + 1, m.body);
      a.rect(x + 1, base - h, 1, h + 1, m.dim);
      a.dot(x, base - h, m.lit);
    }
  } else {
    final rails = low || stone ? [2] : (lv >= 3 ? [1, 3, 5] : [2, 5]);
    for (final r in rails) {
      final yy = base - r;
      a.rect(x0, yy, x1 - x0, 1, m.lit);
      if (!low) a.rect(x0, yy + 1, x1 - x0, 1, m.dim);
    }
    for (var x = x0, i = 0; x < x1 - 1; x += 10, i++) {
      final h = (stone ? 3 : tall) + (lv == 1 ? i % 2 : 0);
      a.rect(x, base - h, 2, h + 1, m.body);
      a.rect(x + 1, base - h, 1, h + 1, m.dim);
      a.dot(x, base - h, m.lit);
    }
    // Seviye 1'de bir korkuluk kırık.
    if (lv == 1 && !low) {
      a.rect(x0 + 32, base - 5, 6, 2, Tone.grass3);
      a.line(x0 + 32, base - 4, x0 + 36, base - 1, m.body);
    }
  }
  if (s == S.winter) {
    final top = base - (sheep ? (low || stone ? 5 : 7) : (stone ? 4 : 6));
    for (var x = x0; x < x1; x++) {
      if ((x - x0) % 13 > 9) continue;
      a.dot(x, top, Tone.cream);
      if ((x - x0) % 13 > 1 && (x - x0) % 13 < 7) a.dot(x, top - 1, Tone.cream);
    }
  }
}

void _backFence(Art a, _Yard y, int lv, S s, {required bool sheep}) {
  _run(a, y.x0, y.x1, y.back, lv, s, sheep: sheep, low: true);
}

/// Derinliğe uzanan yan çitler; [gate] ise sağ yanda bahçe kapısı.
void _sideFences(Art a, _Yard y, int lv, S s,
    {required bool sheep, required bool gate}) {
  final m = _fence(lv, sheep);
  final stone = lv >= 4;
  for (final (x, right) in [(y.x0, false), (y.x1 - 2, true)]) {
    final body = stone ? Tone.stone2 : m.body;
    final dim = stone ? Tone.stone1 : m.dim;
    final lit = stone ? Tone.stone3 : m.lit;
    final top = y.back - 3;
    a.rect(x, top, 2, y.front - top - 4, right ? dim : body);
    a.rect(x, top, 1, y.front - top - 4, right ? body : lit);
    for (var yy = top; yy < y.front - 8; yy += 6) {
      a.rect(x, yy, 2, 1, lit);
      a.rect(x, yy + 1, 2, 2, body);
      a.rect(x, yy + 3, 2, 1, dim);
      if (s == S.winter) a.rect(x, yy, 2, 1, Tone.cream);
    }
  }
  if (!gate) return;
  // Sağ yanda kapı: iki iri direk, arasında yandan görülen kanat.
  final x = y.x1 - 3, mid = (y.back + y.front) ~/ 2;
  a.rect(x, mid - 8, 3, 13, Tone.wood3);
  a.rect(x, mid - 8, 1, 13, Tone.wood4);
  a.rect(x + 2, mid - 8, 1, 13, Tone.wood1);
  a.line(x, mid + 3, x + 2, mid - 6, Tone.wood1);
  for (final yy in [mid - 11, mid + 3]) {
    a.rect(x - 1, yy, 4, 5, Tone.wood2);
    a.rect(x - 1, yy, 4, 1, Tone.wood4);
    a.rect(x + 2, yy + 1, 1, 4, Tone.wood1);
    if (s == S.winter) a.rect(x - 1, yy - 1, 4, 2, Tone.cream);
  }
}

/// Ön çit; [gate] ise ortasında bahçe kapısı.
void _frontFence(Art a, _Yard y, int lv, S s,
    {required bool sheep, required bool gate}) {
  _run(a, y.x0, y.x1, y.front, lv, s, sheep: sheep);
  final m = _fence(lv, sheep);
  // Köşe direkleri.
  for (final x in [y.x0, y.x1 - 3]) {
    final stone = lv >= 4;
    a.rect(x, y.front - 7, 3, 8, stone ? Tone.stone2 : m.body);
    a.rect(x, y.front - 7, 1, 8, stone ? Tone.stone3 : m.lit);
    a.rect(x + 2, y.front - 7, 1, 8, stone ? Tone.stone1 : m.dim);
    if (lv >= 3) a.rect(x, y.front - 8, 3, 1, stone ? Tone.stone4 : m.lit);
    if (s == S.winter) a.rect(x, y.front - 9, 3, 2, Tone.cream);
  }
  if (!gate) return;
  final cx = (y.x0 + y.x1) ~/ 2;
  // Aradan avlu görünsün diye çitin ortası boşaltılır.
  a.rect(cx - 7, y.front - 8, 14, 8, Tone.grass3);
  a.rect(cx - 7, y.front, 14, 1, Tone.earth2);
  a.rect(cx - 7, y.front - 6, 14, 1, Tone.wood4);
  a.rect(cx - 7, y.front - 5, 14, 1, Tone.wood2);
  a.rect(cx - 7, y.front - 2, 14, 1, Tone.wood4);
  a.rect(cx - 7, y.front - 1, 14, 1, Tone.wood2);
  for (var x = cx - 6; x < cx + 7; x += 4) {
    a.rect(x, y.front - 7, 2, 8, Tone.wood3);
    a.rect(x + 1, y.front - 7, 1, 8, Tone.wood1);
  }
  a.line(cx - 6, y.front - 1, cx + 6, y.front - 6, Tone.wood4);
  for (final x in [cx - 9, cx + 7]) {
    a.rect(x, y.front - 8, 2, 9, Tone.wood2);
    a.rect(x, y.front - 8, 1, 9, Tone.wood3);
    if (lv >= 5) a.rect(x, y.front - 10, 2, 2, Tone.gold1);
    if (s == S.winter) a.rect(x, y.front - 9, 2, 1, Tone.cream);
  }
  if (s == S.winter) a.rect(cx - 6, y.front - 7, 8, 1, Tone.cream);
}

// ── Ortak sığınak parçaları ──

/// Açık cephenin karanlık içi.
void _inside(Art a, int x0, int x1, int top, int floor) {
  a.rect(x0, top, x1 - x0, floor - top, Tone.wood0);
  for (var x = x0 + 3; x < x1 - 1; x += 5) {
    a.rect(x, top + 2, 1, floor - top - 2, Tone.wood1);
  }
  a.rect(x0, floor - 2, x1 - x0, 2, Tone.wood2);
  for (var x = x0 + 1, i = 0; x < x1 - 3; x += 7, i++) {
    a.rect(x, floor - 2 + i % 2, 3, 1, Tone.gold0);
  }
}

/// Saman dolu yemlik: çapraz çıtalı raf.
void _manger(Art a, int x0, int x1, int y) {
  for (var x = x0; x < x1; x++) {
    final h = 2 + ((hash2(x ~/ 2, 4) * 2.2).floor());
    a.rect(x, y - h, 1, h, Tone.gold1);
    a.dot(x, y - h, (x ~/ 3).isEven ? Tone.gold2 : Tone.gold1);
  }
  for (var x = x0; x < x1; x += 4) {
    a.line(x, y - 2, x + 2, y + 2, Tone.wood3);
  }
  a.rect(x0 - 1, y + 2, x1 - x0 + 2, 1, Tone.wood4);
  a.rect(x0 - 1, y + 3, x1 - x0 + 2, 1, Tone.wood1);
}

/// Direk; [stone] ise taş ayaklı, [brace] ise payandalı.
void _post(Art a, int x, int top, int floor,
    {bool stone = false, bool brace = false}) {
  a.rect(x, top, 3, floor - top, Tone.wood3);
  a.rect(x, top, 1, floor - top, Tone.wood4);
  a.rect(x + 2, top, 1, floor - top, Tone.wood1);
  if (stone) {
    a.rect(x - 1, floor - 3, 5, 3, Tone.stone2);
    a.rect(x - 1, floor - 3, 5, 1, Tone.stone3);
    a.rect(x + 3, floor - 2, 1, 2, Tone.stone1);
  }
  if (!brace) return;
  a.line(x - 3, top + 1, x - 1, top + 3, Tone.wood4);
  a.line(x + 5, top + 1, x + 3, top + 3, Tone.wood2);
}

/// Taş yan duvar.
void _stonePier(Art a, int x, int w, int top, int floor) {
  a.rect(x, top, w, floor - top, Tone.stone1);
  for (var row = 0, y = top; y < floor; row++, y += 4) {
    final h = math.min(3, floor - y);
    final cut = row.isEven ? w - 3 : 3;
    a.rect(x, y, cut - 1, h, Tone.stone2);
    a.rect(x, y, cut - 1, 1, Tone.stone3);
    a.rect(x + cut, y, w - cut, h, Tone.stone2);
    a.rect(x + cut, y, w - cut - 1, 1, Tone.stone3);
  }
}

/// Damda saman kapağı olan küçük alınlık.
void _hayGable(Art a, int cx, int top, int half, int rise, int eave, S s,
    {bool framed = false}) {
  for (var dx = -half + 2; dx <= half - 2; dx++) {
    final from = top + (dx.abs() * rise / half).round() + 3;
    for (var y = from; y <= eave; y++) {
      var t = y < from + 2 || dx.abs() % 3 == 2 ? Tone.wood1 : Tone.wood2;
      if (framed) {
        t = y < from + 2
            ? Tone.plaster0
            : (dx > 4 ? Tone.plaster1 : Tone.plaster2);
        // Ahşap çatkı: iki dikme ve çaprazlar.
        if (dx.abs() == half ~/ 2 + 1) t = Tone.wood2;
        if (dx.abs() > half ~/ 2 + 1 &&
            y == eave - (dx.abs() - half ~/ 2 - 2)) {
          t = Tone.wood2;
        }
      }
      a.dot(cx + dx, y, t);
    }
  }
  gable(a, cx, top, half, rise, band: 4, fill: false, s: s);
  final w = half - 2, y = top + rise - 1;
  a.rect(cx - w ~/ 2 - 1, y - 2, w + 2, eave - y + 3, Tone.wood4);
  a.rect(cx - w ~/ 2, y - 1, w, eave - y + 2, Tone.wood0);
  a.rect(cx - w ~/ 2, eave - 1, w, 2, Tone.gold1);
  a.rect(cx - w ~/ 2 + 1, eave - 2, w - 2, 1, Tone.gold2);
  a.rect(cx - w ~/ 2, eave + 1, w, 1, Tone.gold0);
  if (!framed) return;
  a.sprite(cx - 2, top + 4, const [
    ' ww ',
    'wkkw',
    ' ww ',
  ], const {
    'w': Tone.plaster2,
    'k': Tone.water0
  });
}

// ── Ahır ──

void _cowFront(Art a, int lv, S s) {
  const floor = 38;
  final (x0, x1, eave) = const [
    (10, 46, 24),
    (9, 50, 24),
    (8, 52, 23),
    (8, 54, 22),
    (8, 54, 22),
  ][lv - 1];
  _inside(a, x0 + 1, x1 - 1, eave, floor);
  _manger(a, x0 + 5, x1 - 5, 32);
  if (lv >= 4) {
    _stonePier(a, x0, 7, eave, floor);
    _stonePier(a, x1 - 7, 7, eave, floor);
    _post(a, (x0 + x1) ~/ 2 - 1, eave, floor, stone: true, brace: true);
  } else {
    _post(a, x0, eave, floor, stone: lv >= 3);
    _post(a, x1 - 3, eave, floor, stone: lv >= 3);
    if (lv >= 2) {
      _post(a, (x0 + x1) ~/ 2 - 1, eave, floor, stone: lv >= 3, brace: lv >= 3);
    }
  }
  _cowRoof(a, lv, s, x0, x1, eave);
  if (lv >= 5) {
    lantern(a, x0 + 8, eave + 2, s);
    lantern(a, x1 - 13, eave + 2, s);
  }
}

/// Ahırın damı: 1 eğri tahta, 2 padavra, 3+ bordo kiremit ve saman kapağı.
void _cowRoof(Art a, int lv, S s, int x0, int x1, int eave,
    {bool loft = true}) {
  final winter = s == S.winter;
  if (lv == 1) {
    for (var x = x0 - 3; x < x1 + 3; x++) {
      final i = x - x0 + 3;
      final top = eave - 7 + i * 3 ~/ (x1 - x0 + 6);
      final board = (i ~/ 6) % 3;
      a.rect(x, top, 1, 6, board == 1 ? Tone.wood3 : Tone.wood2);
      a.dot(x, top, Tone.wood4);
      a.dot(x, top + 3, board == 1 ? Tone.wood2 : Tone.wood1);
      a.dot(x, top + 6, Tone.wood1);
      a.dot(x, top + 7, Tone.wood0);
      if (i % 6 == 5) a.rect(x, top + 1, 1, 5, Tone.wood1);
      if (winter) {
        final d = 2 + ((i ~/ 4) % 2);
        a.rect(x, top - 1, 1, d, Tone.cream);
        a.dot(x, top + d - 1, Tone.stone4);
      }
    }
    a.rect(x0 + 17, eave - 5, 6, 3, Tone.stone2);
    a.rect(x0 + 17, eave - 5, 6, 1, winter ? Tone.cream : Tone.stone3);
    return;
  }
  final top = const [0, 14, 12, 9, 9][lv - 1];
  final roof =
      Roof(top, eave + 3, x0 + 3, x1 - 3, x0 - 3, x1 + 3, seed: lv + 4);
  if (lv == 2) {
    shingleRoof(a, roof, s);
    return;
  }
  roof.paint(a, rafters: false);
  if (winter) roof.snow(a, cover: .42, icicles: [x0 - 1, x1]);
  if (lv >= 5) {
    // Alın tahtasında oyma dişler.
    for (var x = x0 - 1; x < x1; x += 4) {
      a.rect(x, eave + 4, 2, 1, Tone.wood4);
    }
  }
  if (!loft) {
    if (lv >= 5) _vane(a, x0 + 8, top);
    return;
  }
  final cx = (x0 + x1) ~/ 2;
  switch (lv) {
    case 3:
      _hayGable(a, cx, 7, 9, 7, 18, s);
    case 4:
      _hayGable(a, cx, 3, 12, 9, 17, s);
    default:
      _hayGable(a, cx, 2, 14, 11, 18, s, framed: true);
      _vane(a, x0 + 5, top);
  }
}

/// Mahyaya dikili horozlu rüzgâr gülü.
void _vane(Art a, int x, int ridge) {
  a.rect(x, ridge - 4, 1, 4, Tone.stone1);
  a.rect(x - 3, ridge - 2, 7, 1, Tone.stone1);
  a.sprite(x - 2, ridge - 7, const [
    '   r ',
    'g gg ',
    ' ggg ',
  ], const {
    'g': Tone.gold1,
    'r': Tone.roof3
  });
}

/// Yan: tek eğimli dam, öne (sağa) doğru yükselir.
void _cowSide(Art a, int lv, S s) {
  const floor = 38;
  final winter = s == S.winter;
  final (x0, x1, high) = const [
    (10, 42, 22),
    (10, 43, 20),
    (9, 44, 17),
    (9, 45, 14),
    (9, 45, 12),
  ][lv - 1];
  final low = high + 9;
  int roofAt(int x) => low + ((high - low) * (x - x0) / (x1 - x0)).round();
  // Yan duvar.
  for (var x = x0; x < x1 - 8; x++) {
    for (var y = roofAt(x) + 3; y < floor; y++) {
      a.dot(
          x,
          y,
          (x - x0) % 4 == 3
              ? Tone.wood1
              : (x < x0 + 8 ? Tone.wood3 : Tone.wood2));
    }
  }
  if (lv >= 4) {
    _stonePier(a, x0, x1 - x0 - 8, floor - 8, floor);
  }
  // Ön ağız yandan: karanlık dilim, saman ve direk.
  _inside(a, x1 - 8, x1 - 2, roofAt(x1 - 8) + 3, floor);
  a.rect(x1 - 8, floor - 8, 5, 3, Tone.gold1);
  a.rect(x1 - 7, floor - 9, 3, 1, Tone.gold2);
  _post(a, x1 - 9, roofAt(x1 - 8) + 3, floor, stone: lv >= 3);
  _post(a, x1 - 2, high + 3, floor, stone: lv >= 3);
  // Dam: yukarıdan görülen eğimli yüz.
  final (hi, mid, dim, under) = switch (lv) {
    1 || 2 => (Tone.wood4, Tone.wood2, Tone.wood1, Tone.wood0),
    _ => (Tone.roof3, Tone.roof2, Tone.roof1, Tone.roof0),
  };
  for (var x = x0 - 3; x < x1 + 4; x++) {
    final y = roofAt(x);
    a.rect(x, y - 7, 1, 9, mid);
    a.rect(x, y - 7, 1, 2, hi);
    // Kiremit sıraları eğime koşut, ek yerleri şaşırtmalı.
    a.dot(x, y - 3, (x + 2) % 9 < 6 ? dim : mid);
    if (x % 6 == 0) a.rect(x, y - 2, 1, 2, dim);
    if (x % 6 == 3) a.rect(x, y - 5, 1, 2, dim);
    a.dot(x, y + 1, hi);
    a.dot(x, y + 2, under);
    if (x == x0 - 3 || x == x1 + 3) a.rect(x, y - 7, 1, 10, under);
    if (winter) {
      final d = 4 + (x ~/ 6) % 2;
      a.rect(x, y - 8, 1, d, Tone.cream);
      a.dot(x, y - 9 + d, Tone.stone4);
      a.dot(x, y + 1, x % 7 < 4 ? Tone.cream : hi);
    }
  }
  if (winter) icicle(a, x0 - 2, roofAt(x0 - 2) + 3, 3);
  // Seviyenin pencereleri.
  void pane(int x) {
    final y = math.max(roofAt(x) + 5, floor - 14);
    a.rect(x - 1, y, 7, 7, lv >= 4 ? Tone.stone4 : Tone.wood4);
    a.rect(x, y + 1, 5, 5, Tone.water0);
    a.rect(x, y + 1, 2, 2, Tone.water1);
    a.rect(x + 2, y + 1, 1, 5, Tone.wood3);
    if (winter) a.rect(x - 1, y + 6, 7, 1, Tone.cream);
  }

  if (lv >= 2) pane(x0 + 5);
  if (lv >= 3) pane(x0 + 16);
  if (lv >= 4) {
    // Samanlık: duvarın üstünde küçük kapak.
    final x = x1 - 18;
    a.rect(x, roofAt(x) + 5, 7, 6, Tone.wood4);
    a.rect(x + 1, roofAt(x) + 6, 5, 4, Tone.wood0);
    a.rect(x + 1, roofAt(x) + 8, 5, 2, Tone.gold1);
  }
  if (lv >= 5) {
    lantern(a, x1 - 13, floor - 16, s);
    _vane(a, x1 - 4, high - 6);
  }
}

/// Arka: kapalı duvar ve aynı dam; saman kapağı yok.
void _cowBack(Art a, int lv, S s) {
  const floor = 38;
  final (x0, x1, eave) = const [
    (14, 50, 24),
    (14, 55, 24),
    (14, 58, 23),
    (13, 59, 22),
    (13, 59, 22),
  ][lv - 1];
  for (var x = x0; x < x1; x++) {
    a.rect(
        x,
        eave,
        1,
        floor - eave,
        (x - x0) % 4 == 3
            ? Tone.wood1
            : (x > x1 - 9 ? Tone.wood1 : Tone.wood2));
  }
  a.rect(x0, eave, 2, floor - eave, Tone.wood3);
  if (lv >= 4) {
    _stonePier(a, x0, x1 - x0, floor - 8, floor);
    a.rect(x0, floor - 9, x1 - x0, 1, Tone.wood4);
  }
  _cowRoof(a, lv, s, x0, x1, eave, loft: false);
  for (final x in [x0 + 7, x1 - 13, if (lv >= 4) (x0 + x1) ~/ 2 - 3]) {
    if (lv == 1) break;
    a.rect(x - 1, eave + 6, 8, 6, Tone.wood4);
    a.rect(x, eave + 7, 6, 4, Tone.water0);
    a.rect(x, eave + 7, 2, 2, Tone.water1);
    a.rect(x + 3, eave + 7, 1, 4, Tone.wood3);
    if (s == S.winter) a.rect(x - 1, eave + 11, 8, 1, Tone.cream);
  }
  if (lv == 1) {
    a.line(x0 + 4, floor - 2, x0 + 16, eave + 5, Tone.wood4);
    a.rect(x1 - 12, eave + 7, 4, 4, Tone.wood0);
  }
  if (lv >= 3) {
    // Damın ortasında havalandırma.
    final cx = (x0 + x1) ~/ 2;
    final top = const [0, 0, 6, 3, 2][lv - 1];
    a.rect(cx - 4, top + 2, 8, 6, Tone.wood3);
    a.rect(cx - 2, top + 4, 4, 1, Tone.wood1);
    a.rect(cx - 2, top + 6, 4, 1, Tone.wood1);
    for (var i = 0; i < 3; i++) {
      a.rect(cx - 3 - i * 2, top + i, 6 + i * 4, 1,
          s == S.winter ? Tone.cream : (i == 0 ? Tone.roof3 : Tone.roof2));
    }
    a.rect(cx - 7, top + 3, 14, 1, Tone.roof0);
  }
}

/// Avludaki eşya: saman, su teknesi, güğüm. Hayvanların arkasında durur.
void _cowThings(Art a, int lv, int dir, S s) {
  final winter = s == S.winter;
  void bale(int x, int y) {
    a.sprite(x, y - 5, const [
      ' ppppppp ',
      'gggwgggwd',
      'gggwgggwd',
      'ggdwggdwd',
      'gggwgggwd',
      ' dddddddd',
    ], const {
      'p': Tone.gold2,
      'g': Tone.gold1,
      'd': Tone.gold0,
      'w': Tone.wood3
    });
    if (winter) a.rect(x + 1, y - 6, 7, 2, Tone.cream);
  }

  void trough(int x, int y, int w) {
    final stone = lv >= 4;
    a.rect(x, y - 4, w, 5, stone ? Tone.stone2 : Tone.wood2);
    a.rect(x, y - 4, w, 1, stone ? Tone.stone4 : Tone.wood4);
    a.rect(x + 1, y - 3, w - 2, 2, winter ? Tone.water3 : Tone.water2);
    a.rect(x + 2, y - 3, 3, 1, winter ? Tone.cream : Tone.water3);
    a.rect(x, y, w, 1, stone ? Tone.stone1 : Tone.wood1);
    for (final px in [x, x + w - 2]) {
      a.rect(px, y + 1, 2, 1, stone ? Tone.stone1 : Tone.wood1);
    }
  }

  void can(int x, int y) {
    a.sprite(x, y - 7, const [
      ' hh ',
      ' md ',
      'hhmd',
      'kkkk',
      'hmmd',
      'hmmd',
      'kkkk',
    ], const {
      'h': Tone.stone4,
      'm': Tone.stone3,
      'd': Tone.stone2,
      'k': Tone.stone1
    });
    if (winter) a.rect(x + 1, y - 8, 2, 1, Tone.cream);
  }

  final left = dir == 2 ? 3 : 0;
  bale(9 + left, 40);
  if (lv >= 2) trough(dir == 1 ? 46 : 47, 40, 12);
  if (lv == 1) {
    // Kova.
    a.rect(50, 36, 6, 5, Tone.wood2);
    a.rect(50, 36, 6, 1, Tone.wood4);
    a.rect(50, 38, 6, 1, Tone.stone1);
    a.rect(51, 37, 4, 1, winter ? Tone.water3 : Tone.water2);
  }
  if (lv >= 3) bale(13 + left, 35);
  if (lv >= 4) {
    can(19 + left, 40);
    if (lv >= 5) can(24 + left, 41);
  }
}

// ── Koyun ağılı ──

/// Saz dam. [top] her sütunun en üstü, [eave] alt kenarı.
void _thatch(Art a, int x0, int x1, double Function(int x) top,
    int Function(int x) eave, S s) {
  final mid = (x0 + x1) / 2;
  // Kışın toprak tonları griye döner; saz sıcak kalsın diye ahşaba geçilir.
  final winter = s == S.winter;
  final (tip, body, low, deep) = winter
      ? (Tone.wood4, Tone.wood4, Tone.wood3, Tone.wood2)
      : (Tone.earth4, Tone.earth3, Tone.earth2, Tone.earth1);
  for (var x = x0; x < x1; x++) {
    final t = top(x).round(), b = eave(x);
    final dim = x > mid + (x1 - x0) * .18;
    final lit = x < mid - (x1 - x0) * .12;
    // Kat kat saz: her katın ucu dişli ve altı gölgeli.
    final tooth = (hash2(x ~/ 2, 9) * 2).floor();
    for (var y = t; y <= b; y++) {
      final k = (b - y + tooth) % 5;
      var tone = dim ? low : body;
      if (k == 4) tone = dim ? deep : low;
      if (k == 3 && lit && x % 3 != 0) tone = tip;
      if (y == t) tone = dim ? body : tip;
      if (y == b) tone = deep;
      a.dot(x, y, tone);
    }
    a.dot(x, b + 1, hash2(x ~/ 3, 17) > .6 ? deep : Tone.wood1);
    if (s == S.winter) {
      final d = 3 + ((hash2(x ~/ 4, 12) * 3).floor());
      final edge = math.min(t + d, b - 2);
      for (var y = t - 1; y <= edge; y++) {
        a.dot(
            x,
            y,
            y >= edge
                ? (dim ? Tone.water3 : Tone.stone4)
                : (dim && y > t + 1 ? Tone.stone4 : Tone.cream));
      }
      a.dot(x, b, x % 7 < 4 ? Tone.cream : deep);
    }
  }
}

/// Kubbe biçimli dam: [cx] ortasında, [half] yarı en, tepe [top], saçak
/// [eave]. [point] büyüdükçe tepe sivrilir.
void _dome(Art a, int cx, int half, int top, int eave, S s,
    {double point = 0}) {
  double at(int x) {
    final k = ((x + .5 - cx) / half).abs().clamp(0.0, 1.0);
    final round = 1 - math.sqrt(math.max(0, 1 - k * k));
    return top + (eave - top - 3) * (round * (1 - point) + k * point);
  }

  _thatch(a, cx - half, cx + half, at,
      (x) => eave + (hash2(x ~/ 3, 2) * 1.8).floor(), s);
  // Tepede saz bağı.
  if (s != S.winter) {
    a.rect(cx - 3, top - 1, 6, 1, Tone.earth3);
    a.rect(cx - 2, top + 1, 4, 1, Tone.wood3);
  }
}

/// Örme dal duvar.
void _wattle(Art a, int x0, int x1, int y0, int y1) {
  for (var y = y0; y < y1; y++) {
    final row = (y - y0) ~/ 2;
    for (var x = x0; x < x1; x++) {
      final over = ((x - x0 + 2) ~/ 4 + row).isEven;
      final upper = (y - y0).isEven;
      a.dot(
          x,
          y,
          upper
              ? (over ? Tone.wood4 : Tone.wood2)
              : (over ? Tone.wood2 : Tone.wood1));
    }
  }
  a.rect(x0, y0, 2, y1 - y0, Tone.wood3);
  a.rect(x1 - 2, y0, 2, y1 - y0, Tone.wood1);
}

/// Taş duvar (ağılın 4. ve 5. seviyesi).
void _rubble(Art a, int x0, int x1, int y0, int y1, {bool round = false}) {
  a.rect(x0, y0, x1 - x0, y1 - y0, Tone.stone1);
  for (var row = 0, y = y0; y < y1; row++, y += 4) {
    var x = x0 - row % 2 * 3, i = row;
    while (x < x1) {
      final w = const [7, 5, 8, 6][i % 4];
      final l = math.max(x, x0), r = math.min(x + w - 1, x1);
      final h = math.min(3, y1 - y);
      if (r - l >= 2) {
        final dim = round && l > x1 - 9;
        final lit = round && r < x0 + 10;
        a.rect(l, y, r - l, h,
            dim ? Tone.stone1 : (lit ? Tone.stone3 : Tone.stone2));
        a.rect(l, y, r - l - 1, 1,
            dim ? Tone.stone2 : (lit ? Tone.stone4 : Tone.stone3));
      }
      x += w;
      i++;
    }
  }
}

/// Kemerli karanlık ağız, dibinde saman.
void _mouth(Art a, int x, int floor, int w, int h, {Tone frame = Tone.wood3}) {
  for (var i = 0; i < w; i++) {
    final edge = math.min(i, w - 1 - i);
    final rise = edge == 0 ? h - 3 : (edge == 1 ? h - 1 : h);
    a.rect(x + i, floor - rise - 1, 1, 1, frame);
    a.rect(x + i, floor - rise, 1, rise, Tone.wood0);
  }
  a.rect(x - 1, floor - h + 3, 1, h - 3, frame);
  a.rect(x + w, floor - h + 3, 1, h - 3, frame.darker());
  a.rect(x + 1, floor - 2, w - 2, 2, Tone.gold0);
  a.rect(x + 2, floor - 3, w ~/ 2, 1, Tone.gold1);
}

void _sheepFront(Art a, int lv, S s) {
  const floor = 32;
  switch (lv) {
    case 1:
      // Dallardan çatılmış saz çadır.
      _thatch(
          a, 9, 37, (x) => 15 + (x + .5 - 23).abs() * 1.2, (_) => floor - 2, s);
      for (var i = 0; i < 12; i++) {
        final half = i * 7 ~/ 12;
        a.rect(23 - half, floor - 12 + i, half * 2 + 1, 1, Tone.wood0);
      }
      a.rect(19, floor - 2, 9, 2, Tone.gold0);
      a.line(19, 12, 25, 18, Tone.wood2);
      a.line(27, 12, 21, 18, Tone.wood3);
      for (final x in [9, 36]) {
        a.rect(x, floor - 2, 1, 2, Tone.wood1);
      }
    case 2:
      // Örme duvarlı, saz kubbeli kulübe.
      _wattle(a, 11, 36, 23, floor);
      _mouth(a, 18, floor, 11, 10);
      _dome(a, 23, 16, 11, 23, s);
    case 3:
      // Yarısı kapalı sığınak: solda örme duvar ve ağız, sağda açık sundurma.
      _inside(a, 29, 49, 21, floor);
      _wool(a, 33, floor, s);
      _wool(a, 40, floor, s);
      _wool(a, 37, floor - 6, s);
      _post(a, 47, 21, floor, stone: true);
      _wattle(a, 9, 30, 21, floor);
      _mouth(a, 14, floor, 11, 10);
      _dome(a, 29, 23, 8, 21, s);
    case 4:
      // Taş duvar, küçük pencere, geniş saz dam.
      _rubble(a, 8, 33, 21, floor);
      _inside(a, 33, 50, 21, floor);
      _wool(a, 35, floor, s);
      _wool(a, 42, floor, s);
      _wool(a, 39, floor - 6, s);
      _post(a, 49, 21, floor, stone: true, brace: true);
      _mouth(a, 16, floor, 11, 11, frame: Tone.wood4);
      a.rect(9, 24, 5, 5, Tone.wood4);
      a.rect(10, 25, 3, 3, Tone.water0);
      _dome(a, 30, 25, 7, 21, s);
      _hayDoor(a, 22, 12, s);
    default:
      // Yuvarlak taş ağıl evi, sivri saz külah; yanında yün sundurması.
      _inside(a, 34, 51, 23, floor);
      _wool(a, 36, floor, s);
      _wool(a, 43, floor, s);
      _wool(a, 40, floor - 6, s);
      _post(a, 50, 23, floor, stone: true, brace: true);
      _rubble(a, 8, 35, 20, floor, round: true);
      _mouth(a, 16, floor, 11, 11, frame: Tone.plaster2);
      for (final x in [10, 29]) {
        a.rect(x, 23, 4, 4, Tone.plaster2);
        a.rect(x + 1, 24, 2, 2, Tone.water0);
      }
      _dome(a, 43, 12, 14, 23, s, point: .5);
      _dome(a, 21, 17, 4, 21, s, point: .55);
      // Külahın alemi.
      a.rect(21, 1, 1, 3, Tone.stone1);
      a.rect(20, 0, 3, 2, Tone.gold1);
      lantern(a, 30, 20, s);
  }
  if (s == S.winter) drift(a, 9, 16, floor, s);
}

/// Damdaki küçük saman kapağı (4. seviye).
void _hayDoor(Art a, int x, int y, S s) {
  a.rect(x, y, 10, 8, Tone.wood4);
  a.rect(x + 1, y + 1, 8, 7, Tone.wood0);
  a.rect(x + 1, y + 5, 8, 3, Tone.gold1);
  a.rect(x + 2, y + 4, 5, 1, Tone.gold2);
  a.rect(x - 1, y - 1, 12, 1, Tone.wood2);
  if (s == S.winter) a.rect(x - 1, y - 2, 12, 2, Tone.cream);
}

/// Bağlanmış yün balyası (8 × 7).
void _wool(Art a, int x, int floor, S s) {
  a.sprite(x, floor - 7, const [
    '  cccc  ',
    ' ccwccp ',
    'cccwccpp',
    'cccwccpp',
    'ccpwcppq',
    'ppqwpqqq',
    ' qqqqqq ',
  ], const {
    'c': Tone.cream,
    'p': Tone.plaster2,
    'q': Tone.plaster1,
    'w': Tone.wood3
  });
}

/// Yan: kubbe dar durur, sağda ağzın kenarı.
void _sheepSide(Art a, int lv, S s) {
  const floor = 32;
  switch (lv) {
    case 1:
      _thatch(
          a,
          9,
          37,
          (x) => 16 + math.max(0, 16 - x) * 1.7 + math.max(0, x - 30) * 1.7,
          (_) => floor - 2,
          s);
      a.rect(13, 15, 21, 1, s == S.winter ? Tone.cream : Tone.wood3);
      for (final x in [13, 29]) {
        a.line(x, 11, x + 4, 16, Tone.wood3);
        a.line(x + 4, 11, x, 16, Tone.wood2);
      }
    case 2:
      _wattle(a, 11, 34, 23, floor);
      a.rect(32, 24, 3, floor - 24, Tone.wood0);
      _dome(a, 22, 15, 11, 23, s);
    case 3 || 4:
      if (lv == 3) {
        _wattle(a, 10, 37, 21, floor);
      } else {
        _rubble(a, 10, 37, 21, floor);
      }
      a.rect(35, 22, 4, floor - 22, Tone.wood0);
      a.rect(35, floor - 3, 4, 3, Tone.gold0);
      _post(a, 39, 21, floor, stone: true);
      a.rect(17, 24, 7, 6, Tone.wood4);
      a.rect(18, 25, 5, 4, Tone.water0);
      a.rect(20, 25, 1, 4, Tone.wood3);
      _dome(a, 25, 20, lv == 3 ? 8 : 7, 21, s);
    default:
      _rubble(a, 9, 40, 20, floor, round: true);
      a.rect(37, 22, 4, floor - 22, Tone.wood0);
      for (final x in [15, 27]) {
        a.rect(x, 23, 5, 5, Tone.plaster2);
        a.rect(x + 1, 24, 3, 3, Tone.water0);
      }
      _dome(a, 25, 19, 4, 21, s, point: .55);
      a.rect(25, 1, 1, 3, Tone.stone1);
      a.rect(24, 0, 3, 2, Tone.gold1);
      lantern(a, 38, 20, s);
  }
  if (s == S.winter) drift(a, 9, 17, floor, s);
}

/// Arka: ağızsız duvar ve aynı dam.
void _sheepBack(Art a, int lv, S s) {
  const floor = 32;
  switch (lv) {
    case 1:
      _thatch(a, 25, 53, (x) => 15 + (x + .5 - 39).abs() * 1.2,
          (_) => floor - 2, s);
      a.line(35, 12, 41, 18, Tone.wood2);
      a.line(43, 12, 37, 18, Tone.wood3);
    case 2:
      _wattle(a, 26, 51, 23, floor);
      _dome(a, 39, 16, 11, 23, s);
    case 3:
      _wattle(a, 13, 52, 21, floor);
      _dome(a, 33, 23, 8, 21, s);
    case 4:
      _rubble(a, 12, 54, 21, floor);
      for (final x in [20, 41]) {
        a.rect(x, 24, 6, 5, Tone.wood4);
        a.rect(x + 1, 25, 4, 3, Tone.water0);
      }
      _dome(a, 32, 25, 7, 21, s);
    default:
      _rubble(a, 11, 28, 23, floor);
      _dome(a, 19, 12, 14, 23, s, point: .5);
      _rubble(a, 27, 54, 20, floor, round: true);
      for (final x in [31, 46]) {
        a.rect(x, 23, 4, 4, Tone.plaster2);
        a.rect(x + 1, 24, 2, 2, Tone.water0);
      }
      _dome(a, 41, 17, 4, 21, s, point: .55);
      a.rect(41, 1, 1, 3, Tone.stone1);
      a.rect(40, 0, 3, 2, Tone.gold1);
  }
}

/// Avludaki eşya: yalak, saman, yün sepeti.
void _sheepThings(Art a, int lv, int dir, S s) {
  final winter = s == S.winter;
  final x = dir == 2 ? 9 : 42;
  if (lv == 1) {
    a.sprite(x, 29, const [
      '  ppp   ',
      ' pgggp  ',
      'pgggggg ',
      'ggdggdgd',
      'dddddddd',
    ], const {
      'p': Tone.gold2,
      'g': Tone.gold1,
      'd': Tone.gold0
    });
    if (winter) a.rect(x + 1, 29, 5, 2, Tone.cream);
    return;
  }
  // Yalak.
  final stone = lv >= 4;
  a.rect(x, 32, 11, 4, stone ? Tone.stone2 : Tone.wood2);
  a.rect(x, 32, 11, 1, stone ? Tone.stone4 : Tone.wood4);
  a.rect(x + 1, 33, 9, 1, winter ? Tone.water3 : Tone.water2);
  a.rect(x + 2, 33, 3, 1, winter ? Tone.cream : Tone.water3);
  a.rect(x, 35, 11, 1, stone ? Tone.stone1 : Tone.wood1);
  if (lv < 4) return;
  // Yumak sepeti.
  final bx = dir == 2 ? 22 : 8;
  a.sprite(bx, 31, const [
    ' bb cc ',
    'bbbccc ',
    'wwwwwwd',
    'wkwkwkd',
    ' ddddd ',
  ], const {
    'b': Tone.bloom2,
    'c': Tone.cream,
    'w': Tone.wood4,
    'k': Tone.wood3,
    'd': Tone.wood2
  });
}
