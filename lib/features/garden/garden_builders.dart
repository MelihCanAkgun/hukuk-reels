// Aşk Bahçesi ustaları (Clash of Clans'taki inşaatçılar gibi): ikinizin birer
// ustası var. Yükseltme başlayınca başlatan oyuncunun ustası kulübeden çıkıp
// iskeleye yürür, inşaat bitene kadar çekiç sallar; bitince sevinip kulübesine
// döner. Boştayken kulübenin önünde çay içer, gece uyuklar.
// Çizimler: garden_builders_art.dart.

import 'dart:math';

import 'garden_items.dart';
import 'garden_world.dart';

/// Ustanın ne yaptığı.
enum BuilderState { home, walk, work, cheer }

class GardenBuilder {
  GardenBuilder(this.who);

  /// 0: oyuncu 1'in (pembe baretli) ustası, 1: oyuncu 2'nin (mavi baretli).
  final int who;
  double x = 0, y = 0;
  double tx = 0, ty = 0;
  BuilderState state = BuilderState.home;

  /// Çalıştığı (ya da yürüdüğü) eşyanın uid'si.
  String? site;
  bool faceLeft = false;

  /// garden_builders_art.dart kareleri: 0 duruş, 1-2 yürüyüş, 3-4 çekiç,
  /// 5 çay molası, 6 sevinç, 7 uyku, 8 şemsiyeyle duruş, 9-10 şemsiyeyle
  /// yürüyüş.
  int frame = 0;
  double phase = 0, timer = 0;

  /// Sevinç bitince işine dönecek (dokunma sonrası).
  bool resume = false;

  /// Kötü havada kulübenin içinde (görünmez, dokunulmaz).
  bool inside = false;

  bool get sleeping => frame == 7;
}

/// Bir inşaat işi: eşyanın uid'si, ayak noktası ve ayak izi genişliği.
typedef BuilderJob = ({String uid, int x, int y, int width, int player});

class GardenBuilders {
  GardenBuilders(this.rng);

  final Random rng;
  final builders = [GardenBuilder(0), GardenBuilder(1)];

  /// Çekiç inişi (ses ve kıvılcım için).
  void Function(GardenBuilder b, double x, double y)? onHammer;

  /// İş bitti, usta seviniyor.
  void Function(GardenBuilder b)? onCheer;

  Point<int>? _hut;
  double _clock = 0;

  /// Yağmur ve tipi şiddeti (0..1, garden_weather.dart).
  double rain = 0, storm = 0;

  bool get _wet => rain > .05;
  bool get _shelter => _wet || storm > .05;

  /// Kulübenin önü (ustaların dinlendiği yer); kulübe yoksa evin önü.
  Point<int> get hut => _hut ?? _cottage;
  Point<int> _cottage = const Point(140, 140);

  /// Kulübe yoksa sığınacak yer de yok: ustalar yağmurda dışarıda kalır.
  bool get _canShelter => _hut != null;

  static const walkSpeed = 22.0;

  void relayout(GardenLayout l, {bool reset = false}) {
    GardenItem? h;
    for (final it in l.items) {
      if (it.kind == 'builderHut') {
        h = it;
        break;
      }
    }
    _hut = h == null ? null : Point(h.x, l.worldY(h.y) + 4);
    _cottage = Point(l.village.cottageX + 19, l.ground + 10);
    for (final b in builders) {
      if (reset || (b.x == 0 && b.y == 0)) {
        final p = _homeSpot(b);
        b
          ..x = p.x
          ..y = p.y
          ..tx = p.x
          ..ty = p.y
          ..state = BuilderState.home;
      } else if (b.state == BuilderState.home ||
          (b.state == BuilderState.walk && b.site == null)) {
        // Kulübe taşındıysa ustalar (eve dönmekte olanlar da) yeni yerine
        // geçer, yürüyerek.
        final p = _homeSpot(b);
        if ((b.x - p.x).abs() + (b.y - p.y).abs() > 2) _walkTo(b, p, null);
      }
    }
  }

  Point<double> _homeSpot(GardenBuilder b) =>
      Point(hut.x + (b.who == 0 ? -15.0 : 15.0), hut.y + 0.0);

  /// İş yerinde durulacak nokta: eşyanın yanında, ustaya göre sağ ya da sol.
  Point<double> _siteSpot(BuilderJob j, GardenBuilder b, bool other) {
    final side = (b.who == 0) != other ? -1 : 1;
    return Point(j.x + side * (j.width / 2 + 5), j.y + 1.0);
  }

  void _walkTo(GardenBuilder b, Point<double> p, String? site) {
    b
      ..inside = false
      ..tx = p.x
      ..ty = p.y
      ..site = site
      ..state = BuilderState.walk
      ..faceLeft = p.x < b.x;
  }

  /// İnşaat bitti (ya da altınla hızlandırıldı): o işteki usta sevinir.
  void finish(String uid) {
    for (final b in builders) {
      if (b.site != uid) continue;
      b
        ..state = BuilderState.cheer
        ..resume = false
        ..timer = 2.4
        ..phase = 0
        ..frame = 6;
      onCheer?.call(b);
    }
  }

