// Küçük süslerin yeni görünümdeki canlı katmanı: sulakta halka ve damla,
// havuzda parıltı, dönen fırıldak, alevin dili ve kıvılcımı. Yerler çizim
// dosyalarındaki tablolardan gelir; tek boya, renkler evre başına bir kez.

import 'dart:ui';

import '../../garden/garden_time.dart';
import '../kit.dart';
import '../look.dart' show newLook;
import '../palette.dart' show phaseColor;
import 'decor_fire.dart';
import 'decor_posts.dart';
import 'decor_water.dart';

const _kinds = {'birdBath', 'pinwheel', 'kiddiePool', 'firePit'};

/// `paintKindAnim` ile aynı parametreler ve aynı sözleşme: [x], [y] yeni
/// resmin sol üst köşesi; yön 3'te tuvali çağıran aynalar (burada yön 1
/// çizilir). Tür buradansa true döner: o zaman eski canlandırma ÇİZİLMEZ
/// (kışın donan suda çizecek bir şey olmasa da).
bool paintDecor2(Canvas canvas, String kind,
    {required double x,
    required double y,
    required int level,
    required int dir,
    required int variant,
    required double t,
    required int seed,
    required GardenTime time}) {
  if (!newLook.value || !_kinds.contains(kind)) return false;
  if (!t.isFinite || !x.isFinite || !y.isFinite) return true;
  _canvas = canvas;
  _x = x;
  _y = y;
  _tones = _lit(time.phase);
  // Yan yana duran iki eşya aynı kareyi göstermesin.
  final phase = t + ((seed * 37) & 0xFF) * .017;
  final ad = dir == 3 ? 1 : (dir == 1 || dir == 2 ? dir : 0);
  final lv = level.clamp(1, 5);
  switch (kind) {
    case 'birdBath' when !time.winter:
      _bath(lv, (phase * 5).floor() % 8);
    case 'kiddiePool' when !time.winter:
      _pool(ad, (phase * 4).floor() % 6);
    case 'pinwheel':
      _pinwheel(ad, (phase * 8).floor() % 4, pinwheelTones(time.season));
    case 'firePit':
      // Gece dilin ucu da ışıktır; kiremit tonu karanlıkta sönük kalır.
      _fire(
          lv, ad, (phase * 8).floor() % 6, time.dark ? Tone.glow0 : Tone.roof4);
  }
  return true;
}

final Paint _paint = Paint()..isAntiAlias = false;
final _colors = <GardenPhase, List<Color>>{};

/// Tonların o evredeki renkleri; ışık (`glow`) gece kararmaz.
List<Color> _lit(GardenPhase phase) => _colors[phase] ??= [
      for (final t in Tone.values)
        Color(t == Tone.glow0 || t == Tone.glow1
            ? t.argb
            : phaseColor(t.argb, phase)),
    ];

late Canvas _canvas;
late List<Color> _tones;
double _x = 0, _y = 0;

void _px(int dx, int dy, Tone t, [int w = 1]) {
  _canvas.drawRect(Rect.fromLTWH(_x + dx, _y + dy, w.toDouble(), 1),
      _paint..color = _tones[t.index]);
}

void _bath(int level, int f) {
  final b = bathOf(level);
  final top = kBathH - b.rows.length;
  final wy = top + b.water;
  final drip = b.drip;
  if (drip == null) {
    // Ara sıra ortadan açılan halka, sonra kayan bir parıltı.
    switch (f) {
      case 0:
        _px(9, wy, Tone.water3, 2);
      case 1:
        _px(8, wy, Tone.water3);
        _px(11, wy, Tone.water3);
      case 2:
        _px(7, wy, Tone.water3);
        _px(12, wy, Tone.water3);
      case 3:
        _px(6, wy, Tone.water3);
        _px(13, wy, Tone.water3);
      case 5:
        _px(b.x0 + 3, wy - 1, Tone.cream);
      case 6:
        _px(b.x0 + 4, wy - 1, Tone.cream);
    }
    return;
  }
  // Üst çanağın iki yanından damla; düştüğü yerde su sıçrar.
  for (final (i, x) in kBathDrips.indexed) {
    final step = (f + i * 2) % 4;
    _px(x, top + drip.$1 + step, step.isEven ? Tone.water3 : Tone.water2);
    if (step == 0) {
      _px(x - 1, wy, Tone.water3);
      _px(x + 1, wy, Tone.water3);
    }
  }
  if (f == 3 || f == 4) _px(f + 6, top + 1, Tone.cream);
}

