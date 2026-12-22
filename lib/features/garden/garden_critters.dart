// Aşk Bahçesi'nin yeni canlıları: gölette bir ördek çifti (kışın buzda
// kayarlar), çalıların arasında sekerek dolaşan bir tavşan, ağaçlar arasında
// koşturan bir sincap, ilkbahar-yaz gündüzü kelebekler ve yaz gecesi ateş
// böcekleri. Yalnız davranış: birim ve saniye cinsinden, çizimden bağımsız.
// Görseller: garden_critters_water.dart ve garden_critters_land.dart.

import 'dart:math';

import 'garden_world.dart';
import 'garden_lands.dart';

enum CritterKind {
  duck,
  bunny,
  squirrel,
  butterfly,
  firefly,
  duckling,
  hedgehog,
  frog,
  koi,
}

/// Bir canlı. [x],[y] dünya koordinatında ayak noktası; [alt] yerden
/// yükseklik (zıplama, uçuş).
class GardenCritter {
  GardenCritter(this.kind, this.x, this.y,
      {this.drake = false, this.variant = 0});

  final CritterKind kind;
  double x, y, tx = 0, ty = 0, timer = 0, phase = 0, alt = 0, speed = 0;
  bool faceLeft = false;

  /// Ördek çiftinde erkek (yeşil başlı) olan.
  final bool drake;

  /// Kelebek rengi.
  final int variant;

  /// Çizilecek kare (türün sprite karesi).
  int frame = 0;

  /// 0 durur, 1 gider (yüzer, seker, koşar, uçar), 2 özel hareket (dalma,
  /// kemirme, çiçekte dinlenme), 3 kayma (ördek, buzda).
  int state = 0;

  /// Tavşanın kaçıyor olması (daha hızlı ve uzun sıçrar).
  bool fleeing = false;

  /// Kirpinin dikenlerinde elma taşıması.
  bool carry = false;

  /// Kurbağanın oturduğu nilüfer yaprağı.
  int spot = 0;

  /// Kurbağanın zıpladığı hedef yaprak.
  int target = 0;
  double _hopT = 0;
}

/// Bahçenin yeni canlıları. [onSound] ses ister; [onHearts] iki ördek
/// birbirine sokulunca kalp çıkarır.
class GardenCritters {
  GardenCritters(this.rng, this.onSound, {this.onHearts, this.onRipple});

  final Random rng;
  final void Function(String name, double x, double y, double gain) onSound;
  final void Function(double x, double y)? onHearts;

  /// Suda halka (balık dalınca, kurbağa yaprağa konunca).
  final void Function(double x, double y)? onRipple;

  /// Nilüfer yaprakları: x, y (dünya, yaprağın ortası), varyant. Kışın göl
  /// buz tutar, yapraklar çizilmez.
  final pads = <(double, double, int)>[];

  /// İlkbahar ve yazda yapraklarda oturan kurbağa.
  final frogs = <GardenCritter>[];

  /// Kış dışında suyun altında süzülen koi balıkları.
  final koi = <GardenCritter>[];

  GardenLayout? _l;
  final ducks = <GardenCritter>[];
  final ground = <GardenCritter>[]; // tavşan ve sincap
  final flyers = <GardenCritter>[]; // kelebekler ve ateş böcekleri

  /// Anne ördeğin ardında sıra olan yavrular (ilkbahar ve yaz).
  final ducklings = <GardenCritter>[];
  double _peepCd = 6;
  List<Point<int>> _trees = const [], _flowers = const [];
  bool _winter = false;
  GardenSeason _season = GardenSeason.spring;

  /// Yağmur şiddeti (0..1); yağarken kelebekler saklanır.
  double rain = 0;

  static const _fruitKinds = {'fruitTree', 'cherry', 'oak'};
  List<Point<int>> _fruit = const [];

  static const _treeKinds = {
    'oak',
    'birch',
    'fruitTree',
    'hiveTree',
    'bigPine',
    'smallPine',
    'cherry',
  };
  static const _flowerKinds = {
    'flowers',
    'flowerBed',
    'roseBush',
    'sunflowers',
    'lavender',
    'tulipBed',
    'heartFlowerBed',
    'bush',
  };

