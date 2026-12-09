import 'dart:math';

import 'garden_world.dart';

/// Bir arı: kovandan çıkar, çiçeklere konar, bir süre sonra kovana döner.
class GardenBee {
  GardenBee(this.x, this.y, {this.homeIndex = 0});

  double x, y, tx = 0, ty = 0, timer = 0, phase = 0, dart = 0;

  /// Ait olduğu yuva indisi ([GardenLayout.hives] içinde).
  int homeIndex;

  /// 0 kovanda, 1 uçuyor, 2 çiçekte.
  int state = 0;
  bool home = false;
  bool faceLeft = false;
}

/// Bir kuş (kızılgerdan): çimende seker, gagalar; kedi yaklaşınca ya da
/// dokununca cıvıldayıp uçar.
class GardenBird {
  GardenBird(this.x, this.y);

  double x, y, fromX = 0, fromY = 0, tx = 0, ty = 0, t = 0, dur = 0;
  double timer = 0, alt = 0;

  /// 0 yerde, 1 uçuyor, 2 bahçeden ayrıldı (bir süre sonra döner).
  int state = 0;
  int pose = 0;
  bool faceLeft = false;

  /// Çalıdan/kuş evinden kaçan geçici kuş: uçup gidince silinir.
  bool temp = false;
}

/// Bahçenin canlıları: arılar ve kuşlar. Çizimden bağımsız; birim ve
/// saniye cinsinden. Ses isteklerini [onSound] ile bildirir.
class GardenLife {
  GardenLife(this.rng, this.onSound);

  final Random rng;
  final void Function(String name, double x, double y, double gain) onSound;
  GardenLayout? _l;
  GardenSeason _season = GardenSeason.spring;
  final bees = <GardenBee>[];
  final birds = <GardenBird>[];
  double _buzz = 6;

  void relayout(GardenLayout l) {
    _l = l;
    final hives = l.hives;
    final beeCount = hives.isEmpty ? 0 : min(8, max(5, hives.length * 4));
    bees
      ..clear()
      ..addAll(List.generate(beeCount, (i) {
        final hi = i % hives.length;
        final h = hives[hi];
        return GardenBee(h.x.toDouble(), h.y.toDouble(), homeIndex: hi)
          ..state = 0
          ..timer = i * 1.4 + rng.nextDouble() * 2;
      }));
    final spots = l.birdSpots;
    final birdCount = min(5, max(3, spots.length ~/ 4));
    birds
      ..clear()
      ..addAll(List.generate(birdCount, (i) {
        final p = spots[(i * 3) % spots.length];
        return GardenBird(p.x.toDouble(), p.y.toDouble())
          ..timer = rng.nextDouble() * 2;
      }));
  }

  /// Eşyalar taşınınca uçan canlıları sıfırlamadan yeni yerleşime geçer.
  void updateLayout(GardenLayout l) {
    _l = l;
    final hives = l.hives;
    if (hives.isEmpty) {
      bees.clear();
    } else if (bees.isEmpty) {
      final beeCount = min(8, max(5, hives.length * 4));
      bees.addAll(List.generate(beeCount, (i) {
        final hi = i % hives.length;
        final h = hives[hi];
        return GardenBee(h.x.toDouble(), h.y.toDouble(), homeIndex: hi)
          ..state = 0
          ..timer = i * 1.4 + rng.nextDouble() * 2;
      }));
    }
  }

  Point<int> _hiveOf(GardenLayout l, GardenBee b) {
    final hives = l.hives;
    return hives[b.homeIndex % hives.length];
  }

  /// Arıların konabileceği çiçek başları (çiçekler, tarhlar, gül, lavanta,
  /// ayçiçeği, ilkbaharda kiraz, hediye bitkileri).
  List<Point<int>> _blooms(GardenLayout l, GardenSeason season) {
    final list = l.beeFlowers(season);
    return list.isEmpty ? l.wander : list;
  }

  void _fly(GardenBee b, double x, double y) {
    b
      ..tx = x
      ..ty = y
      ..state = 1;
  }

  void _toFlower(GardenBee b, GardenLayout l) {
    final f = _blooms(l, _season);
    final p = f[rng.nextInt(f.length)];
    _fly(b, p.x + rng.nextDouble() * 4 - 2, p.y + rng.nextDouble() * 2 - 1);
    b.home = false;
  }

