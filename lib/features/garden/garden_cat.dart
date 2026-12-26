import 'dart:math';

import 'garden_cat_art.dart';
import 'garden_lands.dart' show kLandBaseW;
import 'garden_world.dart';

enum CatState { walk, sit, sleep, inside, stretch, meow, roll }

/// Bahçe kedisinin davranışı (çizimden bağımsız, saniye ve birim cinsinden).
///
/// Dolaşır, oturup etrafa bakar, hediye bitkilerinin dibinde kıvrılıp uyur;
/// kışın ve gece kulübesine girer. Dokununca miyavlar (uyuyorsa önce
/// gerinir); kulübeye vurulunca çıkıp gerinir; üstüne eşya bırakılırsa
/// kenara zıplar.
class GardenCat {
  GardenCat(this.layout, {Random? rng}) : _rng = rng ?? Random() {
    final start = layout.wander[_rng.nextInt(layout.wander.length)];
    x = start.x.toDouble();
    y = start.y.toDouble();
    _sit(4);
  }

  GardenLayout layout;
  final Random _rng;
  late double x, y;
  bool faceLeft = false;
  CatState state = CatState.sit;
  double _t = 0, _dur = 0;
  Point<int>? _target;
  void Function()? _arrive;
  double _clock = 0;

  /// Yürünen toplam yol: yürüyüş karesi buna göre seçilir, pati kaymaz.
  double _walked = 0;

  /// Oturunca ne yapar: 0 sakin, 1 yalanır, 2 izleyiciye bakar, 3 sırtı dönük,
  /// 4 ekmek gibi kıvrılır.
  int _sitKind = 0;

  /// Son yürüyüş yönü (birim vektör).
  double _vx = 1, _vy = 0;

  /// Üstüne eşya bırakılınca kısa zıplama yayının durumu.
  double _hopT = -1;
  double _hopFromX = 0, _hopFromY = 0, _hopToX = 0, _hopToY = 0;
  static const _hopDur = 0.30;

  /// Zıplama anında dikey yükselme (çizimde gölge yerde kalır, kedi yükselir).
  double get hopOffset =>
      _hopT < 0 ? 0 : sin((_hopT / _hopDur).clamp(0.0, 1.0) * pi) * 6.0;

  /// 0 yandan, 1 arkadan (yukarı), 2 önden (aşağı).
  int get _facing {
    if (_vy.abs() < _vx.abs() * .9 || _vy.abs() < .55) return 0;
    return _vy < 0 ? 1 : 2;
  }

  /// Önden/arkadan pozlar aynalanmaz (ışık hep sol üstten).
  bool get flip {
    final p = pose.index;
    return faceLeft && p < CatPose.up0.index;
  }

  bool get visible => state != CatState.inside;
  bool get sleeping => state == CatState.sleep;

  /// Yerleşim sıfırdan değiştiğinde kediyi güvenli bir başlangıç noktasına alır.
  void relayout(GardenLayout l) {
    layout = l;
    final p = l.wander.first;
    x = p.x.toDouble();
    y = p.y.toDouble();
    _target = null;
    _arrive = null;
    _hopT = -1;
    _sit(2);
  }

  /// Eşyalar taşındığında kediyi ışınlamadan yeni yerleşime uyarlar.
  void updateLayout(GardenLayout l) {
    layout = l;
    if (state == CatState.inside && l.door == null) {
      final p = l.wander.first;
      x = p.x.toDouble();
      y = p.y.toDouble();
      _sit(2);
      return;
    }
    x = x.clamp(8.0, (l.w - 8).toDouble());
    y = y.clamp((l.ground + 8).toDouble(), (l.h - 6).toDouble());
  }

  /// Bir eşya kedinin üstüne bırakılırsa kedi kenara zıplar. Zıpladıysa true.
  bool hopAside(Rectangle<int> worldFootprint) {
    if (!visible) return false;
    final hit = x >= worldFootprint.left - 6 &&
        x <= worldFootprint.left + worldFootprint.width + 6 &&
        y >= worldFootprint.top - 4 &&
        y <= worldFootprint.top + worldFootprint.height + 4;
    if (!hit) return false;

    final cx = worldFootprint.left + worldFootprint.width / 2;
    final cy = worldFootprint.top + worldFootprint.height / 2;
    final rx = worldFootprint.width / 2 + 12;
    final ry = worldFootprint.height / 2 + 10;

    Point<int>? dest;
    const dirs = [
      (1.0, 0.0),
      (-1.0, 0.0),
      (0.0, 1.0),
      (0.0, -1.0),
      (0.8, 0.8),
      (-0.8, 0.8),
      (0.8, -0.8),
      (-0.8, -0.8),
    ];
    for (final scale in const [1.0, 1.5]) {
      for (final (dx, dy) in dirs) {
        final tx = (cx + dx * rx * scale).round();
        final ty = (cy + dy * ry * scale).round();
        if (layout.isWorldSpotFree(tx.toDouble(), ty.toDouble(), pad: 2)) {
          dest = Point(tx, ty);
          break;
        }
      }
      if (dest != null) break;
    }
    dest ??= _nearestWander();

    _hopFromX = x;
    _hopFromY = y;
    _hopToX = dest.x.toDouble();
    _hopToY = dest.y.toDouble();
    _hopT = 0;
    _target = null;
    _arrive = null;
    if ((_hopToX - x).abs() > .5) faceLeft = _hopToX < x;
    _set(CatState.sit, 3 + _rng.nextDouble() * 2);
    _sitKind = 2;
    return true;
  }

