// SÖZLEŞME: çiftliğin canlıları: ağıldaki inek ve koyunlar, bahçeye yürüyen
// ziyaretçiler, sıcak hava balonu, teslimat arabası, tezgâhını kuran tüccar.
//
// Yol bulma: köy 8 birimlik karelere bölünür, eşyaların ayak izleri kapalı
// sayılır; ziyaretçi ve kamyonet yolları yeğleyerek kapalı karelerin
// çevresinden dolaşır. Izgara yalnız yerleşim değişince yenilenir.
//
// Uygulama arkada kaldıysa ([GardenFarmLife.update]'te saat sıçradıysa)
// herkes yerine oturur; yürüyüşler baştan oynatılmaz.
// Çizimler: garden_farm_life_art.dart.
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/utils/pixel_canvas.dart';
import '../farm/farm_icons_art.dart';
import '../farm/farm_rules.dart';
import '../farm/farm_state.dart';
import 'garden_builders_art.dart'
    show kSleepZFrames, kSleepZH, kSleepZW, paintSleepZ;
import 'garden_farm_life_art.dart';
import 'garden_items.dart';
import 'garden_lands.dart';
import '../look2/look.dart' show newLook, carryOr;
import 'garden_look_art_ranch.dart' show penArea;
import 'garden_time.dart';
import 'garden_weather.dart';
import 'garden_world.dart' show GardenLayout;

/// Dokunulan canlı.
sealed class FarmLifeHit {
  const FarmLifeHit();
}

class VisitorHit extends FarmLifeHit {
  const VisitorHit(this.slot);
  final int slot;
}

class BalloonHit extends FarmLifeHit {
  const BalloonHit();
}

/// Tüccara, tezgâhına ya da yoldaki arabasına dokunuldu.
class MerchantHit extends FarmLifeHit {
  const MerchantHit();
}

/// Hayvana dokunuldu: ait olduğu yapının uid'si (ses ve kalp içeride).
class AnimalHit extends FarmLifeHit {
  const AnimalHit(this.uid);
  final String uid;
}

typedef FarmLifeSound = void Function(
    String name, double x, double y, double gain);

// ── Yürüyüş ızgarası ──

const int _cell = 8;

class _Grid {
  _Grid(GardenLayout l, this.balloon, this.stall)
      : cols = l.w ~/ _cell,
        rows = l.village.h ~/ _cell,
        ground = l.ground {
    final n = cols * rows;
    cost = Uint8List(n)..fillRange(0, n, 17);
    // Yollar ucuz: yürüyenler patikaları yeğler.
    for (final p in l.village.paths) {
      for (var i = 0; i + 1 < p.points.length; i++) {
        final a = p.points[i], b = p.points[i + 1];
        final r = p.width / 2 + 3;
        _each(min(a.x, b.x) - r, min(a.y, b.y) - r, max(a.x, b.x) + r,
            max(a.y, b.y) + r, (c, x, y) {
          if (_segDist(x, y, a, b) <= r) cost[c] = 10;
        });
      }
    }
    void block(num x0, num y0, num x1, num y1) =>
        _each(x0, y0, x1, y1, (c, _, __) => cost[c] = 0);
    for (final it in l.items) {
      final f = it.footprint;
      block(f.left - 4, f.top - 2, f.left + f.width + 4, f.top + f.height + 4);
    }
    final cr = l.village.cottageRect;
    block(cr.left - 4, 0, cr.left + cr.width + 4, cr.top + cr.height + 6);
    final pr = l.village.pondRect;
    _each(
        pr.left - 4, pr.top - 4, pr.left + pr.width + 4, pr.top + pr.height + 4,
        (c, x, y) {
      if (l.inPond(x, y + ground)) cost[c] = 0;
    });
    block(balloon.dx - 24, balloon.dy - ground - 12, balloon.dx + 24,
        balloon.dy - ground + 4);
    block(stall.dx - 24, stall.dy - ground - 14, stall.dx + 24,
        stall.dy - ground + 3);
    // Kilitli araziler çalılık.
    if (l.w > kLandBaseW) {
      for (final land in kGardenLands) {
        if (l.owned.contains(land.id)) continue;
        final r = land.rect(l.village.h);
        block(r.left - 4, r.top, r.left + r.width, r.top + r.height);
      }
    }
  }

  final int cols, rows, ground;
  final Offset balloon, stall;

  /// 0: kapalı; değilse adım bedeli (yol 10, çimen 17).
  late final Uint8List cost;

  void _each(num x0, num y0, num x1, num y1,
      void Function(int c, double x, double y) f) {
    final c0 = max(0, (x0 / _cell - .5).ceil());
    final c1 = min(cols - 1, (x1 / _cell - .5).floor());
    final r0 = max(0, (y0 / _cell - .5).ceil());
    final r1 = min(rows - 1, (y1 / _cell - .5).floor());
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        f(r * cols + c, (c + .5) * _cell, (r + .5) * _cell);
      }
    }
  }

  Offset at(int c) => Offset(
      (c % cols + .5) * _cell, ground + (c ~/ cols + .5) * _cell.toDouble());

  int cellOf(Offset p) =>
      ((p.dy - ground) / _cell).floor().clamp(0, rows - 1) * cols +
      (p.dx / _cell).floor().clamp(0, cols - 1);

  bool free(int c) => cost[c] != 0;

  /// [from]'dan bütün ulaşılabilir karelere: önceki kare (-1: ulaşılamaz).
  /// Kova kuyruğu; en büyük adım 24.
  Int32List flood(int from) {
    final prev = Int32List(cost.length)..fillRange(0, cost.length, -1);
    final dist = Int32List(cost.length)..fillRange(0, cost.length, 0x3fffffff);
    final buckets = List.generate(32, (_) => <int>[]);
    dist[from] = 0;
    prev[from] = from;
    buckets[0].add(from);
    var left = 1;
    for (var d = 0; left > 0; d++) {
      final b = buckets[d & 31];
      for (var i = 0; i < b.length; i++) {
        final c = b[i];
        left--;
        if (dist[c] != d) continue;
        final cx = c % cols, cy = c ~/ cols;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = cx + dx, ny = cy + dy;
            if (nx < 0 || ny < 0 || nx >= cols || ny >= rows) continue;
            final n = ny * cols + nx;
            final k = cost[n];
            if (k == 0) continue;
            // Köşeden kesme yok.
            if (dx != 0 &&
                dy != 0 &&
                (cost[cy * cols + nx] == 0 || cost[ny * cols + cx] == 0)) {
              continue;
            }
            final nd = d + (dx != 0 && dy != 0 ? k * 7 ~/ 5 : k);
            if (nd >= dist[n]) continue;
            dist[n] = nd;
            prev[n] = c;
            buckets[nd & 31].add(n);
            left++;
          }
        }
      }
      b.clear();
    }
    return prev;
  }

  /// Ulaşılan karelerden [goal]'e en yakını ([ok] süzer); yoksa null.
  int? nearest(Int32List prev, Offset goal, [bool Function(Offset)? ok]) {
    int? best;
    var bd = double.infinity;
    for (var c = 0; c < prev.length; c++) {
      if (prev[c] < 0 || cost[c] == 0) continue;
      final p = at(c), d = (p - goal).distanceSquared;
      if (d < bd && (ok == null || ok(p))) {
        bd = d;
        best = c;
      }
    }
    return best;
  }

  /// [from]'dan [to]'ya (ya da ulaşılabilen en yakınına) yol; ilk nokta
  /// [from]'un kendisi.
  List<Offset> route(Offset from, Offset to) {
    final start = cellOf(from), prev = flood(start);
    var goal = cellOf(to);
    final exact = prev[goal] >= 0;
    if (!exact) goal = nearest(prev, to) ?? start;
    final cells = <int>[];
    for (var c = goal; c != start; c = prev[c]) {
      cells.add(c);
    }
    final pts = <Offset>[from];
    // Aynı doğrultudaki ara noktalar atılır.
    for (var i = cells.length - 1; i >= 0; i--) {
      final p = at(cells[i]);
      if (pts.length > 1 && i > 0) {
        final a = pts.last, n = at(cells[i - 1]);
        final u = p - a, v = n - p;
        if ((u.dx * v.dy - u.dy * v.dx).abs() < .01) continue;
      }
      pts.add(p);
    }
    if (exact && cells.isNotEmpty) pts[pts.length - 1] = to;
    return pts;
  }
}