  /// [jobs]: süren inşaatlar. Her işe bir usta: önce işi başlatanın ustası,
  /// o meşgulse öteki.
  void update(double dt, GardenTime t, List<BuilderJob> jobs) {
    _clock += dt;
    _assign(jobs);
    for (final b in builders) {
      switch (b.state) {
        case BuilderState.walk:
          _walk(b, dt);
        case BuilderState.work:
          _work(b, dt, jobs);
        case BuilderState.cheer:
          b.phase += dt;
          b.timer -= dt;
          b.frame = (b.phase * 4).floor().isEven ? 6 : 0;
          if (b.timer <= 0) {
            if (b.resume && b.site != null) {
              b
                ..state = BuilderState.work
                ..timer = 3;
            } else {
              _walkTo(b, _homeSpot(b), null);
            }
            b.resume = false;
          }
        case BuilderState.home:
          _rest(b, dt, t);
      }
    }
  }

  void _assign(List<BuilderJob> jobs) {
    final uids = {for (final j in jobs) j.uid};
    // İşi kalmayan (eşya çantaya kaldırıldı vb.) usta eve döner.
    for (final b in builders) {
      if (b.site != null &&
          !uids.contains(b.site) &&
          b.state != BuilderState.cheer) {
        _walkTo(b, _homeSpot(b), null);
      }
    }
    for (final j in jobs) {
      if (builders.any((b) => b.site == j.uid)) continue;
      final pref = (j.player - 1).clamp(0, 1);
      GardenBuilder? free(int who) {
        final b = builders[who];
        return b.site == null && b.state != BuilderState.cheer ? b : null;
      }

      final b = free(pref) ?? free(1 - pref);
      if (b == null) continue;
      _walkTo(b, _siteSpot(j, b, b.who != pref), j.uid);
    }
  }

  void _walk(GardenBuilder b, double dt) {
    final dx = b.tx - b.x, dy = b.ty - b.y;
    final d = sqrt(dx * dx + dy * dy);
    final step = walkSpeed * dt;
    b.phase += dt;
    if (d <= step) {
      b
        ..x = b.tx
        ..y = b.ty
        ..phase = 0;
      if (b.site != null) {
        b
          ..state = BuilderState.work
          ..timer = 4 + rng.nextDouble() * 4;
      } else {
        b
          ..state = BuilderState.home
          ..timer = 0;
      }
      return;
    }
    b
      ..x += dx / d * step
      ..y += dy / d * step
      ..faceLeft = dx < 0
      ..frame = (b.phase * 6).floor().isEven ? (_wet ? 9 : 1) : (_wet ? 10 : 2);
  }

  void _work(GardenBuilder b, double dt, List<BuilderJob> jobs) {
    BuilderJob? job;
    for (final j in jobs) {
      if (j.uid == b.site) job = j;
    }
    if (job == null) return;
    // Eşya taşındıysa yeni yerine yürür.
    final other = b.who != (job.player - 1).clamp(0, 1);
    final spot = _siteSpot(job, b, other);
    if ((spot.x - b.x).abs() + (spot.y - b.y).abs() > 3) {
      _walkTo(b, spot, job.uid);
      return;
    }
    b.faceLeft = job.x < b.x;
    b.timer -= dt;
    if (b.timer < 0) {
      // Kısa soluklanma: çekici omzuna alıp bekler (yağmurda şemsiyesini
      // açar).
      b.frame = _wet ? 8 : 0;
      if (b.timer < -1.6) b.timer = 4 + rng.nextDouble() * 5;
      return;
    }
    final before = b.phase;
    b.phase += dt;
    const beat = .46;
    final f = (b.phase % beat) < beat * .62 ? 3 : 4;
    final hit = (before % beat) < beat * .62 && f == 4;
    b.frame = f;
    if (hit) {
      final hx = b.x + (b.faceLeft ? -5 : 5);
      onHammer?.call(b, hx, b.y - 5);
    }
  }

  void _rest(GardenBuilder b, double dt, GardenTime t) {
    // Yağmurda ve tipide kulübeye girerler.
    b.inside = _shelter && _canShelter;
    if (b.inside) return;
    if (_wet) {
      b
        ..faceLeft = b.who == 1
        ..frame = 8; // kulübe yok: şemsiyesini açıp bekler
      return;
    }
    b.faceLeft = b.who == 1; // birbirlerine dönük otururlar
    if (t.night) {
      b.frame = 7;
      return;
    }
    // Çay molası; arada kalkıp gerinir.
    final k = (_clock * .2 + b.who * 1.7) % 9;
    b.frame = k < 7.5 ? 5 : 0;
  }

  /// [x],[y] dünya noktasına yakın usta (dokunma için).
  GardenBuilder? at(double x, double y) {
    for (final b in builders) {
      if (b.inside) continue;
      if ((b.x - x).abs() <= 7 && y <= b.y + 2 && y >= b.y - 16) return b;
    }
    return null;
  }

  /// Usta dokunulunca el sallayıp sevinir; çalışıyorsa sonra işine döner.
  void poke(GardenBuilder b) {
    if (b.state == BuilderState.walk || b.state == BuilderState.cheer) return;
    b
      ..resume = b.state == BuilderState.work
      ..state = BuilderState.cheer
      ..timer = 1.2
      ..phase = 0;
  }
}