  /// Yeni yerleşim: canlıları baştan yerleştirir.
  void relayout(GardenLayout l) {
    _l = l;
    _spots(l);
    ducks
      ..clear()
      ..add(_pondDuck(l, drake: true))
      ..add(_pondDuck(l, drake: false));
    ground.clear();
    final w = l.wander;
    if (w.isNotEmpty) {
      final p = w[rng.nextInt(w.length)];
      ground.add(
          GardenCritter(CritterKind.bunny, p.x.toDouble(), p.y.toDouble())
            ..timer = 1 + rng.nextDouble() * 2);
    }
    final trees = _trees.isNotEmpty ? _trees : w;
    if (trees.isNotEmpty) {
      final p = trees[rng.nextInt(trees.length)];
      ground.add(GardenCritter(CritterKind.squirrel, p.x + 5.0, p.y.toDouble())
        ..timer = 2 + rng.nextDouble() * 2);
    }
    flyers.clear();
    ducklings.clear();
    frogs.clear();
    koi.clear();
    _padsFor(l);
  }

  void _padsFor(GardenLayout l) {
    pads.clear();
    const spots = [(-.52, -.18), (.46, .3), (.12, -.5)];
    for (var i = 0; i < spots.length; i++) {
      pads.add((
        l.pond.x + spots[i].$1 * l.pondRx,
        l.pond.y + spots[i].$2 * l.pondRy + 2,
        i % 3,
      ));
    }
  }

  /// Eşyalar taşınınca canlıları sıfırlamadan yeni yerleşime geçer.
  void updateLayout(GardenLayout l) {
    if (_l == null) return relayout(l);
    _l = l;
    _spots(l);
    _padsFor(l);
    // Gölet taşındı ya da küçüldüyse sudakiler de yeni suya geçer.
    for (final f in frogs) {
      if (f.state == 4) continue;
      final p = pads[f.spot.clamp(0, pads.length - 1)];
      f
        ..x = p.$1
        ..y = p.$2;
    }
    for (final c in [...ducks, ...ducklings, ...koi]) {
      if (l.inWater(c.x, c.y)) continue;
      final p = _pondPoint(l, .4);
      c
        ..x = p.x
        ..y = p.y
        ..tx = p.x
        ..ty = p.y;
    }
  }

  void _spots(GardenLayout l) {
    _trees = [
      for (final it in l.items)
        if (_treeKinds.contains(it.kind)) Point(it.x, l.worldY(it.y) + 2),
    ];
    _fruit = [
      for (final it in l.items)
        if (_fruitKinds.contains(it.kind)) Point(it.x, l.worldY(it.y) + 3),
    ];
    // Mevsiminde açan çiçekler (arıların da gittiği yerler); yoksa çiçekli
    // eşyalar.
    final bloom = l.beeFlowers(_season);
    _flowers = bloom.isNotEmpty
        ? [for (final p in bloom) Point(p.x, p.y - 4)]
        : [
            for (final it in l.items)
              if (_flowerKinds.contains(it.kind))
                Point(it.x, l.worldY(it.y) - it.spec.h ~/ 2),
          ];
  }

  Point<double> _pondPoint(GardenLayout l, [double k = .62]) {
    final a = rng.nextDouble() * pi * 2, r = sqrt(rng.nextDouble()) * k;
    return Point(
        l.pond.x + cos(a) * l.pondRx * r, l.pond.y + sin(a) * l.pondRy * r + 2);
  }

  GardenCritter _pondDuck(GardenLayout l, {required bool drake}) {
    final p = _pondPoint(l, .4);
    return GardenCritter(CritterKind.duck, p.x, p.y, drake: drake)
      ..timer = rng.nextDouble() * 3
      ..faceLeft = rng.nextBool();
  }

  void update(double dt, GardenTime t, double catX, double catY,
      {bool catVisible = true}) {
    final l = _l;
    if (l == null) return;
    _winter = t.winter;
    if (t.season != _season) {
      _season = t.season;
      _spots(l);
    }
    for (final d in ducks) {
      _duck(d, dt, l);
    }
    _couple(dt);
    _seasonYoung(t, l);
    _ducklings(dt, l, t);
    _seasonPond(t, l);
    for (final f in frogs) {
      _frog(f, dt, l, t);
    }
    for (final k in koi) {
      _koi(k, dt, l, t);
    }
    for (final c in ground) {
      if (c.kind == CritterKind.hedgehog) {
        final near = catVisible &&
            (c.x - catX).abs() < 22 &&
            (c.y - catY).abs() < 12 &&
            c.state != 3;
        if (near) _curl(c);
        _hedgehog(c, dt, l);
        continue;
      }
      final near = catVisible &&
          (c.x - catX).abs() < 26 &&
          (c.y - catY).abs() < 16 &&
          !(c.fleeing || (c.kind == CritterKind.squirrel && c.state == 1));
      if (c.kind == CritterKind.bunny) {
        if (near) _flee(c, l, catX, catY);
        _bunny(c, dt, l, t);
      } else {
        if (near) _scurry(c, l, catX);
        _squirrel(c, dt, l);
      }
    }
    _seasonFlyers(t, l);
    for (final f in flyers) {
      f.kind == CritterKind.butterfly
          ? _butterfly(f, dt, l)
          : _firefly(f, dt, l);
    }
  }