double _segDist(double x, double y, Point<int> a, Point<int> b) {
  final dx = b.x - a.x, dy = b.y - a.y;
  final l2 = dx * dx + dy * dy;
  final t =
      l2 == 0 ? 0.0 : (((x - a.x) * dx + (y - a.y) * dy) / l2).clamp(0.0, 1.0);
  final ex = x - a.x - t * dx, ey = y - a.y - t * dy;
  return sqrt(ex * ex + ey * ey);
}

/// Bir yol boyunca giden (ziyaretçi, kamyonet).
class _Mover {
  double x = 0, y = 0;

  /// 0 öne, 1 arkaya, 2 sağa, 3 sola.
  int dir = 0;
  List<Offset> path = const [];
  int leg = 0;
  double gone = 0;

  void place(Offset p) {
    x = p.dx;
    y = p.dy;
    path = const [];
    leg = 0;
  }

  void go(List<Offset> p) {
    path = p;
    leg = 1;
    gone = 0;
    x = p.first.dx;
    y = p.first.dy;
  }

  bool get arrived => leg >= path.length;

  /// Kalan yol uzunluğu.
  double get rest {
    var d = 0.0, a = Offset(x, y);
    for (var i = leg; i < path.length; i++) {
      d += (path[i] - a).distance;
      a = path[i];
    }
    return d;
  }

  void advance(double step) {
    while (step > 0 && leg < path.length) {
      final dx = path[leg].dx - x, dy = path[leg].dy - y;
      final d = sqrt(dx * dx + dy * dy);
      if (d > 0) {
        // Çaprazda önceki yönü koru, titremesin.
        if (dx.abs() > dy.abs() * 1.2) {
          dir = dx > 0 ? 2 : 3;
        } else if (dy.abs() > dx.abs() * 1.2) {
          dir = dy > 0 ? 0 : 1;
        } else if (dir < 2 && (dir == 0) != (dy > 0)) {
          dir = dy > 0 ? 0 : 1;
        } else if (dir >= 2 && (dir == 2) != (dx > 0)) {
          dir = dx > 0 ? 2 : 3;
        }
      }
      if (d <= step) {
        x = path[leg].dx;
        y = path[leg].dy;
        leg++;
        step -= d;
        gone += d;
      } else {
        x += dx / d * step;
        y += dy / d * step;
        gone += step;
        step = 0;
      }
    }
  }
}

enum _Mood { coming, waiting, cheer, shrug, leaving }

class _Visitor extends _Mover {
  _Visitor(FarmVisitor v, this.seed)
      : slot = v.slot,
        at = v.at,
        until = v.until,
        who = kVisitorById.containsKey(v.who) ? v.who : 'katip',
        good = v.good;
  final int slot, at, until;
  final String who, good;
  final double seed;
  _Mood mood = _Mood.coming;
  double t = 0, wave = 0, puff = 0;

  /// Ürünü aldı mı (elinde kese taşır).
  bool served = false;
  late final void Function(Canvas) draw, bubble;

  bool get here => mood == _Mood.coming || mood == _Mood.waiting;
}

class _Animal {
  _Animal(this.uid, this.cow, this.index, this.x, this.y);
  final String uid;
  final bool cow;
  final int index;

  /// Yapının ayak noktasına göre.
  double x, y, tx = 0, ty = 0;

  /// 0 duruş, 1 yürüyüş, 2 otlama, 3 oturma, 4 başını kaldırma.
  int act = 0;
  double timer = 0, phase = 0;
  bool left = false, sleeping = false;

  /// Sütü/yünü hazır; koyunda yünün boyu.
  bool ready = false;
  int wool = 1;
  Offset foot = Offset.zero;
  late final void Function(Canvas) draw;
}

class _Heart {
  _Heart(this.x, this.y, this.drift);
  final double x, y, drift;
  double t = 0;
}

/// Tüccar: yolda, kuruyor, satışta, topluyor, gidiyor.
enum _Trade { away, coming, opening, open, closing, leaving }

enum _Air { away, landing, landed, rising }

class GardenFarmLife {
  GardenFarmLife(this.rng, this.onSound);
  final Random rng;
  final FarmLifeSound onSound;

  /// Ekranın bağlayacağı isteğe bağlı kancalar: yapının seviyesi (3+: üçüncü
  /// hayvan) ve o an parmakla taşınan yapı (hayvanları o sırada çizilmez).
  int Function(GardenItem it)? levelOf;
  bool Function(String uid)? isLifted;

  /// Bir adımın boyu.
  static const double _stride = 5;

  static const walkSpeed = 24.0, truckSpeed = 78.0;

  // ── Görüntüler ──

  final _img = <String, Image>{};
  final _trash = <(int, Image)>[];
  final _baking = <String>{};
  GardenSeason? _season;
  GardenPhase? _phase;
  int _version = 0, _frame = 0;
  bool _disposed = false;

  static final _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  static final _fade = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  static final _shadow = Paint()
    ..color = const Color(0x3C1A0E06)
    ..isAntiAlias = false;
  static final _lampGlow = Paint()..color = const Color(0x30FFD98A);

  /// Sprite'ları arka planda pişirir; mevsim/gün evresi değişince yeniden.
  Future<void> load(GardenTime t) async {
    if (_disposed || (_season == t.season && _phase == t.phase)) return;
    _season = t.season;
    _phase = t.phase;
    final v = ++_version;
    final jobs = <String, PixelCanvas Function()>{
      for (final k in kVisitors) ...{
        'v:${k.id}': () => paintVisitorSheet(k.id, t),
        'u:${k.id}': () => paintUmbrella(k.id, t),
      },
      for (var c = 0; c < kCowCoats; c++)
        for (final m in const [false, true])
          'cow:$c:$m': () => paintCowSheet(c, m, t),
      for (var c = 0; c < kSheepCoats; c++)
        for (var w = 0; w < 3; w++)
          'sheep:$c:$w': () => paintSheepSheet(c, w, t),
      'env': () => paintEnvelope(t),
      'basket': () => paintBasket(t),
      'crate': () => paintCrate(t),
      'flame0': () => paintFlame(0),
      'flame1': () => paintFlame(1),
      'truck1': () => paintTruckSheet(true, t),
      'truck0': () => paintTruckSheet(false, t),
      'bag': () => paintBag(t),
      'churn': () => paintChurn(t),
      'lantern': () => paintLantern(t),
      'bubble': paintBubble,
      'v:$kMerchantWho': () => paintVisitorSheet(kMerchantWho, t),
      'u:$kMerchantWho': () => paintUmbrella(kMerchantWho, t),
      'cart': () => paintCartSheet(t),
      'stall': () => paintStallBase(t),
      for (var f = 0; f < kStallTopFrames; f++)
        'awn$f': () => paintStallTop(f, t),
      'heart': paintTinyHeart,
      // Görünüm değişince eldeki ürün simgeleri de yenilenir.
      for (final k in _img.keys.where((k) => k.startsWith('g:')).toList())
        k: () => paintGoodIcon(k.substring(2)),
      for (var f = 0; f < kSleepZFrames; f++) 'zz$f': () => paintSleepZ(f),
    };
    for (final e in jobs.entries) {
      final c = e.value();
      final img = await (e.key == 'bubble' || e.key.startsWith('g:')
              ? c
              : carryOr(e.key, c, t))
          .toImage();
      if (_disposed || v != _version) {
        img.dispose();
        return;
      }
      _put(e.key, img);
    }
  }

  void _put(String key, Image img) {
    final old = _img[key];
    if (old != null) _trash.add((_frame, old));
    _img[key] = img;
  }

  /// Ürün simgesi (mevsimden bağımsız, ilk gerektiğinde).
  void _needGood(String good) {
    final key = 'g:$good';
    if (_img.containsKey(key) || !_baking.add(key)) return;
    paintGoodIcon(good).toImage().then((img) {
      _baking.remove(key);
      if (_disposed) {
        img.dispose();
      } else {
        _put(key, img);
      }
    });
  }

  // ── Yerleşim ──

  GardenLayout? _layout;
  late _Grid _grid;
  Offset _entry = Offset.zero;
  List<Offset> _spots = const [];
  Offset _truckHome = Offset.zero;