  Point<int> _nearestWander() {
    var best = layout.wander.first;
    var bestD = double.infinity;
    for (final p in layout.wander) {
      final d = pow(p.x - x, 2) + pow(p.y - y, 2).toDouble();
      if (d < bestD) {
        bestD = d;
        best = p;
      }
    }
    return best;
  }

  void update(double dt, {required bool cozy}) {
    _clock += dt;
    if (_hopT >= 0) {
      _hopT += dt;
      final f = (_hopT / _hopDur).clamp(0.0, 1.0);
      final e = 1 - pow(1 - f, 2);
      x = _hopFromX + (_hopToX - _hopFromX) * e;
      y = _hopFromY + (_hopToY - _hopFromY) * e;
      if (f >= 1) {
        x = _hopToX;
        y = _hopToY;
        _hopT = -1;
      }
      return;
    }
    _t += dt;
    switch (state) {
      case CatState.walk:
        final tg = _target!;
        final dx = tg.x - x, dy = tg.y - y;
        final dist = sqrt(dx * dx + dy * dy);
        // Yavaş kalkış, varınca yavaşlama; adım karesi yola bağlı, kaymaz.
        final speed = 9.0 * min(1.0, .35 + _t * 2.2) * min(1.0, .45 + dist / 6);
        _walked += min(dist, speed * dt);
        if (dist <= speed * dt) {
          x = tg.x.toDouble();
          y = tg.y.toDouble();
          final then = _arrive;
          _arrive = null;
          then == null ? _sit(2 + _rng.nextDouble() * 4) : then();
        } else {
          x += dx / dist * speed * dt;
          y += dy / dist * speed * dt;
          _vx = dx / dist;
          _vy = dy / dist;
          if (dx.abs() > .5) faceLeft = dx < 0;
        }
      case CatState.inside:
        if (_t >= _dur) _exitHouse();
      case _:
        if (_t >= _dur) _next(cozy);
    }
  }

  void _set(CatState s, double dur) {
    state = s;
    _t = 0;
    _dur = dur;
  }

  void _sit(double dur, {bool cozy = false}) {
    final away = state == CatState.walk && _facing == 1;
    _set(CatState.sit, dur);
    final r = _rng.nextDouble();
    _sitKind = away && r < .7
        ? 3
        : cozy && r < .35
            ? 4
            : r < .5
                ? 0
                : r < .75
                    ? 1
                    : 2;
  }

  bool _inForest(num wx, num wy) => layout.inForest(wx, wy - layout.ground);

  void _walk(Point<int> to,
      [void Function()? then, bool allowDetour = true, int around = 0]) {
    if (layout.inPond(to.x.toDouble(), to.y.toDouble())) return;
    // Satılmamış arazi ormandır: arazilere köyün kenarından girip çıkar.
    if (around < 2 && !_inForest(x, y)) {
      for (var k = 1; k < 16; k++) {
        if (!_inForest(x + (to.x - x) * k / 16, y + (to.y - y) * k / 16)) {
          continue;
        }
        const edge = kLandBaseW - 14;
        _target = Point(edge, x > edge ? y.round() : to.y);
        _arrive = () => _walk(to, then, allowDetour, around + 1);
        _set(CatState.walk, double.infinity);
        return;
      }
    }
    // Yol göletin içinden geçiyorsa önce göletin yanından dolaşır.
    if (allowDetour) {
      final p = layout.pond;
      final rx = layout.pondRx + 6, ry = layout.pondRy + 6;
      for (var k = 1; k < 16; k++) {
        final f = k / 16;
        if (layout.inPond(x + (to.x - x) * f, y + (to.y - y) * f)) {
          final left = (x + to.x) / 2 < p.x;
          final wx = (p.x + (left ? -rx : rx)).clamp(8, layout.w - 8);
          final wy = (p.y + 2).clamp(layout.ground + 8, layout.h - 6);
          final wp = layout.inPond(wx.toDouble(), wy.toDouble())
              ? Point(
                  p.x.clamp(8, layout.w - 8),
                  (p.y + (y < p.y ? -ry : ry))
                      .clamp(layout.ground + 8, layout.h - 6),
                )
              : Point(wx, wy);
          _target = wp;
          _arrive = () => _walk(to, then, false);
          _set(CatState.walk, double.infinity);
          return;
        }
      }
    }
    _target = to;
    _arrive = then;
    _set(CatState.walk, double.infinity);
  }