  // ── Ördekler ──

  void _duck(GardenCritter d, double dt, GardenLayout l) {
    d.phase += dt;
    switch (d.state) {
      case 0:
        d.frame = _winter ? 3 : ((d.phase * 1.2).floor() % 2);
        d.timer -= dt;
        if (d.timer > 0) return;
        final roll = rng.nextDouble();
        if (!_winter && roll < .22) {
          d.state = 2;
          d.timer = 1.4 + rng.nextDouble();
          onSound('water_plop', d.x, d.y, .5);
          return;
        }
        final mate = ducks.firstWhere((o) => o != d, orElse: () => d);
        Point<double> p;
        if (!d.drake && mate != d && rng.nextDouble() < .7) {
          // Dişi çoğunlukla eşinin yanına yüzer.
          p = Point(mate.x + (rng.nextBool() ? 7 : -7), mate.y + 1);
          if (!l.inWater(p.x, p.y)) p = _pondPoint(l);
        } else {
          p = _pondPoint(l);
        }
        d.tx = p.x;
        d.ty = p.y;
        if (_winter && roll > .7) {
          d.state = 3; // buzda kayma
          d.speed = 15;
          onSound('ice_tap', d.x, d.y, .35);
        } else {
          d.state = 1;
          d.speed = _winter ? 5 : 4;
        }
      case 1 || 3:
        if (d.state == 1) {
          d.frame = _winter
              ? 3 + (d.phase * 5).floor() % 2
              : (d.phase * 2.5).floor() % 2;
        } else {
          d.frame = 5;
        }
        if (_moveTo(d, dt)) {
          d.state = 0;
          d.timer = 2 + rng.nextDouble() * 5;
        }
      default:
        d.frame = 2;
        d.timer -= dt;
        if (d.timer <= 0) {
          d.state = 0;
          d.timer = 1 + rng.nextDouble() * 3;
        }
    }
  }

  double _heartCd = 4;

  void _couple(double dt) {
    if (ducks.length < 2) return;
    _heartCd -= dt;
    final a = ducks[0], b = ducks[1];
    if (_heartCd > 0 || a.state != 0 || b.state != 0) return;
    if ((a.x - b.x).abs() < 14 && (a.y - b.y).abs() < 6) {
      // Yan yana durunca birbirine döner ve kalp çıkar.
      a.faceLeft = a.x > b.x;
      b.faceLeft = b.x > a.x;
      onHearts?.call((a.x + b.x) / 2, min(a.y, b.y) - 10);
      onSound('duck_quack', a.x, a.y, .45);
      _heartCd = 14 + rng.nextDouble() * 10;
    }
  }

  // ── Ördek yavruları ──

  /// Mevsime göre yavru sayısı ve kirpinin olup olmadığı.
  void _seasonYoung(GardenTime t, GardenLayout l) {
    final want = switch (t.season) {
      GardenSeason.spring => 3,
      GardenSeason.summer => 2,
      _ => 0,
    };
    if (ducklings.length > want) ducklings.removeRange(want, ducklings.length);
    final hen = _hen;
    while (ducklings.length < want && hen != null) {
      // Annesinin ardında; orası su değilse annenin yanında doğar.
      var x = hen.x - 5.0 * (ducklings.length + 1);
      if (!l.inWater(x, hen.y)) x = hen.x;
      ducklings.add(GardenCritter(CritterKind.duckling, x, hen.y)
        ..phase = rng.nextDouble() * 3);
    }
    final hog = t.season == GardenSeason.autumn ||
        (t.season == GardenSeason.summer && t.dark);
    final has = ground.any((c) => c.kind == CritterKind.hedgehog);
    if (hog && !has) {
      final pts = _fruit.isNotEmpty ? _fruit : l.wander;
      if (pts.isNotEmpty) {
        final p = pts[rng.nextInt(pts.length)];
        ground.add(
            GardenCritter(CritterKind.hedgehog, p.x + 8.0, p.y.toDouble())
              ..timer = 1 + rng.nextDouble() * 2);
      }
    } else if (!hog && has) {
      ground.removeWhere((c) => c.kind == CritterKind.hedgehog);
    }
  }