/// Havuzda parıltının gezdiği yerler (ördeğin altına düşen atlanır).
const _glints = [(7, 8), (18, 10), (10, 6), (22, 8), (9, 10), (13, 11)];

void _pool(int dir, int f) {
  final (dx, dy) = kPoolDuck[dir]!;
  bool clear(int x, int y) => x + 2 < dx || x > dx + 4 || y < dy || y > dy + 4;
  final (ax, ay) = _glints[f];
  final (bx, by) = _glints[(f + 3) % 6];
  if (clear(ax, ay)) _px(ax, ay, Tone.water3, 3);
  if (clear(bx, by)) _px(bx, by, Tone.water1, 2);
  // Ördeğin iki yanında hafif çalkantı.
  final wide = f.isEven ? 1 : 2;
  _px(dx - wide, dy + 4, Tone.water3);
  _px(dx + 4 + wide, dy + 4, Tone.water3);
}

void _pinwheel(int dir, int f, List<Tone> tones) {
  if (dir == 1) {
    final (x, y0, h) = kPinwheelEdge;
    for (var y = 0; y < h; y++) {
      final tone = tones[(y ~/ 2 + 4 - f) % 4];
      _px(x + 1, y0 + y, tone);
      _px(x + 2, y0 + y, tone.darker());
    }
    return;
  }
  // Kanatlar yerinde durur, renkleri bir kol kayar: dönüyor görünür.
  final (ox, oy) = kPinwheelAt;
  final back = dir == 2;
  for (var y = 0; y < 9; y++) {
    for (var x = 0; x < 9; x++) {
      final arm = kPinwheelBlades[y].codeUnitAt(back ? 8 - x : x) - 0x30;
      if (arm < 0 || arm > 3) continue;
      final tone = tones[(arm + 4 - f) % 4];
      _px(ox + x, oy + y, back ? tone.darker() : tone);
    }
  }
}

const _sway = [0, -1, -1, 0, 1, 1];

void _fire(int level, int dir, int f, Tone edge) {
  final flame = flameOf(level, dir);
  if (flame == null) {
    // Ocağın arkasından yalnız bacadaki kor görünür.
    _px(12 + f % 2, 8, f.isEven ? Tone.glow0 : Tone.glow1);
    return;
  }
  final (:x, :base, :top, :tip) = flame;
  final sway = _sway[f];
  if (tip) {
    _px(x + sway, top - 1, f.isEven ? edge : Tone.glow0);
    if (f % 3 == 0) _px(x + sway, top - 2, edge);
  }
  // Yan diller ve oynayan öz.
  _px(f < 3 ? x - 3 : x + 3, base - 2 - f % 2, edge);
  _px(x - 1 + f % 2, base - 1, Tone.glow1);
  _px(x, base - 3, f.isOdd ? Tone.glow0 : Tone.glow1);
  // Kıvılcımlar; ocakta kemerin, sehpada çaydanlığın altında kalır.
  final ceiling = switch (level) { 3 => 10, 4 => 11, _ => 0 };
  void spark(int sx, int sy, Tone tone) {
    if (sy >= ceiling) _px(sx, sy, tone);
  }

  if (tip) {
    spark(x - 2 + f % 2, top - 1 - f, Tone.glow1);
    spark(x + 3 - f % 3, top + 2 - (f + 3) % 6, Tone.glow0);
  } else {
    spark(x - 4 - f % 2, base - f, Tone.glow1);
    spark(x + 4 + f % 2, base - (f + 3) % 6, Tone.glow0);
  }
}