  /// Ziyaretçilerin beklediği yerler, giriş ve balonun konduğu nokta (dünya).
  List<Offset> get visitorSpots => _spots;
  Offset get entry => _entry;
  Offset get balloonSpot => _balloonAt;

  void _relayout(GardenLayout l) {
    _layout = l;
    if (_air == _Air.away) _balloonAt = _findBalloonSpot(l);
    final v = l.village;
    final midX = v.cottageX + 18.0;
    // Köy meydanı (yoksa haritanın ortası).
    var plaza = Rectangle(midX.round() - 56, v.h ~/ 2 - 43, 112, 86);
    for (final z in v.zones) {
      if (z.style == GardenZoneStyle.plaza) plaza = z.rect;
    }
    final cx = plaza.left + plaza.width / 2;
    final top = l.ground + plaza.top.toDouble();
    _placeStall(l, plaza);
    final g = _grid = _Grid(l, _balloonAt, _stallAt);
    // Giriş: güney kenarda, meydana bağlı kare.
    final mid = Offset(cx, top + plaza.height * .8);
    final from = g.cellOf(mid);
    final around = g.flood(from);
    final edge = l.ground + v.h - _cell / 2;
    final e = g.nearest(around, Offset(midX - 26, edge),
            (p) => p.dy > edge - 1 && p.dx < kLandBaseW) ??
        g.nearest(around, Offset(midX - 26, edge));
    _entry = e == null ? mid : g.at(e);
    // Bekleme yerleri: çeşmenin iki yanı ve önü, birbirinden ayrık.
    final reach = g.flood(g.cellOf(_entry));
    final spots = <Offset>[];
    for (final goal in [
      Offset(cx + 27, top + plaza.height * .62),
      Offset(cx - 27, top + plaza.height * .62),
      Offset(cx, top + plaza.height * .84),
    ]) {
      final c = g.nearest(
              reach, goal, (p) => spots.every((s) => (s - p).distance >= 20)) ??
          g.nearest(reach, goal);
      spots.add(c == null ? _entry : g.at(c));
    }
    _spots = spots;
    final h = g.nearest(reach, Offset(cx, top + plaza.height + 16));
    _truckHome = h == null ? _entry : g.at(h);

    // Yürüyenler yeni yerleşime göre yolunu tazeler; bekleyen, yerine bir
    // şey konduysa yer değiştirir.
    for (final a in _visitors) {
      final p = Offset(a.x, a.y);
      if (a.mood == _Mood.coming) {
        a.go(g.route(p, _spots[a.slot % _spots.length]));
      } else if (a.mood == _Mood.leaving) {
        a.go(g.route(p, _entry));
      } else if (a.mood == _Mood.waiting && !g.free(g.cellOf(p))) {
        a
          ..mood = _Mood.coming
          ..go(g.route(p, _spots[a.slot % _spots.length]));
      }
    }
    _rerouteMerchant();
    _syncAnimals(l);
  }

  /// Balon için sabit açık yer: güney çayırında, ev-yol-göl-eşya olmayan
  /// 52×16'lık boşluk; doluysa en yakını.
  Offset _findBalloonSpot(GardenLayout l) {
    final v = l.village;
    final want = Offset(v.cottageX + 34.0, v.h - 60.0);
    Offset? best;
    var bd = double.infinity;
    for (var y = 72.0; y <= v.h - 16; y += 6) {
      for (var x = 40.0; x <= min(v.w, kLandBaseW) - 40; x += 6) {
        final d = (Offset(x, y) - want).distanceSquared;
        if (d >= bd) continue;
        final r = Rect.fromLTRB(x - 27, y - 13, x + 27, y + 4);
        if (_blocked(l, r)) continue;
        bd = d;
        best = Offset(x, y);
      }
    }
    final p = best ?? want;
    return Offset(p.dx, l.ground + p.dy);
  }

  static bool _blocked(GardenLayout l, Rect r, {bool paths = true}) {
    final v = l.village;
    final pr = v.pondRect, cr = v.cottageRect;
    bool hits(Rectangle<int> f) =>
        f.left < r.right &&
        f.left + f.width > r.left &&
        f.top < r.bottom &&
        f.top + f.height > r.top;
    if (hits(pr) || hits(cr)) return true;
    for (final it in l.items) {
      if (hits(it.footprint)) return true;
    }
    if (!paths) return false;
    for (final p in v.paths) {
      for (var i = 0; i + 1 < p.points.length; i++) {
        final a = p.points[i], b = p.points[i + 1], h = p.width ~/ 2 + 1;
        if (hits(Rectangle(min(a.x, b.x) - h, min(a.y, b.y) - h,
            (a.x - b.x).abs() + 2 * h, (a.y - b.y).abs() + 2 * h))) {
          return true;
        }
      }
    }
    return false;
  }

  // ── Döngü ──

  int? _lastNow;
  double _t = 0, _weatherIn = 0;
  bool _night = false, _raining = false;
  int _servedSeen = 0;
  bool _farmSeen = false;

  /// Her karede: [now] sunucu saati (FarmStore.now()).
  void update(double dt, GardenLayout layout, FarmState farm, int now) {
    _frame++;
    _t += dt;
    if (_trash.isNotEmpty && _trash.first.$1 < _frame - 2) {
      _trash.removeAt(0).$2.dispose();
    }
    if (!identical(layout, _layout)) _relayout(layout);
    final last = _lastNow;
    _lastNow = now;
    // Arkada kalındı ya da ilk kare: herkes yerine.
    final snap = last == null || (now - last - dt * 1000).abs() > 4000;
    _weatherIn -= dt;
    if (_weatherIn <= 0 || snap) {
      _weatherIn = 5;
      _night = _phase == GardenPhase.night;
      _raining = GardenWeather.at(DateTime.fromMillisecondsSinceEpoch(now),
              _season ?? GardenSeason.summer,
              day: _phase == GardenPhase.day, mode: farm.settings.weather)
          .raining;
    }
    if (farm.loaded) {
      _syncVisitors(farm, now, snap || !_farmSeen);
      _syncBalloon(farm.balloon, now, snap || !_farmSeen);
      _syncMerchant(farm.merchant, now, snap || !_farmSeen);
      _servedSeen = farm.stat('visitor');
      _farmSeen = true;
    }
    for (var i = _visitors.length - 1; i >= 0; i--) {
      if (!_moveVisitor(_visitors[i], dt)) _visitors.removeAt(i);
    }
    _moveBalloon(dt, snap);
    _moveTruck(dt, snap);
    _moveMerchant(dt);
    if ((_herdIn -= dt) <= 0) {
      _herdIn = 2;
      _syncAnimals(layout);
    }
    for (final a in _animals) {
      _moveAnimal(a, dt, farm, now);
    }
    for (var i = _hearts.length - 1; i >= 0; i--) {
      if ((_hearts[i].t += dt) > 1.2) _hearts.removeAt(i);
    }
  }

  // ── Ziyaretçiler ──

  final _visitors = <_Visitor>[];

  void _syncVisitors(FarmState farm, int now, bool snap) {
    FarmVisitor? current(_Visitor a) {
      for (final v in farm.visitors) {
        if (v.slot == a.slot && v.at == a.at && v.hereAt(now)) return v;
      }
      return null;
    }

    // Saat sıçradı: sahne baştan kurulur (yoldakiler dâhil).
    if (snap) _visitors.clear();
    var served = farm.stat('visitor') - _servedSeen;
    for (final a in _visitors) {
      if (!a.here || current(a) != null) continue;
      if (served > 0) {
        served--;
        a
          ..served = true
          ..mood = _Mood.cheer
          ..t = 0;
        _puff(a.x, a.y - 18, 3);
        onSound('gift_sparkle', a.x, a.y, .8);
      } else if (now >= a.until) {
        a
          ..mood = _Mood.leaving
          ..go(_grid.route(Offset(a.x, a.y), _entry));
      } else {
        a
          ..mood = _Mood.shrug
          ..t = 0;
      }
    }
    for (final v in farm.visitors) {
      if (!v.hereAt(now)) continue;
      if (_visitors.any((a) => a.slot == v.slot && a.at == v.at)) continue;
      final a = _Visitor(v, rng.nextDouble() * 10);
      a
        ..draw = ((c) => _drawVisitor(c, a))
        ..bubble = ((c) => _drawBubble(c, a));
      _needGood(v.good);
      a.go(_grid.route(_entry, _spots[v.slot % _spots.length]));
      if (snap) {
        // Çoktan gelmiş olan yerinde, yeni gelen yolun ortasında.
        a.advance((now - v.at) / 1000 * walkSpeed);
        if (a.arrived) {
          a
            ..mood = _Mood.waiting
            ..gone = 99;
        }
      }
      _visitors.add(a);
    }
  }