  GardenCritter? get _hen {
    for (final d in ducks) {
      if (!d.drake) return d;
    }
    return null;
  }

  /// Yavrular sırayla bir öncekinin (ilki annenin) ardından yüzer.
  void _ducklings(double dt, GardenLayout l, GardenTime t) {
    final hen = _hen;
    if (hen == null) return;
    var lead = hen;
    for (final c in ducklings) {
      c.phase += dt;
      c.alt = max(0, c.alt - dt * 12);
      final back = lead.faceLeft ? 5.0 : -5.0;
      var tx = lead.x + back, ty = lead.y + (c.phase % 4 < 2 ? .5 : -.5);
      if (!l.inWater(tx, ty)) {
        tx = lead.x;
        ty = lead.y;
      }
      final dx = tx - c.x, dy = ty - c.y;
      final d = sqrt(dx * dx + dy * dy);
      if (d > .8) {
        c
          ..speed = min(16.0, 3 + d * 1.6)
          ..tx = tx
          ..ty = ty;
        _moveTo(c, dt);
        c.frame = (c.phase * 3.2).floor() % 2;
      } else {
        c
          ..faceLeft = lead.faceLeft
          ..frame = (c.phase * 1.2).floor() % 2;
      }
      lead = c;
    }
    if (ducklings.isEmpty || t.dark) return;
    _peepCd -= dt;
    if (_peepCd <= 0) {
      _peepCd = 7 + rng.nextDouble() * 9;
      final c = ducklings[rng.nextInt(ducklings.length)];
      onSound('duckling_peep', c.x, c.y, .5);
    }
  }

  // ── Gölet: kurbağa ve koi ──

  void _seasonPond(GardenTime t, GardenLayout l) {
    final wantFrog = !t.winter &&
            (t.season == GardenSeason.spring ||
                t.season == GardenSeason.summer) &&
            pads.isNotEmpty
        ? 1
        : 0;
    if (frogs.length > wantFrog) frogs.clear();
    if (frogs.length < wantFrog) {
      final i = rng.nextInt(pads.length);
      frogs.add(GardenCritter(CritterKind.frog, pads[i].$1, pads[i].$2)
        ..spot = i
        ..timer = 2 + rng.nextDouble() * 3);
    }
    final wantKoi = t.winter ? 0 : 2;
    if (koi.length > wantKoi) koi.clear();
    while (koi.length < wantKoi) {
      final p = _pondPoint(l, .5);
      koi.add(GardenCritter(CritterKind.koi, p.x, p.y, variant: koi.length)
        ..tx = p.x
        ..ty = p.y
        ..timer = 12 + rng.nextDouble() * 20
        ..speed = 5);
    }
  }

  /// Kurbağa: 0 oturur (göz kırpar), 1 vıraklar, 2 sinek yakalar, 3 çömelir,
  /// 4 havada (yapraktan yaprağa).
  void _frog(GardenCritter f, double dt, GardenLayout l, GardenTime t) {
    f.phase += dt;
    switch (f.state) {
      case 1:
        f.frame = (f.phase * 6).floor().isEven ? 1 : 0;
        if (f.phase > .7) _frogSit(f, 1.5);
      case 2:
        f.frame = f.phase < .3 ? 5 : 0;
        if (f.phase > .45) _frogSit(f, 2);
      case 3:
        f.frame = 3;
        if (f.phase > .28) {
          f
            ..state = 4
            ..phase = 0;
        }
      case 4:
        const dur = .55;
        final k = min(1.0, f.phase / dur);
        final from = pads[f.spot], to = pads[f.target];
        f
          ..x = from.$1 + (to.$1 - from.$1) * k
          ..y = from.$2 + (to.$2 - from.$2) * k
          ..alt = sin(pi * k) * 9
          ..frame = 4
          ..faceLeft = to.$1 < from.$1;
        if (k >= 1) {
          f
            ..spot = f.target
            ..alt = 0;
          onRipple?.call(f.x, f.y);
          onSound('water_plop', f.x, f.y, .35);
          _frogSit(f, 2 + rng.nextDouble() * 3);
        }
      default:
        // Ara sıra göz kırpar.
        f.frame = (f.phase % 3.3) < .14 ? 2 : 0;
        f.timer -= dt;
        if (f.timer > 0) return;
        final roll = rng.nextDouble();
        // Akşam ve gece daha çok vıraklar.
        final croak = t.dark ? .6 : .3;
        if (roll < croak) {
          f
            ..state = 1
            ..phase = 0;
          onSound('frog_croak', f.x, f.y, t.dark ? .55 : .4);
        } else if (roll < croak + .25 && !t.dark) {
          f
            ..state = 2
            ..phase = 0;
        } else {
          _frogJump(f);
        }
    }
  }

