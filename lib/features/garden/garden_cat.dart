import 'dart:math';

import 'garden_cat_art.dart';
import 'garden_world.dart';

enum CatState { walk, sit, sleep, inside, stretch, meow }

/// Bahçe kedisinin davranışı (çizimden bağımsız, saniye ve birim cinsinden).
///
/// Dolaşır, oturup etrafa bakar, hediye bitkilerinin dibinde kıvrılıp uyur;
/// kışın ve gece kulübesine girer. Dokununca miyavlar (uyuyorsa önce
/// gerinir); kulübeye vurulunca çıkıp popo yukarıda gerinir.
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

  /// Oturunca ne yapar: 0 sakin (göz kırpar, kuyruk sallar), 1 yalanır,
  /// 2 izleyiciye bakar.
  int _sitKind = 0;

  bool get visible => state != CatState.inside;
  bool get sleeping => state == CatState.sleep;

  /// Kedi yerleşim değişince (ekran döndü, hediye eklendi) en yakın güvenli
  /// noktaya taşınır.
  void relayout(GardenLayout l) {
    layout = l;
    final p = l.wander.first;
    x = p.x.toDouble();
    y = p.y.toDouble();
    _target = null;
    _sit(2);
  }

  void update(double dt, {required bool cozy}) {
    _clock += dt;
    _t += dt;
    switch (state) {
      case CatState.walk:
        final tg = _target!;
        final dx = tg.x - x, dy = tg.y - y;
        final dist = sqrt(dx * dx + dy * dy);
        const speed = 11.0;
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

  void _sit(double dur) {
    _set(CatState.sit, dur);
    final r = _rng.nextDouble();
    _sitKind = r < .5
        ? 0
        : r < .75
            ? 1
            : 2;
  }

  void _walk(Point<int> to, [void Function()? then]) {
    _target = to;
    _arrive = then;
    _set(CatState.walk, double.infinity);
  }

  void _next(bool cozy) {
    final roll = _rng.nextDouble();
    final naps = [for (var i = 0; i < layout.gifts; i++) layout.napSpot(i)];
    if (cozy && roll < .3) {
      _walk(layout.door, () {
        faceLeft = false;
        _set(CatState.inside, 25 + _rng.nextDouble() * 25);
      });
    } else if (naps.isNotEmpty && roll < .55) {
      _walk(naps[_rng.nextInt(naps.length)], () {
        faceLeft = false;
        _set(CatState.sleep, 14 + _rng.nextDouble() * 16);
      });
    } else if (roll < .7) {
      _sit(3 + _rng.nextDouble() * 4);
    } else {
      _walk(layout.wander[_rng.nextInt(layout.wander.length)]);
    }
  }

  void _exitHouse() {
    final d = layout.door;
    x = d.x.toDouble();
    y = d.y.toDouble() + 3;
    faceLeft = _rng.nextBool();
    _set(CatState.stretch, 1.8);
  }

  /// Kediye dokunuldu mu? ([px], [py] birim.)
  bool hits(double px, double py) =>
      visible &&
      px >= x - 12 &&
      px <= x + 12 &&
      py >= y - (sleeping ? 12 : 20) &&
      py <= y + 3;

  /// Dokunuş: uyuyorsa gerinir, değilse miyavlar (ses her durumda çalar).
  void tap() {
    if (!visible) return;
    if (sleeping) {
      _set(CatState.stretch, 1.8);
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
    switch (state) {
      case CatState.walk:
        return CatPose.values[CatPose.walk0.index +
            (_walked / kCatStride).floor() % kCatWalkFrames];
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
        if (blink) return CatPose.sitBlink;
        if (k > 2.2 && k < 2.7) return CatPose.sitTail;
        return CatPose.sit;
    }
  }
}