  /// false: haritadan çıktı.
  bool _moveVisitor(_Visitor a, double dt) {
    a.t += dt;
    a.wave = max(0, a.wave - dt);
    switch (a.mood) {
      case _Mood.coming:
        a.advance(walkSpeed * dt);
        if (a.arrived) {
          a
            ..mood = _Mood.waiting
            ..t = 0
            ..wave = 1.6;
          onSound('door_bell', a.x, a.y, .5);
        }
      case _Mood.waiting:
        break;
      case _Mood.cheer:
        if (a.t > 1.7) _leave(a);
      case _Mood.shrug:
        if (a.t > 1.1) _leave(a);
      case _Mood.leaving:
        a.advance((a.served ? walkSpeed * 1.25 : walkSpeed) * dt);
        a.puff -= dt;
        if (a.served && a.puff <= 0) {
          a.puff = 1.4;
          _puff(a.x, a.y - 20, 1);
        }
        return !a.arrived;
    }
    return true;
  }

  void _leave(_Visitor a) => a
    ..mood = _Mood.leaving
    ..t = 0
    ..puff = .8
    ..go(_grid.route(Offset(a.x, a.y), _entry));

  /// Haritaya girerken ve çıkarken yumuşak belirme.
  static double _alpha(_Mover m, bool out) =>
      (out ? min(1.0, m.rest / 10) : min(1.0, m.gone / 10)).clamp(0.0, 1.0);

  void _drawVisitor(Canvas c, _Visitor a) {
    final sheet = _img['v:${a.who}'];
    if (sheet == null) return;
    var alpha = 1.0, hop = 0.0;
    var frame = 0, dir = 0;
    final walking = a.mood == _Mood.coming || a.mood == _Mood.leaving;
    switch (a.mood) {
      case _Mood.coming || _Mood.leaving:
        alpha = _alpha(a, a.mood == _Mood.leaving);
        dir = a.dir;
        frame = visitorWalkFrame(dir, a.gone, _stride,
            dir * 3 + const [1, 0, 2, 0][(a.gone / _stride).floor() % 4]);
        if (a.served) hop = (a.gone / _stride).floor().isEven ? 1 : 0;
      case _Mood.waiting:
        final k = (_t + a.seed) % 9;
        frame = a.wave > 0
            ? visitorWaveFrame(a.wave)
            : k > 6.4 && k < 7.4
                ? 6
                : k > 7.4 && k < 8.4
                    ? 9
                    : k % 3 < .14
                        ? 15
                        : visitorIdleFrame(k, 0);
      case _Mood.cheer:
        hop = (sin(a.t * 9).abs() * 4).roundToDouble();
        frame = visitorCheerFrame(a.t);
      case _Mood.shrug:
        frame = 14;
    }
    final x = a.x.roundToDouble(), y = a.y.roundToDouble();
    final p = _alphaPaint(alpha);
    if (_night) c.drawOval(Rect.fromLTWH(x - 15, y - 9, 30, 15), _lampGlow);
    c.drawRect(Rect.fromLTWH(x - 4, y, 8, 1), _shadow);
    final gy = y - kVisitorAnchor.$2 - hop;
    final back = walking && dir == 1;
    if (back) _drawHeld(c, a, x, y - hop, dir, p);
    final wet = _raining && a.mood != _Mood.cheer;
    final umb = wet ? _img['u:${a.who}'] : null;
    if (umb != null && back) _at(c, umb, x - 10, y - 30 - hop, p);
    c.drawImageRect(
        sheet,
        Rect.fromLTWH(
            frame * kVisitorW + 0.0, 0, kVisitorW + 0.0, kVisitorH + 0.0),
        Rect.fromLTWH(
            x - kVisitorAnchor.$1, gy, kVisitorW + 0.0, kVisitorH + 0.0),
        p);
    if (umb != null && !back) _at(c, umb, x - 10, y - 30 - hop, p);
    if (_night && !a.served) {
      final l = _img['lantern'];
      if (l != null) {
        _at(c, l, dir == 3 && walking ? x - 9 : x - 8, y - 9 - hop, p);
      }
    }
    if (!back) _drawHeld(c, a, x, y - hop, dir, p);
  }

  /// Uğurlananın elindekiler: sevinirken ürün başının üstünde, yolda kesede.
  void _drawHeld(Canvas c, _Visitor a, double x, double y, int dir, Paint p) {
    if (!a.served) return;
    final good = _img['g:${a.good}'];
    if (a.mood == _Mood.cheer) {
      if (good != null) {
        _at(c, good, x - 6, y - (a.who == 'cocuk' ? 31 : 34), p);
      }
      return;
    }
    final bag = _img['bag'];
    if (bag == null) return;
    final bx = x + (dir == 2 ? 2 : (dir == 3 ? -12 : -5));
    // Çocuğun yüzü kapanmasın: önden kese alçakta, ürün içinde.
    final small = a.who == 'cocuk';
    final peek = small && dir == 0 ? 0.0 : 6.0;
    if (small) y += 3;
    if (good != null && peek > 0) {
      c.drawImageRect(good, Rect.fromLTWH(1, 0, 10, peek),
          Rect.fromLTWH(bx, y - 8 - peek, 10, peek), p);
    }
    _at(c, bag, bx, y - 9, p);
  }

  void _drawBubble(Canvas c, _Visitor a) {
    final img = _img['bubble'], good = _img['g:${a.good}'];
    if (img == null || good == null) return;
    final r = _bubbleRect(a);
    final p = _alphaPaint(min(1, a.t / .25));
    _at(c, img, r.left, r.top, p);
    _at(c, good, r.left + 3, r.top + 2, p);
  }

  Rect _bubbleRect(_Visitor a) {
    final bob = (sin(_t * 2.2 + a.seed) * 1.2).roundToDouble();
    final head = _raining ? 31 : (a.who == 'cocuk' ? 19 : 25);
    return Rect.fromLTWH(a.x.roundToDouble() - kBubbleW / 2,
        a.y.roundToDouble() - head - kBubbleH + bob, 18, 20);
  }

  // ── Balon ──

  Offset _balloonAt = Offset.zero;
  _Air _air = _Air.away;

  /// 0 yerde, 1 gökte (haritanın üstünde, görünmez).
  double _lift = 1;
  int? _trip;
  int _crates = 0;
  bool _full = false;
  static const _landSecs = 7.0, _riseSecs = 8.0, _skyHigh = 260.0;

  void _syncBalloon(FarmBalloon? b, int now, bool snap) {
    final here = b != null && b.hereAt(now);
    if (snap) {
      _air = here ? _Air.landed : _Air.away;
      _lift = here ? 0 : 1;
      _trip = here ? b.trip : null;
      // Yeni konmak üzereyse inişi göster.
      if (here && now - b.at < _landSecs * 1000) {
        _air = _Air.landing;
        _lift = 1 - (now - b.at) / (_landSecs * 1000);
      }
    } else if (here && _air == _Air.away) {
      _air = _Air.landing;
      _lift = 1;
      _trip = b.trip;
      onSound('chimney_puff', _balloonAt.dx, _balloonAt.dy, .6);
    } else if ((!here || b.trip != _trip) &&
        (_air == _Air.landed || _air == _Air.landing)) {
      _full = b != null && _crates >= kBalloonCrates - 1 && now < _until;
      _air = _Air.rising;
      onSound('chimney_puff', _balloonAt.dx, _balloonAt.dy, .8);
      if (_full) _puff(_balloonAt.dx, _balloonAt.dy - 40, 5);
    }
    if (here && _air != _Air.rising) {
      _crates = b.filled;
      _until = b.until;
    }
  }

  int _until = 0;

  void _moveBalloon(double dt, bool snap) {
    switch (_air) {
      case _Air.landing:
        _lift -= dt / _landSecs;
        if (_lift <= 0) {
          _lift = 0;
          _air = _Air.landed;
          onSound('fence_tap', _balloonAt.dx, _balloonAt.dy, .6);
        }
      case _Air.rising:
        _lift += dt / _riseSecs;
        if (_lift >= 1) {
          _lift = 1;
          _air = _Air.away;
          _crates = 0;
        }
      case _Air.landed || _Air.away:
        break;
    }
  }