  void _frogSit(GardenCritter f, double wait) {
    f
      ..state = 0
      ..phase = 0
      ..frame = 0
      ..timer = wait + rng.nextDouble() * 3;
  }

  void _frogJump(GardenCritter f) {
    if (pads.length < 2) return _frogSit(f, 3);
    var to = rng.nextInt(pads.length - 1);
    if (to >= f.spot) to++;
    f
      ..target = to
      ..state = 3
      ..phase = 0;
  }

  /// Koi: 0 su altında süzülür, 2 sudan sıçrar, 3 suya düşüş halkası.
  void _koi(GardenCritter k, double dt, GardenLayout l, GardenTime t) {
    k.phase += dt;
    switch (k.state) {
      case 2:
        const dur = .7;
        final a = min(1.0, k.phase / dur);
        k
          ..alt = sin(pi * a) * 10
          ..x += (k.faceLeft ? -9 : 9) * dt
          ..frame = 2;
        if (a >= 1) {
          k
            ..alt = 0
            ..state = 3
            ..phase = 0
            ..frame = 3;
          onRipple?.call(k.x, k.y);
          onSound('fish_splash', k.x, k.y, .5);
        }
      case 3:
        k.frame = 3;
        if (k.phase > .35) {
          final p = _pondPoint(l, .5);
          k
            ..state = 0
            ..timer = 15 + rng.nextDouble() * 30
            ..tx = p.x
            ..ty = p.y
            ..speed = 5;
        }
      default:
        k.frame = (k.phase * (k.speed > 8 ? 7 : 3)).floor() % 2;
        if (_moveTo(k, dt)) {
          final p = _pondPoint(l, .5);
          k
            ..tx = p.x
            ..ty = p.y
            ..speed = 4 + rng.nextDouble() * 3;
        }
        k.timer -= dt;
        if (k.timer > 0) return;
        // Gündüz ara sıra sudan sıçrar (sıçrayışın sonu da gölde kalsın).
        if (!t.dark && l.inWater(k.x + (k.faceLeft ? -7 : 7), k.y)) {
          k
            ..state = 2
            ..phase = 0;
        } else {
          k.timer = 5;
        }
    }
  }

  // ── Kirpi ──

  void _curl(GardenCritter c) {
    c
      ..state = 3
      ..frame = 3
      ..timer = 3 + rng.nextDouble() * 2;
  }

  void _hedgehog(GardenCritter c, double dt, GardenLayout l) {
    c.phase += dt;
    switch (c.state) {
      case 1:
        // Tıpış tıpış yürür; elma taşıyorsa dikenlerinde.
        final step = (c.phase * 3.4).floor() % 2;
        c.frame = c.carry ? 4 : step;
        c.alt = c.carry && step == 1 ? 1 : 0;
        if (_moveTo(c, dt)) {
          c.alt = 0;
          final atFruit = _fruit
              .any((p) => (p.x - c.x).abs() < 14 && (p.y - c.y).abs() < 8);
          if (atFruit || c.carry) {
            // Ağaç dibinde düşen meyveyi yer ya da taşıdığını bırakır.
            c
              ..state = 2
              ..frame = 5
              ..timer = 2 + rng.nextDouble() * 2;
          } else {
            c
              ..state = 0
              ..frame = 2
              ..timer = 1.5 + rng.nextDouble() * 2;
            if (rng.nextDouble() < .4) {
              onSound('hedgehog_sniff', c.x, c.y, .45);
            }
          }
        }
      case 2:
        c.frame = (c.phase * 2).floor() % 3 == 0 ? 2 : 5;
        c.timer -= dt;
        if (c.timer <= 0) {
          // Sonbaharda ağaçtan bazen bir elma alıp götürür.
          c.carry = !c.carry && _season == GardenSeason.autumn
              ? rng.nextDouble() < .55
              : false;
          c
            ..state = 0
            ..timer = .6;
        }
      case 3:
        c.frame = 3;
        c.timer -= dt;
        if (c.timer <= 0) {
          c
            ..state = 0
            ..frame = 2
            ..timer = 1;
          onSound('hedgehog_sniff', c.x, c.y, .4);
        }
      default:
        // Burnunu kaldırıp koklar (burun seğirmesi: 2↔0).
        c.frame = (c.phase * 5).floor() % 4 == 0 ? 0 : 2;
        c.timer -= dt;
        if (c.timer > 0) return;
        final pts = !c.carry && _fruit.isNotEmpty && rng.nextDouble() < .5
            ? _fruit
            : l.wander;
        final p = _nearSpot(pts, c.x, c.y, 80);
        if (p == null) return;
        c
          ..tx = p.x + (rng.nextBool() ? 7.0 : -7.0)
          ..ty = p.y.toDouble()
          ..speed = 5.5
          ..state = 1;
    }
  }