  /// Kovanlı ağaca ya da arı kutusuna dokunuldu: arılar hep birlikte çıkar.
  void swarm({Point<int>? from}) {
    final l = _l;
    if (l == null || l.hives.isEmpty) return;
    for (final b in bees) {
      if (b.state == 0) {
        final h = from ?? _hiveOf(l, b);
        b
          ..x = h.x.toDouble()
          ..y = h.y.toDouble();
        _toFlower(b, l);
        b.dart = .8;
      }
    }
  }

  /// Bir arıyı [x], [y]'deki çiçeğe çağırır (çiçeğe dokunulunca).
  void callBee(double x, double y) {
    final l = _l;
    if (l == null || bees.isEmpty || l.hives.isEmpty) return;
    GardenBee? best;
    for (final b in bees) {
      if (b.state == 0) continue;
      if (best == null ||
          (b.x - x).abs() + (b.y - y).abs() <
              (best.x - x).abs() + (best.y - y).abs()) {
        best = b;
      }
    }
    best ??= bees.firstWhere((b) => b.state == 0, orElse: () => bees.first);
    if (best.state == 0) {
      final h = _hiveOf(l, best);
      best
        ..x = h.x.toDouble()
        ..y = h.y.toDouble();
    }
    best.home = false;
    _fly(best, x, y - 6);
  }

  /// Dokunulan arı ya da kuş varsa tepki verir (true döner).
  bool tap(double x, double y) {
    final l = _l;
    if (l == null) return false;
    for (final b in bees) {
      if (b.state != 0 && (b.x - x).abs() < 5 && (b.y - y).abs() < 5) {
        _toFlower(b, l);
        b.dart = 1;
        onSound('bee_buzz', b.x, b.y, 1);
        return true;
      }
    }
    for (final b in birds) {
      if (b.state == 0 && (b.x - x).abs() < 7 && y > b.y - 11 && y < b.y + 3) {
        _scare(b, l);
        return true;
      }
    }
    return false;
  }

  /// Çalıdan, kuş evinden ya da korkuluktan bir kuş fırlar ve uçup gider.
  void flush(double x, double y) {
    final l = _l;
    if (l == null) return;
    final b = GardenBird(x, y)..temp = true;
    birds.add(b);
    _launch(b, x + (rng.nextBool() ? 1 : -1) * (60 + rng.nextDouble() * 40),
        l.top - 20.0);
    onSound('bird_chirp', x, y, 1);
  }

  void _scare(GardenBird b, GardenLayout l) {
    onSound('bird_chirp', b.x, b.y, 1);
    if (rng.nextDouble() < .45) {
      // Bahçeden ayrılır, sonra geri gelir.
      _launch(b, b.x < l.w / 2 ? -20 : l.w + 20.0, l.top + 10.0);
      b.state = 1;
      b.timer = -1;
    } else {
      final p = l.birdSpots[rng.nextInt(l.birdSpots.length)];
      _launch(b, p.x + .0, p.y + .0);
    }
  }

  void _launch(GardenBird b, double x, double y) {
    final d = sqrt(pow(x - b.x, 2) + pow(y - b.y, 2));
    b
      ..fromX = b.x
      ..fromY = b.y
      ..tx = x
      ..ty = y
      ..t = 0
      ..dur = max(.6, d / 38)
      ..timer = 0
      ..state = 1
      ..faceLeft = x < b.x;
  }