  bool get _inSky => _air == _Air.landing || _air == _Air.rising;

  void _drawBalloon(Canvas c) {
    final env = _img['env'], basket = _img['basket'];
    if (env == null || basket == null) return;
    // İnişte yavaşlayarak, kalkışta hızlanarak.
    final alt = (_lift * _lift * _skyHigh).roundToDouble();
    final x0 = _balloonAt.dx.roundToDouble();
    final x = x0 + (sin(_lift * 5) * 16 * _lift).roundToDouble();
    final g = _balloonAt.dy.roundToDouble();
    final sway = _air == _Air.landed
        ? (sin(_t * .9) * 1.4).roundToDouble()
        : (sin(_t * 1.6) * 1.2).roundToDouble();
    final sw = 30.0 - 14 * _lift;
    c.drawOval(Rect.fromLTWH(x0 - sw / 2, g - 3, sw, 5), _shadow);
    final p = _alphaPaint(min(1, (1 - _lift) * 5));
    final y = g - alt;
    if (_air == _Air.landed) _drawCrates(c, x, y, back: true);
    _at(c, env, x - kEnvelopeW / 2 + sway, y - kBasketH - kEnvelopeH + 4, p);
    if (_inSky || _t % 11 < .9) {
      final f = _img['flame${(_t * 9).floor() % 2}'];
      if (f != null) _at(c, f, x - 3 + sway, y - kBasketH - 9, p);
    }
    _at(c, basket, x - kBasketW / 2, y - kBasketH + 1, p);
    if (_air == _Air.landed) _drawCrates(c, x, y, back: false);
  }

  /// Dolan sandıklar sepetin iki yanında: altta ikişer, üstte birer.
  static const _cratePos = [
    (-22.0, 1.0),
    (10.0, 1.0),
    (-33.0, 1.0),
    (21.0, 1.0),
    (-28.0, -7.0),
    (16.0, -7.0),
  ];

  void _drawCrates(Canvas c, double x, double y, {required bool back}) {
    final img = _img['crate'];
    if (img == null) return;
    for (var i = 0; i < _crates && i < _cratePos.length; i++) {
      if ((i >= 4) == back) continue;
      final (dx, dy) = _cratePos[i];
      _at(c, img, x + dx, y - kCrateH + dy, _paint);
    }
  }

  // ── Kamyonet ──

  final _truck = _Mover();

  /// 0 yok, 1 yüklü gidiyor, 2 köy dışında, 3 boş dönüyor, 4 park.
  int _truckState = 0;
  double _truckT = 0;
  int _truckQueue = 0;

  bool get cartRunning => _truckState != 0;

  /// Sipariş teslim edildi: yüklü araba yola çıkar, sonra döner.
  void sendCart(GardenLayout layout) {
    if (!identical(layout, _layout)) _relayout(layout);
    if (_truckState != 0) {
      _truckQueue = 1;
      return;
    }
    _startTruck();
  }

  void _startTruck() {
    _truckState = 1;
    _truckT = 0;
    _truck.go(_grid.route(_truckHome, _entry));
    onSound('door_bell', _truckHome.dx, _truckHome.dy, .35);
  }

  void _moveTruck(double dt, bool snap) {
    if (snap) {
      _truckState = 0;
      _truckQueue = 0;
    }
    if (_truckState == 0) return;
    _truckT += dt;
    switch (_truckState) {
      case 1:
        if (_truckT > .5) _truck.advance(truckSpeed * dt);
        if (_truck.arrived) {
          _truckState = 2;
          _truckT = 0;
        }
      case 2:
        if (_truckT > .9) {
          _truckState = 3;
          _truck.go(_grid.route(_entry, _truckHome));
        }
      case 3:
        _truck.advance(truckSpeed * dt);
        if (_truck.arrived) {
          _truckState = 4;
          _truckT = 0;
          _truck.dir = 0;
        }
      default:
        if (_truckT > .7) {
          _truckState = 0;
          if (_truckQueue > 0) {
            _truckQueue--;
            _startTruck();
          }
        }
    }
  }

  void _drawTruck(Canvas c) {
    final img = _img[_truckState == 1 ? 'truck1' : 'truck0'];
    if (img == null) return;
    final a = switch (_truckState) {
      1 => min(min(1.0, _truckT / .3), _truck.rest / 14),
      3 => min(1.0, _truck.gone / 14),
      _ => 1 - _truckT / .7,
    };
    final x = _truck.x.roundToDouble(), y = _truck.y.roundToDouble() + 3;
    final jolt = _truckState != 4 && (_truck.gone / 7).floor().isEven ? 1 : 0;
    final w = _truck.dir < 2 ? 16.0 : 28.0;
    c.drawRect(Rect.fromLTWH(x - w / 2, y - 1, w, 2), _shadow);
    c.drawImageRect(
        img,
        Rect.fromLTWH(
            _truck.dir * kTruckW + 0.0, 0, kTruckW + 0.0, kTruckH + 0.0),
        Rect.fromLTWH(x - kTruckAnchor.$1, y - kTruckAnchor.$2 - jolt,
            kTruckW + 0.0, kTruckH + 0.0),
        _alphaPaint(a.clamp(0.0, 1.0)));
  }

  // ── Tüccar ──

  final _seller = _Mover();
  final Rect _stallBox = const Rect.fromLTRB(-26, -14, 26, 3);
  _Trade _trade = _Trade.away;
  Offset _stallAt = Offset.zero;
  double _tradeT = 0, _greet = 0, _joy = 0;
  double _cartX = 0, _cartY = 0;
  int _tradeTrip = -1, _soldSeen = 0;

  /// Tabela balonunda gösterilen ürün (işe yarayan > fırsat > ilk kalan).
  String? _signGood;

  static const _openSecs = 1.6, _closeSecs = 1.4, _pullSpeed = 21.0;

  /// Arabanın tüccarın ardında kaldığı uzaklık.
  static const _tow = 25.0;

  /// Tezgâhın kurulduğu nokta (dünya; tekerleklerin bastığı satır).
  Offset get stallSpot => _stallAt;

  bool get _stallUp =>
      _trade == _Trade.opening ||
      _trade == _Trade.open ||
      _trade == _Trade.closing;

  /// Meydana yakın, yolu kapamayan açık yer. Kurulu tezgâh, yerine bir şey
  /// konmadıkça oynamaz.
  void _placeStall(GardenLayout l, Rectangle<int> plaza) {
    final g = l.ground.toDouble();
    if (_trade != _Trade.away &&
        !_blocked(l, _stallBox.shift(_stallAt - Offset(0, g)), paths: false)) {
      return;
    }
    final v = l.village;
    final cx = plaza.left + plaza.width / 2;
    final want = Offset(cx + 66, plaza.top + plaza.height * .8);
    final b = _balloonAt - Offset(0, g);
    // Balon ve ziyaretçilerin beklediği köşeler boş kalsın.
    final keep = [
      Rect.fromLTRB(b.dx - 38, b.dy - 16, b.dx + 38, b.dy + 40),
      Rect.fromLTRB(cx - 42, plaza.top + plaza.height * .5, cx + 42,
          plaza.top + plaza.height + 22),
    ];
    // Önü açık olsun: öndeki ağaç ya da lamba tezgâhı örtmesin.
    bool covered(Offset p) {
      final look = Rect.fromLTRB(p.dx - 22, p.dy - 42, p.dx + 22, p.dy)
          .shift(Offset(0, g));
      for (final it in l.items) {
        if (it.y > p.dy && l.itemRect(it).overlaps(look)) return true;
      }
      return false;
    }

    Offset? scan(bool paths, bool clear) {
      Offset? best;
      var bd = double.infinity;
      for (var y = 72.0; y <= v.h - 14; y += 6) {
        for (var x = 32.0; x <= min(v.w, kLandBaseW) - 32; x += 6) {
          final p = Offset(x, y);
          // Uzaklıkta dikey fark biraz daha pahalı: meydanın hizası yeğ.
          final dx = x - want.dx, dy = (y - want.dy) * 1.3;
          final d = dx * dx + dy * dy;
          if (d >= bd) continue;
          final r = _stallBox.shift(p);
          if (keep.any(r.overlaps) || _blocked(l, r, paths: paths)) continue;
          if (clear && covered(p)) continue;
          bd = d;
          best = p;
        }
      }
      return best;
    }

    final p =
        scan(true, true) ?? scan(true, false) ?? scan(false, false) ?? want;
    _stallAt = p + Offset(0, g);
  }