  // ── Tavşan ──

  void _bunny(GardenCritter c, double dt, GardenLayout l, GardenTime t) {
    c.phase += dt;
    if (c.state == 0) {
      c.alt = 0;
      c.timer -= dt;
      if (c.frame == 1 && c.phase > .35) c.frame = 0; // kulak seğirmesi
      if (c.frame == 0 && rng.nextDouble() < dt * .4) {
        c.frame = 1;
        c.phase = 0;
      }
      if (c.timer > 0) return;
      final roll = rng.nextDouble();
      if (roll < .3) {
        c.frame = 4; // ot kemirme
        c.timer = 1.5 + rng.nextDouble() * 2;
        return;
      }
      if (roll < .4) {
        c.frame = 5;
        c.timer = .8 + rng.nextDouble();
        return;
      }
      final p = _nearSpot(l.wander, c.x, c.y, 60);
      if (p == null) {
        c.timer = 2;
        return;
      }
      c.tx = p.x.toDouble();
      c.ty = p.y.toDouble();
      c.state = 1;
      c._hopT = 0;
      return;
    }
    // Sıçrayış: kısa çömelme, sonra havada ilerleme.
    final dur = c.fleeing ? .3 : .42, len = c.fleeing ? 11.0 : 7.0;
    c._hopT += dt;
    final u = (c._hopT / dur).clamp(0.0, 1.0);
    if (u < .3) {
      c.frame = 2;
      c.alt = 0;
    } else {
      c.frame = 3;
      final v = (u - .3) / .7;
      c.alt = sin(v * pi) * (c.fleeing ? 5 : 3.5);
      c.speed = len / (dur * .7);
      final arrived = _moveTo(c, dt);
      if (arrived) {
        c.state = 0;
        c.alt = 0;
        c.frame = c.fleeing ? 5 : 0;
        c.fleeing = false;
        c.timer = 1.5 + rng.nextDouble() * (t.dark ? 6 : 4);
        return;
      }
    }
    if (u >= 1) c._hopT = 0;
  }

  void _flee(GardenCritter c, GardenLayout l, double fromX, double fromY) {
    // Yakındaki noktalardan kediden en uzak olanı (biraz rastgele).
    Point<int>? best;
    var bestD = -1.0;
    for (final p in l.wander) {
      final near = (p.x - c.x).abs() + (p.y - c.y).abs();
      if (near < 20 || near > 110) continue;
      final d =
          (p.x - fromX).abs() + (p.y - fromY).abs() + rng.nextDouble() * 20;
      if (d > bestD) {
        bestD = d;
        best = p;
      }
    }
    if (best == null) return;
    c
      ..tx = best.x.toDouble()
      ..ty = best.y.toDouble()
      ..state = 1
      ..fleeing = true
      .._hopT = 0;
    onSound('bunny_hop', c.x, c.y, .7);
  }

  // ── Sincap ──

  void _squirrel(GardenCritter c, double dt, GardenLayout l) {
    c.phase += dt;
    if (c.state == 1) {
      c.frame = 2 + (c.phase * 10).floor() % 2;
      if (_moveTo(c, dt)) {
        c.state = 0;
        c.frame = 4;
        c.timer = .6 + rng.nextDouble();
      }
      return;
    }
    if (c.state == 2) {
      // Kemirme: iki kare arasında tıkır tıkır.
      c.frame = (c.phase * 4).floor() % 2;
    }
    c.timer -= dt;
    if (c.timer > 0) return;
    final roll = rng.nextDouble();
    if (roll < .35) {
      c.state = 2;
      c.timer = 2 + rng.nextDouble() * 2;
      if (rng.nextDouble() < .3) onSound('squirrel_chitter', c.x, c.y, .35);
    } else if (roll < .5) {
      c.state = 0;
      c.frame = 5; // fındık gömme
      c.timer = 1.4;
    } else if (roll < .62) {
      c.state = 0;
      c.frame = 4;
      c.timer = 1;
    } else {
      final pts = _trees.isNotEmpty ? _trees : l.wander;
      final p = _nearSpot(pts, c.x, c.y, 160);
      if (p == null) {
        c.timer = 2;
        return;
      }
      _runTo(c, p.x + (rng.nextBool() ? 6.0 : -6.0), p.y.toDouble());
    }
  }