  void update(double dt, GardenTime time, double catX, double catY,
      {required bool catVisible}) {
    final l = _l;
    if (l == null) return;
    _season = time.season;
    final beesOut = !time.winter && !time.dark && l.hives.isNotEmpty;
    final flying = <GardenBee>[];
    if (l.hives.isNotEmpty) {
      for (final b in bees) {
        final h = _hiveOf(l, b);
        final hx = h.x.toDouble(), hy = h.y.toDouble();
        b.phase += dt;
        b.dart = max(0, b.dart - dt);
        switch (b.state) {
          case 0:
            b.timer -= dt;
            if (beesOut && b.timer <= 0) {
              b
                ..x = hx
                ..y = hy;
              _toFlower(b, l);
            }
          case 1:
            flying.add(b);
            final dx = b.tx - b.x, dy = b.ty - b.y;
            final d = sqrt(dx * dx + dy * dy);
            final v = (b.dart > 0 ? 34.0 : 15.0) * dt;
            if (d <= v) {
              b
                ..x = b.tx
                ..y = b.ty;
              if (b.home) {
                b
                  ..state = 0
                  ..timer = 4 + rng.nextDouble() * 8;
              } else {
                b
                  ..state = 2
                  ..timer = 2 + rng.nextDouble() * 4;
              }
            } else {
              b.x += dx / d * v + sin(b.phase * 9) * 6 * dt;
              b.y += dy / d * v + cos(b.phase * 7.3) * 5 * dt;
              if (dx.abs() > .3) b.faceLeft = dx < 0;
            }
          case 2:
            b.timer -= dt;
            if (!beesOut || b.timer <= 0) {
              if (!beesOut || rng.nextDouble() < .3) {
                b.home = true;
                _fly(b, hx, hy);
              } else {
                _toFlower(b, l);
              }
            }
        }
      }
    }
    // Yakındaki bir arının vızıltısı arada bir duyulur.
    _buzz -= dt;
    if (_buzz <= 0) {
      _buzz = 7 + rng.nextDouble() * 9;
      if (flying.isNotEmpty) {
        final b = flying[rng.nextInt(flying.length)];
        onSound('bee_buzz', b.x, b.y, .55);
      }
    }

    // Kuşlar: gece yok; gündüz çimende.
    final day = !time.dark;
    for (final b in birds) {
      switch (b.state) {
        case 0:
          if (!day) {
            _launch(b, b.x < l.w / 2 ? -20 : l.w + 20.0, l.top + 10.0);
            b.timer = -1;
            continue;
          }
          if (catVisible &&
              (catX - b.x).abs() < 22 &&
              (catY - b.y).abs() < 14) {
            _scare(b, l);
            continue;
          }
          b.timer -= dt;
          if (b.pose == 2) {
            // Sekme: küçük kavis.
            b.alt = sin((1 - b.timer / .25).clamp(0.0, 1.0) * pi) * 2;
            b.x += (b.faceLeft ? -1 : 1) * 12 * dt;
          }
          if (b.timer <= 0) {
            b.alt = 0;
            final r = rng.nextDouble();
            if (r < .35) {
              b
                ..pose = 1
                ..timer = .35;
            } else if (r < .65) {
              if (rng.nextDouble() < .3) b.faceLeft = !b.faceLeft;
              b
                ..pose = 2
                ..timer = .25;
            } else if (r < .97) {
              b
                ..pose = 0
                ..timer = .5 + rng.nextDouble() * 1.4;
            } else {
              final p = l.birdSpots[rng.nextInt(l.birdSpots.length)];
              _launch(b, p.x + .0, p.y + .0);
            }
          }
        case 1:
          b.t += dt;
          final f = (b.t / b.dur).clamp(0.0, 1.0);
          b
            ..x = b.fromX + (b.tx - b.fromX) * f
            ..y = b.fromY + (b.ty - b.fromY) * f
            ..alt = sin(f * pi) * min(22, b.dur * 14)
            ..pose = (b.t * 12).floor().isEven ? 3 : 4;
          if (f >= 1) {
            b.alt = 0;
            if (b.timer < 0 || b.temp) {
              b
                ..state = 2
                ..timer = 14 + rng.nextDouble() * 20;
            } else {
              b
                ..state = 0
                ..pose = 0
                ..timer = .4;
            }
          }
        case 2:
          b.timer -= dt;
          if (b.timer <= 0 && day && !b.temp) {
            // Bahçenin kenarından uçarak geri gelir.
            final p = l.birdSpots[rng.nextInt(l.birdSpots.length)];
            b
              ..x = rng.nextBool() ? -16 : l.w + 16.0
              ..y = l.top + 20.0
              ..timer = 0;
            _launch(b, p.x + .0, p.y + .0);
          }
      }
    }
    birds.removeWhere((b) => b.temp && b.state == 2);
  }
}