  /// Tüccarın durduğu yer: tezgâhın hemen arkası.
  Offset get _behind => _stallAt - const Offset(0, 6);

  /// Yerleşim değişti: yoldaki yolunu tazeler, kurulu tezgâh yeni yerinde.
  void _rerouteMerchant() {
    final p = Offset(_seller.x, _seller.y);
    switch (_trade) {
      case _Trade.coming:
        _seller.go(_toStall(p));
      case _Trade.leaving:
        _seller.go(_grid.route(p, _entry));
      case _Trade.away:
        break;
      case _Trade.opening || _Trade.open || _Trade.closing:
        _seller.place(_behind);
        _cartX = _stallAt.dx;
        _cartY = _stallAt.dy;
    }
  }

  List<Offset> _toStall(Offset from) =>
      [..._grid.route(from, _behind), _behind];

  static int _soldOf(FarmMerchant m) {
    var n = 0;
    for (final o in m.offers) {
      if (o.sold) n++;
    }
    return n;
  }

  void _syncMerchant(FarmMerchant? m, int now, bool snap) {
    final here = m != null && m.hereAt(now);
    if (snap) {
      _joy = _greet = 0;
      _trade = _Trade.away;
      _tradeTrip = here ? m.trip : -1;
      if (here) {
        _arrive();
        _seller.advance((now - m.at) / 1000 * _pullSpeed);
        if (_seller.arrived) {
          _trade = _Trade.open;
          _tradeT = 9;
          _cartX = _stallAt.dx;
          _cartY = _stallAt.dy;
        } else {
          _tug();
        }
        _soldSeen = _soldOf(m);
      }
    } else if (here && _trade == _Trade.away) {
      _tradeTrip = m.trip;
      _soldSeen = _soldOf(m);
      _arrive();
    } else if (!here || m.trip != _tradeTrip) {
      if (_trade == _Trade.opening || _trade == _Trade.open) {
        _trade = _Trade.closing;
        _tradeT = 0;
      } else if (_trade == _Trade.coming) {
        _depart();
      }
    }
    if (!here || m.trip != _tradeTrip) return;
    final sold = _soldOf(m);
    if (sold > _soldSeen && _stallUp) {
      _joy = 1.8;
      _puff(_stallAt.dx, _stallAt.dy - 40, 3);
    }
    _soldSeen = sold;
    // İşe yarayan > günün fırsatı > ilk kalan; hepsi satıldıysa balon yok.
    MerchantOffer? pick;
    var rank = -1;
    for (final o in m.offers) {
      final r = o.sold ? -1 : (o.needed ? 2 : (o.deal ? 1 : 0));
      if (r > rank) {
        rank = r;
        pick = o;
      }
    }
    if (pick?.good != _signGood) {
      _signGood = pick?.good;
      if (pick != null) _needGood(pick.good);
    }
  }

  void _arrive() {
    _trade = _Trade.coming;
    _tradeT = 0;
    _seller.go(_toStall(_entry));
    _cartX = _entry.dx;
    _cartY = _entry.dy + 6;
  }

  void _depart() {
    _trade = _Trade.leaving;
    _tradeT = 0;
    _seller.go(_grid.route(Offset(_seller.x, _seller.y), _entry));
  }

  /// Araba, kolu gergin kalacak kadar peşinden sürüklenir.
  void _tug() {
    final dx = _cartX - _seller.x, dy = _cartY - _seller.y;
    final d = sqrt(dx * dx + dy * dy);
    // Uçtan görünüşte araba kısa: arayı kapat.
    final tow = dy.abs() > dx.abs() ? _tow - 7 : _tow;
    if (d <= tow || d == 0) return;
    _cartX = _seller.x + dx / d * tow;
    _cartY = _seller.y + dy / d * tow;
  }

  void _moveMerchant(double dt) {
    if (_trade == _Trade.away) return;
    _tradeT += dt;
    _greet = max(0, _greet - dt);
    _joy = max(0, _joy - dt);
    switch (_trade) {
      case _Trade.coming:
        _seller.advance(_pullSpeed * dt);
        _tug();
        if (_seller.arrived) {
          _trade = _Trade.opening;
          _tradeT = 0;
          onSound('merchant_bell', _stallAt.dx, _stallAt.dy, .8);
        }
      case _Trade.opening:
        final k = min(1.0, dt * 6);
        _cartX += (_stallAt.dx - _cartX) * k;
        _cartY += (_stallAt.dy - _cartY) * k;
        if (_tradeT >= _openSecs) {
          _trade = _Trade.open;
          _tradeT = 0;
          _greet = 1.6;
          _cartX = _stallAt.dx;
          _cartY = _stallAt.dy;
        }
      case _Trade.closing:
        if (_tradeT >= _closeSecs) _depart();
      case _Trade.leaving:
        _seller.advance(_pullSpeed * dt);
        _tug();
        if (_seller.arrived) _trade = _Trade.away;
      case _Trade.open || _Trade.away:
        break;
    }
  }

  void _drawSellerAt(Canvas c, int frame, double x, double y, Paint p) {
    final sheet = _img['v:$kMerchantWho'];
    if (sheet == null) return;
    c.drawImageRect(
        sheet,
        Rect.fromLTWH(
            frame * kVisitorW + 0.0, 0, kVisitorW + 0.0, kVisitorH + 0.0),
        Rect.fromLTWH(x - kVisitorAnchor.$1, y - kVisitorAnchor.$2,
            kVisitorW + 0.0, kVisitorH + 0.0),
        p);
  }

  /// Yolda yürürken.
  void _drawSeller(Canvas c) {
    final m = _seller;
    final p = _alphaPaint(_alpha(m, _trade == _Trade.leaving));
    final x = m.x.roundToDouble(), y = m.y.roundToDouble();
    if (_night) c.drawOval(Rect.fromLTWH(x - 15, y - 9, 30, 15), _lampGlow);
    c.drawRect(Rect.fromLTWH(x - 4, y, 8, 1), _shadow);
    final umb = _raining ? _img['u:$kMerchantWho'] : null;
    if (umb != null && m.dir == 1) _at(c, umb, x - 10, y - 30, p);
    _drawSellerAt(
        c, m.dir * 3 + const [1, 0, 2, 0][(m.gone / 5).floor() % 4], x, y, p);
    if (umb != null && m.dir != 1) _at(c, umb, x - 10, y - 30, p);
    if (_night) {
      final l = _img['lantern'];
      if (l != null) _at(c, l, m.dir == 3 ? x - 9 : x - 8, y - 9, p);
    }
  }

  /// Ardından gelen kapalı araba.
  void _drawCart(Canvas c) {
    final dx = _seller.x - _cartX, dy = _seller.y - _cartY;
    final f = dy.abs() > dx.abs() ? 0 : (dx > 0 ? 1 : 2);
    _drawCartAt(
        c,
        f,
        _cartX.roundToDouble(),
        _cartY.roundToDouble(),
        (_seller.gone / 6).floor().isEven ? 1 : 0,
        _alphaPaint(_alpha(_seller, _trade == _Trade.leaving)));
  }

  void _drawCartAt(Canvas c, int f, double x, double y, int jolt, Paint p) {
    final img = _img['cart'];
    if (img == null) return;
    final w = f == 0 ? 18.0 : 36.0;
    c.drawRect(Rect.fromLTWH(x - w / 2, y - 1, w, 2), _shadow);
    c.drawImageRect(
        img,
        Rect.fromLTWH(f * kCartW + 0.0, 0, kCartW + 0.0, kCartH + 0.0),
        Rect.fromLTWH(x - kCartAnchor.$1, y - kCartAnchor.$2 - jolt,
            kCartW + 0.0, kCartH + 0.0),
        p);
  }