  /// Kediyi bir noktaya çağırır: oraya yürür, oturup sana bakar. Uyuyorsa
  /// ya da kulübedeyse gelmez.
  bool callTo(Point<int> to) {
    if (!visible || sleeping || state == CatState.stretch || _hopT >= 0) {
      return false;
    }
    if (layout.inPond(to.x.toDouble(), to.y.toDouble())) return false;
    if (_inForest(to.x, to.y)) return false;
    _walk(to, () {
      _set(CatState.sit, 4 + _rng.nextDouble() * 3);
      _sitKind = 2;
    });
    return true;
  }

  void _next(bool cozy) {
    final roll = _rng.nextDouble();
    final door = layout.door;
    final naps = [for (var i = 0; i < layout.gifts; i++) layout.napSpot(i)];
    if (cozy && door != null && roll < .3) {
      _walk(door, () {
        faceLeft = false;
        _set(CatState.inside, 25 + _rng.nextDouble() * 25);
      });
    } else if (naps.isNotEmpty && roll < .55) {
      _walk(naps[_rng.nextInt(naps.length)], () {
        faceLeft = false;
        _set(CatState.sleep, 14 + _rng.nextDouble() * 16);
      });
    } else if (roll < .7) {
      _sit(3 + _rng.nextDouble() * 4, cozy: cozy);
    } else {
      _walk(layout.wander[_rng.nextInt(layout.wander.length)]);
    }
  }

  void _exitHouse() {
    final d = layout.door ?? layout.wander.first;
    x = d.x.toDouble();
    y = (d.y + 3).clamp(layout.ground + 8, layout.h - 6).toDouble();
    faceLeft = _rng.nextBool();
    _set(CatState.stretch, 1.8);
  }

  /// Kediye dokunuldu mu? ([px], [py] birim.) Alan kediden geniştir:
  /// kedi küçük olsa da parmakla kolay yakalansın.
  bool hits(double px, double py) =>
      visible &&
      px >= x - 11 &&
      px <= x + 11 &&
      py >= y - (sleeping ? 15 : 18) &&
      py <= y + 5;

  /// Dokunuş: uyuyorsa gerinir; otururken bazen sırtüstü yuvarlanıp
  /// kıvrılır ([CatState.roll]); değilse miyavlar.
  void tap() {
    if (!visible) return;
    if (sleeping) {
      _set(CatState.stretch, 1.8);
    } else if (state == CatState.sit && _rng.nextDouble() < .35) {
      _set(CatState.roll, 1.9);
    } else {
      _target = null;
      _arrive = null;
      _set(CatState.meow, 1.1);
    }
  }

  /// Kulübeye vuruldu: içerideyse çıkıp gerinir. Çıktıysa true.
  bool knock() {
    if (state != CatState.inside) return false;
    _exitHouse();
    return true;
  }

  CatPose get pose {
    if (_hopT >= 0) return CatPose.walk2;
    switch (state) {
      case CatState.walk:
        final first = switch (_facing) {
          1 => CatPose.up0,
          2 => CatPose.down0,
          _ => CatPose.walk0,
        };
        return CatPose.values[
            first.index + (_walked / kCatStride).floor() % kCatWalkFrames];
      case CatState.roll:
        return (_t * 3.2).floor().isEven ? CatPose.roll0 : CatPose.roll1;
      case CatState.sleep:
        return (_clock / 1.4).floor().isEven ? CatPose.sleep0 : CatPose.sleep1;
      case CatState.stretch:
        return _t > .35 && _t < 1.45 ? CatPose.stretch1 : CatPose.stretch0;
      case CatState.meow:
        return _t < .75 ? CatPose.meow : CatPose.sit;
      case CatState.sit || CatState.inside:
        final k = _clock % 4.2;
        final blink = k < .15;
        if (_sitKind == 1 && _t > .6 && _t < _dur - .6) {
          return (_clock * 3.2).floor().isEven
              ? CatPose.groom0
              : CatPose.groom1;
        }
        if (_sitKind == 2) {
          return blink ? CatPose.sitLookBlink : CatPose.sitLook;
        }
        if (_sitKind == 3) {
          return k > 2.2 && k < 2.7 ? CatPose.sitBackTail : CatPose.sitBack;
        }
        if (_sitKind == 4) {
          return k % 2.1 < .9 ? CatPose.loafBlink : CatPose.loaf;
        }
        if (blink) return CatPose.sitBlink;
        if (k > 2.2 && k < 2.7) return CatPose.sitTail;
        return CatPose.sit;
    }
  }
}