  void _scurry(GardenCritter c, GardenLayout l, double fromX) {
    final pts = _trees.isNotEmpty ? _trees : l.wander;
    if (pts.isEmpty) return;
    Point<int> best = pts.first;
    for (final p in pts) {
      if ((p.x - fromX).abs() > (best.x - fromX).abs()) best = p;
    }
    _runTo(c, best.x + 6.0, best.y.toDouble());
    onSound('squirrel_chitter', c.x, c.y, .6);
  }

  void _runTo(GardenCritter c, double x, double y) {
    c
      ..tx = x
      ..ty = y
      ..state = 1
      ..speed = 30;
  }

  // ── Kelebek, ateş böceği ──

  void _seasonFlyers(GardenTime t, GardenLayout l) {
    final wantB = t.winter || t.dark || rain > .05
        ? 0
        : switch (t.season) {
            GardenSeason.summer => 5,
            GardenSeason.spring => 4,
            _ => 2,
          };
    final wantF = t.winter || !t.dark
        ? 0
        : switch (t.season) {
            GardenSeason.summer => 8,
            GardenSeason.spring => 4,
            _ => 3,
          };
    _fit(CritterKind.butterfly, wantB, l);
    _fit(CritterKind.firefly, wantF, l);
  }

  /// [kind] türünden tam [want] tane uçan canlı bırakır (fazlası gider,
  /// eksiği çiçeklere ya da çayıra doğar).
  void _fit(CritterKind kind, int want, GardenLayout l) {
    var have = 0;
    flyers.removeWhere((f) => f.kind == kind && ++have > want);
    final w = l.wander;
    if (w.isEmpty) return;
    for (var i = have; i < want; i++) {
      if (kind == CritterKind.butterfly) {
        final p = _flowers.isNotEmpty
            ? _flowers[rng.nextInt(_flowers.length)]
            : w[rng.nextInt(w.length)];
        flyers.add(
            GardenCritter(kind, p.x.toDouble(), p.y.toDouble(), variant: i % 3)
              ..alt = 8
              ..phase = rng.nextDouble() * 6);
      } else {
        final p = w[rng.nextInt(w.length)];
        flyers.add(GardenCritter(kind, p.x.toDouble(), p.y.toDouble())
          ..alt = 6 + rng.nextDouble() * 10
          ..phase = rng.nextDouble() * 6);
      }
    }
  }

  void _butterfly(GardenCritter b, double dt, GardenLayout l) {
    b.phase += dt;
    if (b.state == 2) {
      // Çiçekte dinlenir; kanatlar ağır ağır açılıp kapanır.
      b.frame = (b.phase * .8).floor() % 2;
      b.timer -= dt;
      if (b.timer <= 0) b.state = 0;
      return;
    }
    b.frame = (b.phase * 9).floor() % 2;
    if (b.state == 0) {
      // Kelebekler doğudaki açık çayırlara da uğrasın.
      final pts =
          _flowers.isNotEmpty && (l.w <= kLandBaseW || rng.nextInt(4) != 0)
              ? _flowers
              : l.wander;
      if (pts.isEmpty) return;
      final p = pts[rng.nextInt(pts.length)];
      b
        ..tx = p.x + rng.nextDouble() * 6 - 3
        ..ty = p.y.toDouble()
        ..speed = 9 + rng.nextDouble() * 5
        ..state = 1;
    }
    b.alt = 7 + sin(b.phase * 3.1) * 3;
    b.y += sin(b.phase * 7) * dt * 6; // kanat çırpınca hafif yalpa
    if (_moveTo(b, dt)) {
      b.state = 2;
      b.alt = 2;
      b.timer = 2.5 + rng.nextDouble() * 5;
    }
  }