  /// Kurulan, açık ve toplanan tezgâh.
  void _drawStall(Canvas c) {
    // 0 kapalı araba, 1 tente yukarıda.
    final up = switch (_trade) {
      _Trade.opening => (_tradeT / _openSecs).clamp(0.0, 1.0),
      _Trade.closing => (1 - _tradeT / _closeSecs).clamp(0.0, 1.0),
      _ => 1.0,
    };
    final x = _cartX.roundToDouble(), y = _cartY.roundToDouble();
    if (up < .3) {
      _drawSellerAt(c, 0, x, y - 9, _paint);
      _drawCartAt(c, 1, x, y, 0, _paint);
      return;
    }
    final base = _img['stall'];
    // Sakin esinti: ara sıra dalga geçer.
    final gust = _t % 5.2;
    final top =
        _img['awn${gust < 1.8 ? (gust * 5).floor() % kStallTopFrames : 0}'];
    if (base == null || top == null) return;
    if (_night) c.drawOval(Rect.fromLTWH(x - 34, y - 14, 68, 24), _lampGlow);
    c.drawRect(Rect.fromLTWH(x - 20, y - 1, 40, 2), _shadow);
    final left = x - kStallAnchor.$1, tp = y - kStallAnchor.$2;
    final k = (up - .3) / .7;
    final sink = ((1 - k * (2 - k)) * 15).roundToDouble();
    _at(c, top, left, tp + sink, _paint);
    var frame = 0, hop = 0.0;
    if (_joy > 0) {
      hop = (sin(_joy * 9).abs() * 2).roundToDouble();
      frame = visitorCheerFrame(_joy);
    } else if (_trade == _Trade.open) {
      final w = _t % 13;
      frame = _greet > 0 || w > 11.6
          ? visitorWaveFrame(_t)
          : w > 5 && w < 6
              ? 6
              : w > 8 && w < 9
                  ? 9
                  : _t % 3.4 < .14
                      ? 15
                      : 0;
      // Soluk alıp verme.
      if (frame == 0 && !newLook.value && _t % 2.6 < 1.1) hop = -1;
      frame = visitorIdleFrame(_t, frame);
    }
    _drawSellerAt(c, frame, x, y - kStallStand - hop, _paint);
    _at(c, base, left, tp, _paint);
  }

  Rect get _signRect => Rect.fromLTWH(
      _stallAt.dx.roundToDouble() - kBubbleW / 2,
      _stallAt.dy.roundToDouble() -
          kStallAnchor.$2 -
          kBubbleH +
          (sin(_t * 1.8) * 1.2).roundToDouble(),
      kBubbleW + 0.0,
      kBubbleH + 0.0);

  void _drawSign(Canvas c) {
    final img = _img['bubble'], good = _img['g:$_signGood'];
    if (img == null || good == null) return;
    final r = _signRect, p = _alphaPaint(min(1, _tradeT / .3));
    _at(c, img, r.left, r.top, p);
    _at(c, good, r.left + 3, r.top + 2, p);
  }

  bool get _signUp => _trade == _Trade.open && _signGood != null && _joy <= 0;

  // ── Hayvanlar ──

  final _animals = <_Animal>[];
  final _pens = <String, Rect>{};

  void _syncAnimals(GardenLayout l) {
    final keep = <String>{};
    for (final kind in const ['cowShed', 'sheepPen']) {
      for (final it in l.itemsOfKind(kind)) {
        final level = levelOf?.call(it) ?? 1;
        final n = level >= 3 ? 3 : 2;
        final cow = kind == 'cowShed';
        final pen = penArea(kind, level);
        // Hayvanın gövdesi çitin içinde kalsın.
        final mx = min(pen.width / 2, cow ? 12.0 : 10.0);
        final area = Rect.fromLTRB(pen.left + mx, pen.top + pen.height * .35,
            pen.right - mx, pen.bottom);
        _pens[it.uid] = area;
        final foot = Offset(it.x.toDouble(), l.ground + it.y.toDouble());
        for (var i = 0; i < n; i++) {
          keep.add('${it.uid}:$i');
          var a = _animals
              .where((a) => a.uid == it.uid && a.index == i)
              .firstOrNull;
          if (a == null) {
            final k = const [0.0, 1.0, .5][i];
            a = _Animal(it.uid, cow, i, area.left + area.width * k,
                area.top + area.height * const [.9, .1, .5][i])
              ..left = i.isOdd
              ..timer = rng.nextDouble() * 2;
            final me = a;
            me.draw = (c) => _drawAnimal(c, me);
            _animals.add(me);
          }
          a
            ..foot = foot
            ..x = a.x.clamp(area.left, area.right)
            ..y = a.y.clamp(area.top, area.bottom);
        }
      }
    }
    _animals.removeWhere((a) => !keep.contains('${a.uid}:${a.index}'));
  }

  /// Yükseltme yerleşimi değiştirmez: hayvan sayısı arada bir tazelenir.
  double _herdIn = 0;

  void _moveAnimal(_Animal a, double dt, FarmState farm, int now) {
    final job = farm.jobs[a.uid];
    final ready = job != null && job.readyAtTime(now);
    if (!a.ready && ready && _farmSeen && a.index == 0) {
      _puff(a.foot.dx + a.x, a.foot.dy + a.y - 14, 1);
    }
    a.ready = ready;
    a.wool = ready
        ? 2
        : job != null && job.progress(now) > .45
            ? 1
            : 0;
    a.phase += dt;
    a.timer -= dt;
    a.sleeping = _night && a.act != 4;
    if (a.act == 4) {
      if (a.timer <= 0) _rest(a, job != null);
      return;
    }
    if (_night) return;
    switch (a.act) {
      case 1:
        final dx = a.tx - a.x, dy = a.ty - a.y;
        final d = sqrt(dx * dx + dy * dy), step = 5 * dt;
        if (d <= step) {
          a
            ..x = a.tx
            ..y = a.ty;
          _rest(a, job != null);
        } else {
          a
            ..x += dx / d * step
            ..y += dy / d * step;
          if (dx.abs() > .5) a.left = dx < 0;
        }
      default:
        if (a.timer <= 0) _wander(a);
    }
  }

  /// Durunca: işi sürerken çoğu zaman otlar, işi yokken bakınır ya da oturur.
  void _rest(_Animal a, bool fed) {
    final r = rng.nextDouble();
    a
      ..act = fed ? (r < .7 ? 2 : (r < .85 ? 3 : 0)) : (r < .55 ? 0 : 3)
      ..phase = 0
      ..timer = 3 + rng.nextDouble() * 5;
  }

  void _wander(_Animal a) {
    final area = _pens[a.uid];
    if (area == null) return;
    // Her hayvanın kendi derinlik şeridi var; yatayda ötekilere en uzak aday
    // seçilir, üst üste yığılmazlar.
    final lane = const [.9, .1, .5][a.index % 3];
    var best = -1.0;
    for (var k = 0; k < 8; k++) {
      final x = area.left + rng.nextDouble() * area.width;
      final y = area.top +
          (lane + (rng.nextDouble() - .5) * .3).clamp(0.0, 1.0) * area.height;
      var near = 40.0;
      for (final o in _animals) {
        if (o.uid != a.uid || identical(o, a)) continue;
        final ox = o.act == 1 ? o.tx : o.x, oy = o.act == 1 ? o.ty : o.y;
        near = min(near, (ox - x).abs() + (oy - y).abs());
      }
      if (near > best) {
        best = near;
        a
          ..tx = x
          ..ty = y;
      }
    }
    a
      ..act = 1
      ..phase = 0;
  }

  void _drawAnimal(Canvas c, _Animal a) {
    final img = _img[a.cow
        ? 'cow:${a.index % kCowCoats}:${a.ready}'
        : 'sheep:${a.index % kSheepCoats}:${a.wool}'];
    if (img == null) return;
    final f = a.sleeping
        ? 6
        : switch (a.act) {
            1 => 1 + (a.phase * 4).floor() % 2,
            2 => 3 + (a.phase * 2.5).floor() % 2,
            3 => 5,
            4 => 7,
            _ => 0,
          };
    final (w, h, anchor) =
        a.cow ? (kCowW, kCowH, kCowAnchor) : (kSheepW, kSheepH, kSheepAnchor);
    final x = (a.foot.dx + a.x).roundToDouble();
    final y = (a.foot.dy + a.y).roundToDouble();
    final sw = a.cow ? 16.0 : 12.0;
    c.drawRect(Rect.fromLTWH(x - sw / 2, y, sw, 1), _shadow);
    final ax = a.left ? w - 1 - anchor.$1 : anchor.$1;
    c.drawImageRect(
        img,
        Rect.fromLTWH(
            ((a.left ? kAnimalFrames : 0) + f) * w + 0.0, 0, w + 0.0, h + 0.0),
        Rect.fromLTWH(x - ax, y - anchor.$2, w + 0.0, h + 0.0),
        _paint);
    if (a.cow && a.ready && a.index == 0) {
      final churn = _img['churn'], pen = _pens[a.uid];
      if (churn != null && pen != null) {
        _at(c, churn, (a.foot.dx + pen.right + 2).roundToDouble(),
            (a.foot.dy + pen.bottom - kChurnH + 1).roundToDouble(), _paint);
      }
    }
    if (a.sleeping && a.index == 0) {
      final k = (_t * .4) % 1;
      final z = _img['zz${k < .5 ? 0 : 1}'];
      if (z != null) {
        _at(c, z, x + (a.left ? -kSleepZW - 4 : 5) + (k * 3).roundToDouble(),
            y - h - kSleepZH + 4 - (k * 5).roundToDouble(), _paint);
      }
    }
  }

  // ── Kalpler ──

  final _hearts = <_Heart>[];

  void _puff(double x, double y, int n) {
    for (var i = 0; i < n && _hearts.length < 14; i++) {
      _hearts.add(_Heart(x + (i - (n - 1) / 2) * 6, y - (i.isOdd ? 3 : 0),
          rng.nextDouble() * 6.28));
    }
  }

  void _drawHearts(Canvas c) {
    final img = _img['heart'];
    if (img == null) return;
    for (final h in _hearts) {
      _at(
          c,
          img,
          (h.x - 3 + sin(h.t * 4 + h.drift) * 2).roundToDouble(),
          (h.y - h.t * 14).roundToDouble(),
          _alphaPaint(min(1, (1.2 - h.t) * 3)));
    }
  }

  // ── Çizim ──

  static void _at(Canvas c, Image img, double x, double y, Paint p) =>
      c.drawImage(img, Offset(x, y), p);

  static Paint _alphaPaint(double a) {
    if (a >= 1) return _paint;
    return _fade..color = Color.fromRGBO(0, 0, 0, max(0, a));
  }

  final _list = <(double, void Function(Canvas))>[];
  late final void Function(Canvas) _balloonDraw = _drawBalloon;
  late final void Function(Canvas) _truckDraw = _drawTruck;
  late final void Function(Canvas) _heartsDraw = _drawHearts;
  late final void Function(Canvas) _sellerDraw = _drawSeller;
  late final void Function(Canvas) _cartDraw = _drawCart;
  late final void Function(Canvas) _stallDraw = _drawStall;
  late final void Function(Canvas) _signDraw = _drawSign;

  /// Derinlik sırasına katılacak çizimler: (dünya y'si, çizim).
  Iterable<(double, void Function(Canvas))> drawables(GardenTime t) {
    _list.clear();
    if (_layout == null) return _list;
    for (final a in _animals) {
      if (isLifted?.call(a.uid) ?? false) continue;
      // Yapının hemen önünde, kendi aralarında ayak sırasıyla.
      _list.add((a.foot.dy + .01 + (a.y + 60) * .0005, a.draw));
    }
    for (final a in _visitors) {
      _list.add((a.y, a.draw));
      if (a.mood == _Mood.waiting) _list.add((1e6, a.bubble));
    }
    if (_air == _Air.landed) _list.add((_balloonAt.dy, _balloonDraw));
    if (_truckState != 0 && _truckState != 2) {
      _list.add((_truck.y + 3, _truckDraw));
    }
    if (_stallUp) {
      _list.add((_cartY, _stallDraw));
      if (_signUp) _list.add((1e6, _signDraw));
    } else if (_trade != _Trade.away) {
      _list.add((_cartY, _cartDraw));
      _list.add((_seller.y, _sellerDraw));
    }
    if (_hearts.isNotEmpty) _list.add((1e6 + 1, _heartsDraw));
    return _list;
  }

  /// Her şeyin üstünde (havadaki balon).
  void paintSky(Canvas canvas, GardenTime t) {
    if (_inSky) _drawBalloon(canvas);
  }

  // ── Dokunma ──

  double _pokedAt = -9;

  /// Dünya noktasında ne var (öndeki kazanır); yoksa null.
  FarmLifeHit? hit(Offset p) {
    // Konuşma balonları her şeyin üstünde.
    _Visitor? v;
    for (final a in _visitors) {
      if (a.mood == _Mood.waiting && _bubbleRect(a).inflate(1).contains(p)) {
        v = a;
      }
    }
    if (v == null && _signUp && _signRect.inflate(1).contains(p)) {
      return const MerchantHit();
    }
    var depth = v == null ? double.negativeInfinity : double.infinity;
    if (v == null) {
      for (final a in _visitors) {
        if (a.here &&
            a.y > depth &&
            Rect.fromLTRB(a.x - 9, a.y - 24, a.x + 9, a.y + 3).contains(p)) {
          v = a;
          depth = a.y;
        }
      }
    }
    _Animal? an;
    for (final a in _animals) {
      final d = a.foot.dy + a.y * .0005;
      final x = a.foot.dx + a.x, y = a.foot.dy + a.y;
      if (d > depth &&
          Rect.fromLTRB(x - 11, y - 15, x + 11, y + 2).contains(p)) {
        an = a;
        depth = d;
      }
    }
    if (_air == _Air.landed && _balloonAt.dy > depth) {
      final b = _balloonAt;
      final basket = Rect.fromLTRB(b.dx - 13, b.dy - 24, b.dx + 13, b.dy + 3);
      final top = b.dy - kBasketH - kEnvelopeH + 26;
      final e = (p - Offset(b.dx, top)).distance <= 21;
      final crates = _crates > 0 &&
          Rect.fromLTRB(b.dx - 34, b.dy - 16, b.dx + 34, b.dy + 3).contains(p);
      if (basket.contains(p) || e || crates) return const BalloonHit();
    }
    if (_trade != _Trade.away && _cartY > depth && _onMerchant(p)) {
      if (_trade == _Trade.open) _greet = 1.2;
      return const MerchantHit();
    }
    if (an != null) {
      _poke(an);
      return AnimalHit(an.uid);
    }
    if (v != null) {
      if (v.mood == _Mood.waiting) v.wave = 1.2;
      return VisitorHit(v.slot);
    }
    return null;
  }

  bool _onMerchant(Offset p) {
    final x = _cartX, y = _cartY;
    if (_stallUp) {
      return Rect.fromLTRB(x - 24, y - 46, x + 24, y + 3).contains(p);
    }
    return Rect.fromLTRB(x - 20, y - 26, x + 20, y + 3).contains(p) ||
        Rect.fromLTRB(
                _seller.x - 9, _seller.y - 24, _seller.x + 9, _seller.y + 3)
            .contains(p);
  }

  void _poke(_Animal a) {
    if (_t - _pokedAt < .4) return;
    _pokedAt = _t;
    final x = a.foot.dx + a.x, y = a.foot.dy + a.y;
    a
      ..act = 4
      ..timer = 1.8
      ..phase = 0
      ..sleeping = false;
    _puff(x, y - 16, 2);
    onSound('heart_pop', x, y, .8);
    onSound(a.cow ? 'cow_moo' : 'sheep_baa', x, y, 1);
  }

  @visibleForTesting
  Offset? debugVisitor(int slot) {
    for (final a in _visitors) {
      if (a.slot == slot) return Offset(a.x, a.y);
    }
    return null;
  }

  @visibleForTesting
  String? debugMood(int slot) =>
      _visitors.where((a) => a.slot == slot).firstOrNull?.mood.name;

  @visibleForTesting
  (String state, Offset at, Offset cart, String? sign) get debugMerchant => (
        _trade.name,
        Offset(_seller.x, _seller.y),
        Offset(_cartX, _cartY),
        _signUp ? _signGood : null
      );

  @visibleForTesting
  List<(String uid, String kind, Offset foot)> debugAnimals() => [
        for (final a in _animals)
          (a.uid, a.cow ? 'cowShed' : 'sheepPen', a.foot + Offset(a.x, a.y)),
      ];

  void dispose() {
    _disposed = true;
    for (final i in _img.values) {
      i.dispose();
    }
    for (final (_, i) in _trash) {
      i.dispose();
    }
    _img.clear();
    _trash.clear();
  }
}