  void _firefly(GardenCritter f, double dt, GardenLayout l) {
    f.phase += dt;
    final glow = .5 + .5 * sin(f.phase * 1.7 + f.x * .07);
    f.frame = glow > .8 ? 2 : (glow > .45 ? 1 : 0);
    f.alt = 8 + sin(f.phase * .9) * 4;
    if (f.state == 0 || _moveTo(f, dt)) {
      final r = 18.0;
      f
        ..tx = (f.x + rng.nextDouble() * r * 2 - r).clamp(4.0, l.w - 4.0)
        ..ty = (f.y + rng.nextDouble() * r - r / 2)
            .clamp(l.ground + 4.0, l.h - 8.0)
        ..speed = 3 + rng.nextDouble() * 3
        ..state = 1;
    }
  }

  /// Dokunuş bir canlıya geldiyse tepki verir ve true döner.
  bool tap(double x, double y) {
    final l = _l;
    if (l == null) return false;
    for (final f in flyers) {
      if ((f.x - x).abs() < 7 && (f.y - f.alt - y).abs() < 7) {
        if (f.kind == CritterKind.butterfly) {
          f.state = 0;
          f.speed = 20;
        } else {
          for (final o in flyers) {
            if ((o.x - x).abs() < 30) o.phase = pi / 2 / 1.7 - o.x * .07 / 1.7;
          }
          onSound('bulbs_twinkle', x, y, .6);
        }
        return true;
      }
    }
    for (final f in frogs) {
      if ((f.x - x).abs() < 6 && y > f.y - f.alt - 8 && y < f.y + 3) {
        if (f.state <= 2) {
          onSound('frog_croak', f.x, f.y, .8);
          _frogJump(f);
        }
        return true;
      }
    }
    for (final k in koi) {
      if (k.state == 0 && (k.x - x).abs() < 7 && (k.y - y).abs() < 5) {
        // Ürken balık hızla uzaklaşır.
        final p = _pondPoint(l, .55);
        k
          ..tx = p.x
          ..ty = p.y
          ..speed = 18;
        onRipple?.call(x, y);
        onSound('water_plop', x, y, .5);
        return true;
      }
    }
    for (final c in ducklings) {
      if ((c.x - x).abs() < 6 && y > c.y - 8 && y < c.y + 3) {
        c.alt = 3;
        onSound('duckling_peep', c.x, c.y, .9);
        onHearts?.call(c.x, c.y - 8);
        return true;
      }
    }
    for (final c in ground) {
      if ((c.x - x).abs() < 8 && y > c.y - c.alt - 13 && y < c.y + 3) {
        if (c.kind == CritterKind.hedgehog) {
          _curl(c);
          onSound('hedgehog_sniff', c.x, c.y, .8);
        } else if (c.kind == CritterKind.bunny) {
          _flee(c, l, x, y);
        } else {
          _scurry(c, l, x);
        }
        return true;
      }
    }
    for (final d in ducks) {
      if ((d.x - x).abs() < 8 && y > d.y - 11 && y < d.y + 3) {
        // Dokunulan ördek eşine yüzer; buzdaysa kayar.
        final mate = ducks.firstWhere((o) => o != d, orElse: () => d);
        d
          ..tx = mate.x + (d.x < mate.x ? -7 : 7)
          ..ty = mate.y
          ..state = _winter ? 3 : 1
          ..speed = _winter ? 15 : 6;
        if (!l.inWater(d.tx, d.ty)) {
          d
            ..tx = d.x
            ..ty = d.y;
        }
        onSound('duck_quack', d.x, d.y, .9);
        onHearts?.call(d.x, d.y - 12);
        return true;
      }
    }
    return false;
  }

  // ── Yardımcılar ──

  /// [c]'yi hedefe [GardenCritter.speed] ile yürütür; vardıysa true.
  bool _moveTo(GardenCritter c, double dt) {
    final dx = c.tx - c.x, dy = c.ty - c.y;
    final d = sqrt(dx * dx + dy * dy);
    if (dx.abs() > .3) c.faceLeft = dx < 0;
    final step = c.speed * dt;
    if (d <= step || d < .01) {
      c
        ..x = c.tx
        ..y = c.ty;
      return true;
    }
    c
      ..x += dx / d * step
      ..y += dy / d * step;
    return false;
  }

  Point<int>? _nearSpot(List<Point<int>> pts, double x, double y, double r) {
    final near = [
      for (final p in pts)
        if ((p.x - x).abs() + (p.y - y).abs() < r &&
            (p.x - x).abs() + (p.y - y).abs() > 8)
          p,
    ];
    if (near.isEmpty) return pts.isEmpty ? null : pts[rng.nextInt(pts.length)];
    return near[rng.nextInt(near.length)];
  }
}
