import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/widgets/pressable.dart';
import 'garden_audio.dart';
import 'garden_cat.dart';
import 'garden_extras.dart' show kFruitTreeAnchor;
import 'garden_gifts.dart';
import 'garden_life.dart';
import 'garden_props.dart' show kLampW, kLampH;
import 'garden_world.dart';

Route<void> _fade(Widget page) => PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    );

Future<void> openGarden(BuildContext context) =>
    Navigator.of(context).push(_fade(const GardenScreen()));

const _ink = Color(0xFF3A1F12);

/// Dokunulabilir bir nesne: dünya dikdörtgeni, derinliği (ayak hizası; üst
/// üste binenlerde önde olan kazanır) ve dokunulan noktayla tepkisi.
class _Spot {
  const _Spot(this.rect, this.depth, this.onTap);
  final Rect rect;
  final double depth;
  final void Function(Offset p) onTap;
}

/// Aşk Bahçesi: hediyelerin bitki olarak açtığı, gerçek saate ve mevsime
/// göre değişen piksel bahçe. Dünya kaydırılır ve iki parmakla
/// yakınlaştırılır; neredeyse her nesne dokununca ses ve hareketle karşılık
/// verir. Hareket 30 kare/sn adımlarla çizilir.
class GardenScreen extends StatefulWidget {
  const GardenScreen(
      {super.key, this.clock = DateTime.now, this.gifts, this.random});

  final DateTime Function() clock;
  final List<GardenGift>? gifts;
  final Random? random;

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _repaint = ValueNotifier<int>(0);
  final _cam = ValueNotifier<int>(0);
  late final List<GardenGift> _gifts = widget.gifts ?? visibleGardenGifts();
  late final Random _rng = widget.random ?? Random();
  late GardenTime _time = GardenTime.at(widget.clock());
  late final _fx = _GardenFx(_rng);
  late final _audio = GardenAudio(_rng);
  late final _life = GardenLife(
      _rng,
      (name, x, y, gain) => _audio.play(name,
          x: x, y: y, gain: gain, rate: _audio.vary(), duck: false));
  late final GardenLayout _layout = GardenLayout(_gifts.length);
  late final GardenCat _cat = GardenCat(_layout, rng: _rng);
  GardenArt? _art;
  List<_Spot> _spots = const [];
  Timer? _clockTimer;
  ModalRoute<Object?>? _route;
  int _loadId = 0, _frame = -1;
  Duration _last = Duration.zero;
  double _elapsed = 0;
  CatPose? _lastPose;
  final _later = <(double, VoidCallback)>[];

  /// Patilerin yere değdiği yürüyüş kareleri (yandan, arkadan, önden).
  static const _stepPoses = {
    CatPose.walk0,
    CatPose.walk4,
    CatPose.up0,
    CatPose.up4,
    CatPose.down0,
    CatPose.down4,
  };

  // Kamera: ekran = dünya * _u + _pan (mantıksal piksel).
  double _u = 0, _dpr = 1;
  Offset _pan = Offset.zero;
  Size _view = Size.zero;
  double _gu = 0;
  Offset _gWorld = Offset.zero, _focal = Offset.zero;
  int _gPointers = 0;
  Offset _fling = Offset.zero;
  double _snapT = -1, _snapFrom = 0, _snapTo = 0;
  static bool _hintSeen = false;
  bool _hint = !_hintSeen;

  @override
  void initState() {
    super.initState();
    _hintSeen = true;
    _fx.relayout(_layout);
    _life.relayout(_layout);
    _audio.load();
    _load();
    _ticker.start();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final now = GardenTime.at(widget.clock());
      if (now != _time) {
        _time = now;
        _load();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  /// Tabela yazıları (hediye başına bir kez dizilir) ve başlık.
  final _texts = <int, ui.Paragraph>{};
  ui.Paragraph? _titleText;
  bool? _titleDark;

  ui.Paragraph _para(String text, double size, Color color) {
    final b = ui.ParagraphBuilder(ui.ParagraphStyle(
        textAlign: TextAlign.center,
        fontFamily: 'PixelifySans',
        fontSize: size,
        height: 1.05))
      ..pushStyle(ui.TextStyle(
          color: color,
          fontFamily: 'PixelifySans',
          fontSize: size,
          height: 1.05))
      ..addText(text);
    final p = b.build()..layout(const ui.ParagraphConstraints(width: 600));
    return p
      ..layout(ui.ParagraphConstraints(
          width: p.maxIntrinsicWidth.ceilToDouble() + 1));
  }

  ui.Paragraph _plaqueText(int i) =>
      _texts[i] ??= _para('${_gifts[i].title}\n${_gifts[i].date}', 10, _ink);

  ui.Paragraph _title(bool dark) {
    final t = _titleText;
    if (t != null && _titleDark == dark) return t;
    t?.dispose();
    _titleDark = dark;
    return _titleText =
        _para('AŞK BAHÇESİ', 20, dark ? const Color(0xFFFFE9C2) : _ink);
  }

  @override
  void dispose() {
    for (final p in _texts.values) {
      p.dispose();
    }
    _titleText?.dispose();
    _ticker.dispose();
    _clockTimer?.cancel();
    _audio.dispose();
    _art?.dispose();
    _repaint.dispose();
    _cam.dispose();
    super.dispose();
  }

  void _load() {
    final id = ++_loadId;
    GardenArt.load(_layout, _time).then((art) {
      if (!mounted || id != _loadId) {
        art.dispose();
        return;
      }
      final old = _art;
      setState(() {
        _art = art;
        _spots = _buildSpots(_layout, art.time);
      });
      // Eski görüntüler bu karede hâlâ çizilebilir; sonra bırakılır.
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    });
  }

  void _after(double seconds, VoidCallback f) =>
      _later.add((_elapsed + seconds, f));

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = now;
    _elapsed += dt;
    if (_art == null) return;
    final cat = _cat;
    cat.update(dt, cozy: _time.winter || _time.dark);
    _fx.update(dt, _time, cat);
    _life.update(dt, _time, cat.x, cat.y, catVisible: cat.visible);
    _audio.update(dt, _time, _layout, active: _route?.isCurrent ?? true);
    // Kedinin adımları: patiler yere değdiği karelerde, çok kısık.
    final pose = cat.pose;
    if (pose != _lastPose &&
        cat.state == CatState.walk &&
        _stepPoses.contains(pose) &&
        _audio.view.inflate(8).contains(Offset(cat.x, cat.y))) {
      _audio.step(cat.x, cat.y, snow: _time.winter);
    }
    _lastPose = pose;
    if (_later.isNotEmpty) {
      final due = _later.where((e) => e.$1 <= _elapsed).toList();
      _later.removeWhere((e) => e.$1 <= _elapsed);
      for (final e in due) {
        e.$2();
      }
    }
    _camStep(dt);
    if (_hint && _elapsed > 6) setState(() => _hint = false);
    final f = (_elapsed * 30).floor();
    if (f != _frame) {
      _frame = f;
      _repaint.value = f;
    }
  }

  // ── Kamera ──

  double get _minU => max(_view.width / _layout.w, _view.height / _layout.h);
  double get _maxU => max(_minU * 1.6, min(_view.width, _view.height) / 44);

  /// Birimi tam sayı fiziksel piksele yuvarlar: kareler keskin ve eşit.
  double _crisp(double u) {
    final k = max(1, (u * _dpr).round()) / _dpr;
    return k < _minU - 1e-6 ? (_minU * _dpr).ceil() / _dpr : k;
  }

  Offset _clamp(Offset p, double u) {
    double c(double v, double size, double view) =>
        size <= view ? (view - size) / 2 : v.clamp(view - size, 0.0);
    return Offset(c(p.dx, _layout.w * u, _view.width),
        c(p.dy, _layout.h * u, _view.height));
  }

  void _setView(Size size, double dpr) {
    if (size == _view && dpr == _dpr && _u > 0) return;
    final center =
        _u > 0 ? (Offset(_view.width / 2, _view.height / 2) - _pan) / _u : null;
    _view = size;
    _dpr = dpr;
    if (size.isEmpty) return;
    if (center == null) {
      // İlk açılış: tarla ekranı enine doldurur, başlık görünür.
      _u = _crisp(max(_minU, min(size.width / 124, size.height / 110)));
      _pan = _clamp(Offset(size.width / 2 - (_layout.ox + 60) * _u, 0), _u);
    } else {
      // Ekran döndü: ortadaki nokta ortada kalır.
      _u = _crisp(_u.clamp(_minU, _maxU));
      _pan = _clamp(Offset(size.width / 2, size.height / 2) - center * _u, _u);
    }
    _syncView();
  }

  void _syncView() {
    if (_u <= 0) return;
    _audio.view = Rect.fromLTWH(
        -_pan.dx / _u, -_pan.dy / _u, _view.width / _u, _view.height / _u);
  }

  void _camChanged() {
    _syncView();
    _cam.value++;
  }

  Matrix4 get _matrix {
    final x = (_pan.dx * _dpr).round() / _dpr;
    final y = (_pan.dy * _dpr).round() / _dpr;
    return Matrix4(_u, 0, 0, 0, 0, _u, 0, 0, 0, 0, 1, 0, x, y, 0, 1);
  }

  void _scaleStart(ScaleStartDetails d) {
    _fling = Offset.zero;
    _snapT = -1;
    _gu = _u;
    _focal = d.localFocalPoint;
    _gWorld = (d.localFocalPoint - _pan) / _u;
    _gPointers = d.pointerCount;
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount != _gPointers) {
      // Parmak eklendi ya da kalktı: sıçramasın diye yeniden başla.
      _gPointers = d.pointerCount;
      _gu = _u / (d.scale == 0 ? 1 : d.scale);
      _gWorld = (d.localFocalPoint - _pan) / _u;
    }
    final u = (_gu * d.scale).clamp(_minU * .9, _maxU * 1.1);
    _u = u;
    _focal = d.localFocalPoint;
    _pan = _clamp(d.localFocalPoint - _gWorld * u, u);
    if (_hint) setState(() => _hint = false);
    _camChanged();
  }

  void _scaleEnd(ScaleEndDetails d) {
    if ((_u - _gu).abs() < 1e-3 && d.pointerCount == 0) {
      _fling = d.velocity.pixelsPerSecond;
    }
    _snapZoom(_focal);
  }

  void _snapZoom(Offset focal) {
    final target = _crisp(_u.clamp(_minU, _maxU));
    if ((target - _u).abs() < 1e-4) return;
    _snapFrom = _u;
    _snapTo = target;
    _snapT = 0;
    _focal = focal;
  }

  void _wheel(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final w = (e.localPosition - _pan) / _u;
    _u = (_u * exp(-e.scrollDelta.dy / 400)).clamp(_minU, _maxU);
    _pan = _clamp(e.localPosition - w * _u, _u);
    _snapZoom(e.localPosition);
    _camChanged();
  }

  void _camStep(double dt) {
    var changed = false;
    if (_snapT >= 0) {
      _snapT = min(1, _snapT + dt / .2);
      final e = 1 - pow(1 - _snapT, 3);
      final w = (_focal - _pan) / _u;
      _u = _snapFrom + (_snapTo - _snapFrom) * e;
      _pan = _clamp(_focal - w * _u, _u);
      if (_snapT >= 1) _snapT = -1;
      changed = true;
    }
    if (_fling.distance > 12) {
      final before = _pan;
      _pan = _clamp(_pan + _fling * dt, _u);
      final moved = _pan - before;
      _fling = Offset(moved.dx.abs() < 1e-3 ? 0 : _fling.dx,
              moved.dy.abs() < 1e-3 ? 0 : _fling.dy) *
          exp(-4.2 * dt);
      changed = true;
    } else {
      _fling = Offset.zero;
    }
    if (changed) _camChanged();
  }

  // ── Dokunuşlar ──

  void _sfx(String name, num x, num y, {double gain = 1, double rate = 1}) =>
      _audio.play(name,
          x: x.toDouble(),
          y: y.toDouble(),
          gain: gain,
          rate: rate * _audio.vary(.04));

  void _tap(Offset p) {
    if (_art == null) return;
    final l = _layout, cat = _cat;
    if (_life.tap(p.dx, p.dy)) return;
    var best = double.negativeInfinity;
    VoidCallback? act;
    void consider(double depth, VoidCallback f) {
      if (depth > best) {
        best = depth;
        act = f;
      }
    }

    // Kedi bir tabelanın önündeyse önce kedi, arkasındaysa tabela.
    for (var i = 0; i < _gifts.length; i++) {
      final r = l.plaque(i);
      if (r.inflate(1).contains(p)) consider(r.bottom + 2, () => _openGift(i));
    }
    if (cat.hits(p.dx, p.dy)) consider(cat.y, _tapCat);
    for (final s in _spots) {
      if (s.rect.contains(p)) consider(s.depth, () => s.onTap(p));
    }
    final a = act;
    if (a != null) {
      a();
    } else {
      _groundTap(p);
    }
  }

  void _tapCat() {
    final cat = _cat;
    final wasAsleep = cat.sleeping;
    cat.tap();
    if (wasAsleep || cat.state == CatState.roll) {
      _sfx('purr', cat.x, cat.y);
      if (!wasAsleep) _fx.hearts(cat.x, cat.y - 14, 3);
    } else {
      _sfx('meow${1 + _rng.nextInt(3)}', cat.x, cat.y, rate: _audio.vary(.07));
    }
    _fx.hearts(cat.x, cat.y - 20, 3);
  }

  /// Boş çimene dokunuldu: kedi oraya gelir.
  void _groundTap(Offset p) {
    final l = _layout;
    if (p.dy < l.ground + 6 || l.inPond(p.dx, p.dy)) return;
    final to = Point(p.dx.round().clamp(6, l.w - 6),
        p.dy.round().clamp(l.ground + 8, l.h - 4));
    if (_cat.callTo(to)) _fx.mark(p.dx, p.dy);
  }

  void _openGift(int i) {
    final base = _layout.plantBase(i);
    _fx.hearts(base.x.toDouble(), base.y - 20.0, 5);
    _fx.wiggle(i);
    // Senkron: hediyenin şarkısı dokunuşun içinde başlamalı (web/iOS).
    _gifts[i].open(context);
  }

  static const _snowBits = [
    Color(0xFFFFFFFF),
    Color(0xFFE2ECF8),
    Color(0xFFC3D3EA)
  ];

  List<Color> _leafBits(GardenTime t) => switch (t.season) {
        GardenSeason.winter => _snowBits,
        GardenSeason.spring => const [
            Color(0xFFFFC2DA),
            Color(0xFFFFFFFF),
            Color(0xFF8AD668)
          ],
        GardenSeason.summer => const [
            Color(0xFF5FA84A),
            Color(0xFF8CD66A),
            Color(0xFF3D7F2E)
          ],
        GardenSeason.autumn => const [
            Color(0xFFE08A2E),
            Color(0xFFC9452A),
            Color(0xFFF2B33A)
          ],
      };

  List<_Spot> _buildSpots(GardenLayout l, GardenTime t) {
    final s = <_Spot>[];
    void add(Rect r, num depth, void Function(Offset p) f) =>
        s.add(_Spot(r, depth.toDouble(), f));

    // Gece gökyüzü: kayan yıldız.
    if (t.night) {
      add(Rect.fromLTWH(0, 0, l.w + 0, l.horizon - 12.0), -10, (p) {
        _fx.shootingStar(p.dx, p.dy);
        _sfx('gift_sparkle', p.dx, p.dy, gain: .5, rate: 1.1);
      });
    }
    // Başlık tabelası: iplerinde sallanır.
    final to = l.titleOrigin;
    add(Rect.fromLTWH(to.x + 0, to.y + 0, 62, 17), -1, (_) {
      _fx.swing('title');
      _sfx('sign_creak', l.title.center.dx, l.title.center.dy);
      if (t.winter) {
        _fx.burst(l.title.center.dx, l.title.top - 1, 10, _snowBits,
            spread: 30, up: 0);
      }
      if (t.christmas) _fx.twinkle();
    });
    // Çit: tahta tıkırtısı; Noel'de ampuller dalga dalga yanar.
    add(Rect.fromLTWH(0, l.horizon - 1.0, l.w + 0, 14), l.horizon, (p) {
      if (t.christmas && p.dx > l.ox + 40 && p.dx < l.ox + 95) {
        _sfx('bulbs_twinkle', p.dx, p.dy);
        _fx.twinkle();
      } else {
        _sfx('fence_tap', p.dx, p.dy);
      }
      if (t.winter) {
        _fx.burst(p.dx, l.horizon + 2.0, 6, _snowBits, spread: 8, up: 0);
      }
    });
    // Ev: duvar, kapı, baca, saçak ampulleri.
    add(l.cottage, l.ground, (_) {
      _sfx('knock_door', l.ox + 18, l.ground - 8);
      _fx.knock(l.ox + 18, l.ground - 20.0);
    });
    add(l.cottageDoor, l.ground + 1, (_) {
      _sfx('door_bell', l.ox + 18, l.ground - 6);
      _fx.hearts(l.ox + 18, l.ground - 18.0, 2);
    });
    add(Rect.fromLTWH(l.chimney.x - 4.0, l.chimney.y - 4.0, 9, 10),
        l.ground + 1, (_) {
      _sfx('chimney_puff', l.chimney.x, l.chimney.y);
      _fx.puff(l.chimney.x.toDouble(), l.chimney.y.toDouble());
    });
    if (t.christmas) {
      add(Rect.fromLTWH(l.ox + 0.0, l.ground - 19.0, 33, 6), l.ground + 2, (_) {
        _sfx('bulbs_twinkle', l.ox + 16, l.ground - 16);
        _fx.twinkle();
      });
    }
    // Çam: dalları sallanır, süsler şıngırdar, karı dökülür.
    final (tx, ty) = pineOrigin(l);
    add(Rect.fromLTWH(tx + 3.0, ty + 0.0, 26, 46), l.ground + 2, (_) {
      _fx.bend('pine');
      _sfx('pine_rustle', tx + 16, ty + 30);
      _fx.burst(tx + 16.0, ty + 16.0, 14,
          t.winter ? _snowBits : const [Color(0xFF2F7D4A), Color(0xFF4CA864)],
          spread: 22, up: 0);
      if (t.christmas) _fx.twinkle();
      if (t.night && _rng.nextDouble() < .35) {
        _after(1.1, () => _sfx('owl_hoot', tx + 16, ty, gain: .8));
      }
    });
    // Meyve ağaçları (ilki kovanlı).
    for (final (i, (b, _)) in l.trees.indexed) {
      add(Rect.fromLTWH(b.x - 14.0, b.y - 45.0, 28, 46), b.y, (_) {
        _fx.bend('tree$i');
        _sfx('tree_rustle', b.x, b.y - 22);
        _fx.burst(b.x + .0, b.y - 30.0, 12, _leafBits(t), spread: 24, up: 0);
        if (i == 0) {
          final h = l.hive;
          final out = !t.winter && !t.dark;
          _after(.3, () {
            _sfx('hive_buzz', h.x, h.y,
                gain: out ? 1 : .45, rate: out ? 1 : .85);
            if (out) _life.swarm();
          });
        }
      });
    }
    // Sokak lambaları: tıngırdar, ampul titrer.
    for (final (i, p) in l.lamps.indexed) {
      add(Rect.fromLTWH(p.x - 4.0, p.y - 27.0, 9, 28), p.y, (_) {
        _sfx('lamp_tink', p.x, p.y - 20);
        _fx.flicker(i);
        _fx.burst(p.x + .0, p.y - 22.0, 5,
            const [Color(0xFFFFF4D6), Color(0xFFFFD98A)],
            spread: 8, up: 10);
      });
    }
    if (t.winter) {
      final p = l.snowman;
      add(Rect.fromLTWH(p.x - 9.0, p.y - 23.0, 19, 24), p.y, (_) {
        _sfx('snow_poof', p.x, p.y - 10);
        _fx.wob('snowman');
        _fx.burst(p.x + .0, p.y - 18.0, 12, _snowBits, spread: 14, up: 8);
      });
    }
    // Kedi kulübesi.
    add(l.house.inflate(2), l.houseBase, (_) {
      _sfx('knock_house', l.house.center.dx, l.house.center.dy);
      _fx.knock(l.house.topCenter.dx, l.house.top + 4);
      if (_cat.state == CatState.inside) _after(.45, _cat.knock);
    });
    // Gölet: kışın buz tıkırtısı, değilse su halkaları.
    final pd = l.pond;
    add(
        Rect.fromCenter(
            center: Offset(pd.x + .5, pd.y + .5), width: 34, height: 14),
        pd.y - 8, (p) {
      if (t.winter) {
        _sfx('ice_tap', p.dx, p.dy);
        _fx.burst(p.dx, p.dy, 8, const [Color(0xFFFFFFFF), Color(0xFFCFE6F5)],
            spread: 10, up: 6);
      } else {
        _sfx('water_plop', p.dx, p.dy);
        _fx.ripple(p.dx, p.dy);
      }
    });
    // Kuyu, bank, el arabası.
    final w = l.well;
    add(Rect.fromLTWH(w.x - 12.0, w.y - 29.0, 24, 30), w.y, (_) {
      _sfx('well_bucket', w.x, w.y - 10);
      _fx.wob('well');
      _fx.burst(w.x + .0, w.y - 12.0, 6,
          t.winter ? _snowBits : const [Color(0xFF8FD0F6), Color(0xFFFFFFFF)],
          spread: 8, up: 14);
    });
    final b = l.bench;
    add(Rect.fromLTWH(b.x - 13.0, b.y - 15.0, 26, 16), b.y, (_) {
      _sfx('sign_creak', b.x, b.y - 6, gain: .8, rate: 1.3);
      _fx.wob('bench');
      _cat.callTo(Point(b.x - 18, b.y + 3));
    });
    final br = l.barrow;
    add(Rect.fromLTWH(br.x - 12.0, br.y - 14.0, 24, 15), br.y, (_) {
      _sfx('fence_tap', br.x, br.y - 6, rate: .8);
      _fx.wob('barrow');
    });
    // Çalılar: hışırdar, yaprak döker; bazen içinden bir kuş fırlar.
    for (final p in l.bushes) {
      add(Rect.fromLTWH(p.x - 7.0, p.y - 9.0, 15, 10), p.y, (_) {
        _sfx('bush_rustle', p.x, p.y - 4);
        _fx.burst(p.x + .0, p.y - 5.0, 9, _leafBits(t), spread: 12, up: 6);
        if (!t.dark && _rng.nextDouble() < .3) {
          _life.flush(p.x + .0, p.y - 6.0);
        }
      });
    }
    for (final (p, _) in l.flowers) {
      add(Rect.fromLTWH(p.x - 6.0, p.y - 9.0, 12, 10), p.y - 3, (_) {
        _sfx('bush_rustle', p.x, p.y - 4, gain: .55, rate: 1.35);
        _fx.burst(p.x + .0, p.y - 6.0, 6, _leafBits(t), spread: 8, up: 8);
        if (!t.winter && !t.dark) _life.callBee(p.x + .0, p.y + .0);
      });
    }
    for (final (p, _) in l.rocks) {
      add(Rect.fromLTWH(p.x - 7.0, p.y - 8.0, 14, 9), p.y - 2, (_) {
        _sfx('fence_tap', p.x, p.y - 4, gain: .7, rate: .62);
        _fx.burst(p.x + .0, p.y - 6.0, 4,
            const [Color(0xFFA59C8C), Color(0xFF7E7668)],
            spread: 6, up: 8);
      });
    }
    for (final p in l.mushrooms) {
      add(Rect.fromLTWH(p.x - 5.0, p.y - 7.0, 11, 8), p.y - 2, (_) {
        _sfx('heart_pop', p.x, p.y - 4, rate: _audio.vary(.1));
        _fx.burst(p.x + .0, p.y - 6.0, 7,
            const [Color(0xFFFFF4D6), Color(0xFFFFE0F0)],
            spread: 6, up: 10);
      });
    }
    // Yataklar: hediye bitkisi açılır; boş yatak kazılır; ipli sıra tıngırdar.
    for (var i = 0; i < l.tilled * 3 + 3; i++) {
      final bd = l.bed(i);
      if (i < _gifts.length) {
        add(Rect.fromLTWH(bd.x - 2.0, bd.y - 18.0, GardenLayout.bedW + 4.0, 44),
            bd.y + 8, (_) => _openGift(i));
      } else if (i < l.tilled * 3) {
        add(Rect.fromLTWH(bd.x + 0.0, bd.y + 0.0, GardenLayout.bedW + 0.0, 15),
            bd.y + 8, (p) {
          _sfx('soil_dig', p.dx, p.dy);
          _fx.burst(
              p.dx,
              p.dy,
              8,
              t.winter
                  ? _snowBits
                  : const [Color(0xFF6B4430), Color(0xFF4E2F20)],
              spread: 8,
              up: 9);
        });
      } else {
        final k = i - l.tilled * 3;
        add(Rect.fromLTWH(bd.x - 1.0, bd.y - 2.0, GardenLayout.bedW + 2.0, 17),
            bd.y + 8, (p) {
          _sfx('string_pluck', p.dx, p.dy, rate: const [1.0, 1.122, 1.26][k]);
          _fx.knock(p.dx + 6, p.dy - 2);
        });
      }
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final l = _layout, art = _art;
    final stage = SizedBox(
      width: l.w.toDouble(),
      height: l.h.toDouble(),
      child: Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(d.localPosition),
            child: art == null
                ? ColoredBox(color: gardenSkyColor(_time))
                : CustomPaint(painter: _GardenPainter(this, art)),
          ),
        ),
        if (art != null)
          for (var i = 0; i < min(_gifts.length, art.layout.gifts); i++)
            _plaque(i, l.plaque(i)),
      ]),
    );
    return Scaffold(
      backgroundColor: gardenGroundColor(_time),
      body: LayoutBuilder(builder: (context, box) {
        _setView(box.biggest, mq.devicePixelRatio);
        return Stack(children: [
          Positioned.fill(
            child: Listener(
              onPointerSignal: _wheel,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: _scaleStart,
                onScaleUpdate: _scaleUpdate,
                onScaleEnd: _scaleEnd,
                child: ValueListenableBuilder<int>(
                  valueListenable: _cam,
                  builder: (_, __, child) =>
                      Transform(transform: _matrix, child: child),
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: 0,
                    minHeight: 0,
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: stage,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 10,
            top: mq.padding.top + 8,
            child: Pressable(
              semanticLabel: 'Kapat',
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFB07A4C),
                  border: Border.all(color: const Color(0xFF7A4A2E), width: 2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.close_rounded, color: _ink, size: 22),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: mq.padding.bottom + 16,
            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  opacity: _hint ? 1 : 0,
                  duration: const Duration(milliseconds: 400),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xE63A1F12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Kaydırarak gez • iki parmakla yakınlaştır',
                      style: TextStyle(
                          fontFamily: 'PixelifySans',
                          fontSize: 13,
                          color: Color(0xFFFFE9C2)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]);
      }),
    );
  }

  /// Tabela: görünmez dokunma ve erişilebilirlik alanı (yazısı tuvalde,
  /// derinlik sırasıyla çizilir; dokunuş kediyle birlikte değerlendirilir).
  Widget _plaque(int i, Rect r) {
    return Positioned.fromRect(
      rect: r,
      child: Semantics(
        button: true,
        label: '${_gifts[i].title} hediyesi',
        excludeSemantics: true,
        onTap: () => _openGift(i),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _tap(r.topLeft + d.localPosition),
        ),
      ),
    );
  }
}

/// Eğilen görüntüde [row]. satırın yatay kayması: dip sabit, tepe [amp].
int _rowShift(double amp, int row, int h) =>
    (amp * pow((h - 1 - row) / (h - 1), 1.4)).round();

class _GardenPainter extends CustomPainter {
  _GardenPainter(this.s, this.art) : super(repaint: s._repaint);

  final _GardenScreenState s;
  final GardenArt art;
  static final _img = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  void _image(Canvas canvas, ui.Image img, double x, double y,
      {bool flip = false}) {
    final w = img.width.toDouble(), h = img.height.toDouble();
    final src = Rect.fromLTWH(0, 0, w, h);
    if (!flip) {
      canvas.drawImageRect(img, src, Rect.fromLTWH(x, y, w, h), _img);
      return;
    }
    canvas.save();
    canvas.translate(x + w, y);
    canvas.scale(-1, 1);
    canvas.drawImageRect(img, src, Rect.fromLTWH(0, 0, w, h), _img);
    canvas.restore();
  }

  /// Dokununca eğilen görüntü (ağaç, çam): satır dilimleri kaydırılır.
  void _bent(Canvas canvas, ui.Image img, double x, double y, double amp) {
    final h = img.height, w = img.width.toDouble();
    if (amp.abs() < .5) {
      _image(canvas, img, x, y);
      return;
    }
    var start = 0, cur = _rowShift(amp, 0, h);
    for (var r = 1; r <= h; r++) {
      final d = r < h ? _rowShift(amp, r, h) : 1 << 20;
      if (d == cur) continue;
      final n = (r - start).toDouble();
      canvas.drawImageRect(img, Rect.fromLTWH(0, start + 0.0, w, n),
          Rect.fromLTWH(x + cur, y + start, w, n), _img);
      start = r;
      cur = d;
    }
  }

  /// Görüntüyü dip ortasından [p] noktasına oturtur.
  void _at(Canvas canvas, ui.Image img, Point<int> p, {int dx = 0}) => _image(
      canvas, img, p.x - img.width ~/ 2 + dx + 0.0, p.y - (img.height - 1.0));

  static final _shadow = Paint()..color = const Color(0x30000000);
  static final _eyes = Paint()..color = const Color(0xFFFFE27A);
  static final _glassOff = Paint()..color = const Color(0xFF4A4A5E);

  void _text(Canvas canvas, ui.Paragraph p, Rect r) {
    final box = Rect.fromLTRB(r.left + 2, r.top + 1, r.right - 2, r.bottom - 1);
    final k = min(box.width / p.width, box.height / p.height);
    canvas.save();
    canvas.translate(
        box.center.dx - p.width * k / 2, box.center.dy - p.height * k / 2);
    canvas.scale(k);
    canvas.drawParagraph(p, Offset.zero);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final l = art.layout, fx = s._fx, props = art.props;
    _image(canvas, art.background, 0, 0);
    // Başlık tabelası ve yazısı (iplerinde sallanabilir).
    final sw = fx.swingDx('title').toDouble();
    final to = l.titleOrigin;
    _image(canvas, props['title']!, to.x + sw, to.y + 0.0);
    _text(canvas, s._title(art.time.dark),
        Rect.fromLTWH(l.title.left + 2 + sw, l.title.top, 56, 12));
    // Derinlik: her şey ayak hizasına göre sıralanır (eşitlikte ekleme sırası).
    final items = <(double, int, VoidCallback)>[];
    void add(num y, VoidCallback f) =>
        items.add((y.toDouble(), items.length, f));
    final (tx, ty) = pineOrigin(l);
    add(
        l.ground + 2,
        () => _bent(
            canvas, props['pine']!, tx + 0.0, ty + 0.0, fx.bendOf('pine')));
    for (final (i, (b, _)) in l.trees.indexed) {
      add(
          b.y,
          () => _bent(canvas, props['tree$i']!, b.x - kFruitTreeAnchor.$1 + 0.0,
              b.y - kFruitTreeAnchor.$2 + 0.0, fx.bendOf('tree$i')));
    }
    for (final (key, p) in [
      ('bench', l.bench),
      ('well', l.well),
      ('barrow', l.barrow),
    ]) {
      add(p.y, () => _at(canvas, props[key]!, p, dx: fx.wobOf(key)));
    }
    for (var i = 0; i < min(s._gifts.length, l.gifts); i++) {
      final b = l.plantBase(i);
      final frames = art.plants[s._gifts[i].plant]!;
      add(
          b.y,
          () => _image(canvas, frames[fx.sway(i) + 1], b.x - kPlantSize / 2,
              b.y - (kPlantSize - 1.0)));
      final r = l.plaque(i);
      add(r.bottom + 2, () {
        _image(canvas, art.plaque, r.left, r.top - 1);
        _text(canvas, s._plaqueText(i), r);
      });
    }
    for (final (i, p) in l.lamps.indexed) {
      add(p.y, () {
        final x = p.x - kLampW ~/ 2 + 0.0, y = p.y - (kLampH - 1.0);
        _image(canvas, art.lamp, x, y);
        if (art.time.dark && fx.lampOff(i)) {
          canvas.drawRect(Rect.fromLTWH(x + 3, y + 4, 3, 4), _glassOff);
        }
      });
    }
    final snowman = art.snowman;
    if (snowman != null) {
      add(l.snowman.y,
          () => _at(canvas, snowman, l.snowman, dx: fx.wobOf('snowman')));
    }
    final cat = s._cat;
    add(l.houseBase, () {
      _image(canvas, art.house, l.houseX - 2.0,
          l.houseBase - (art.house.height - 1.0));
      // İçerideki kedinin karanlıkta parlayan gözleri.
      if (cat.state == CatState.inside && fx.t % 3.3 > .18) {
        canvas.drawRect(
            Rect.fromLTWH(l.houseX + 9.0, l.houseBase - 5.0, 1, 1), _eyes);
        canvas.drawRect(
            Rect.fromLTWH(l.houseX + 13.0, l.houseBase - 5.0, 1, 1), _eyes);
      }
    });
    if (cat.visible) {
      add(cat.y, () {
        final x = cat.x.roundToDouble(), y = cat.y.roundToDouble();
        final w = cat.sleeping ? 20.0 : 14.0;
        canvas.drawRect(Rect.fromLTWH(x - w / 2, y, w, 1), _shadow);
        canvas.drawRect(Rect.fromLTWH(x - w / 2 + 2, y + 1, w - 4, 1), _shadow);
        _image(canvas, art.cat[cat.pose]!, x - kCatFootX, y - (kCatH - 1),
            flip: cat.flip);
      });
    }
    final life = s._life;
    for (final b in life.birds) {
      if (b.state == 0) add(b.y, () => _bird(canvas, b));
    }
    items.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.compareTo(b.$2);
    });
    for (final it in items) {
      it.$3();
    }
    // Uçan kuşlar ve arılar her şeyin üstünde.
    for (final b in life.birds) {
      if (b.state == 1) _bird(canvas, b);
    }
    if (!art.time.winter) {
      for (final b in life.bees) {
        if (b.state == 0) continue;
        final f = b.state == 1
            ? (b.phase * 22).floor() % 2
            : (b.phase * 3).floor() % 2;
        _image(canvas, props['bee$f']!, b.x.roundToDouble() - 3,
            b.y.roundToDouble() - 3,
            flip: b.faceLeft);
      }
    }
    fx.paint(canvas, art.time);
  }

  void _bird(Canvas canvas, GardenBird b) {
    final x = b.x.roundToDouble(), y = b.y.roundToDouble();
    if (b.state == 0 || b.alt > 3) {
      canvas.drawRect(Rect.fromLTWH(x - 2, y, 4, 1), _shadow);
    }
    _image(canvas, art.props['bird${b.pose}']!, x - 5,
        y - 8 - b.alt.roundToDouble(),
        flip: b.faceLeft);
  }

  @override
  bool shouldRepaint(_GardenPainter old) => old.art != art;
}

/// Uçuşan küçük kare (kar, yaprak, toprak, kıvılcım).
class _Bit {
  _Bit(this.x, this.y, this.vx, this.vy, this.life, this.color);
  double x, y, vx, vy, age = 0;
  final double life;
  final Color color;
}

/// Parçacıklar: kar / yaprak / çiçek yaprağı, ateş böcekleri, kelebekler,
/// baca dumanı, Noel ışıkları, göz kırpan yıldızlar, kalpler, "z"ler,
/// dokunuş patlamaları, su halkaları, kayan yıldız; nesnelerin sallanma
/// zamanlayıcıları. Aynı renkteki kareler tek çağrıda çizilir.
class _GardenFx {
  _GardenFx(this.rng);

  final Random rng;
  GardenLayout? _l;
  double t = 0, _zTimer = 0, _smokeTimer = 0, _boost = 0;
  List<Point<int>> _stars = const [], _lights = const [];
  List<int> _lightGroup = const [];
  List<List<Point<int>>> _wires = const [];
  final _fall = <List<double>>[]; // x, y, hız, faz
  final _flies = <List<double>>[]; // x, y, faz
  final _bflies = <List<double>>[]; // x, y, hedef x, hedef y, renk
  final _hearts = <List<double>>[]; // x, y, yaş
  final _zs = <List<double>>[];
  final _smoke = <List<double>>[];
  final _sparks = <List<double>>[];
  final _ripples = <List<double>>[]; // x, y, yaş
  final _marks = <List<double>>[];
  final _shoot = <List<double>>[]; // x, y, yaş
  final _bits = <_Bit>[];
  final _wiggle = <int, double>{};
  final _since = <String, double>{};
  final _flicker = <int, double>{};
  final _paint = Paint()
    ..isAntiAlias = false
    ..strokeWidth = 1
    ..strokeCap = StrokeCap.square;

  void relayout(GardenLayout l) {
    _l = l;
    final title = l.title.inflate(4);
    _stars = [
      for (final p in gardenStars(l))
        if (!title.contains(Offset(p.x + .0, p.y + .0))) p
    ];
    final groups = gardenLightGroups(l);
    _lights = [for (final g in groups) ...g.bulbs];
    _lightGroup = [
      for (final (i, g) in groups.indexed)
        for (var k = 0; k < g.bulbs.length; k++) i
    ];
    _wires = [groups[2].wire, groups[3].wire];
    _fall
      ..clear()
      ..addAll(List.generate(
          80,
          (_) => [
                rng.nextDouble() * l.w,
                rng.nextDouble() * l.h,
                5 + rng.nextDouble() * 7,
                rng.nextDouble() * 6.28
              ]));
    _flies
      ..clear()
      ..addAll(List.generate(
          18,
          (_) => [
                6 + rng.nextDouble() * (l.w - 12),
                l.horizon + 8 + rng.nextDouble() * (l.h - l.horizon - 16),
                rng.nextDouble() * 6.28
              ]));
    _bflies
      ..clear()
      ..addAll(List.generate(3, (i) {
        final p = _flowerPoint(l);
        return [p.x, p.y, p.x, p.y, i.toDouble()];
      }));
  }

  Point<double> _flowerPoint(GardenLayout l) {
    final f = l.flowers[rng.nextInt(l.flowers.length)].$1;
    return Point(
        f.x - 8 + rng.nextDouble() * 16, f.y - 14 + rng.nextDouble() * 8);
  }

  int sway(int i) {
    final w = _wiggle[i];
    if (w != null && w > 0) return (w * 14).floor().isEven ? 1 : -1;
    final k = ((t * 1.2 + i * 1.7) % 4).floor();
    return const [0, 1, 0, -1][k];
  }

  void wiggle(int i) => _wiggle[i] = .6;

  double _age(String k) => t - (_since[k] ?? -99);

  /// Ağaç/çam eğilmesi başlar; [bendOf] tepe noktasının yatay kayması.
  void bend(String k) => _since[k] = t;
  double bendOf(String k) {
    final a = _age(k);
    return a < 1.8 ? 2.6 * exp(-2.2 * a) * sin(2 * pi * 1.4 * a) : 0;
  }

  /// İplerinde sallanma (tabela): yatay kayma.
  void swing(String k) => _since[k] = t;
  int swingDx(String k) {
    final a = _age(k);
    return a < 2.4 ? (2.6 * exp(-1.5 * a) * sin(2 * pi * 1.1 * a)).round() : 0;
  }

  /// Kısa titreme (kardan adam, kuyu, bank, el arabası).
  void wob(String k) => _since[k] = t;
  int wobOf(String k) {
    final a = _age(k);
    return a < .45 ? ((a * 22).floor().isEven ? 1 : -1) : 0;
  }

  void flicker(int i) => _flicker[i] = t;
  bool lampOff(int i) {
    final a = t - (_flicker[i] ?? -99);
    return a < .7 && sin(a * 38) > .2;
  }

  void twinkle() => _boost = 1.8;

  void hearts(double x, double y, int n) {
    for (var i = 0; i < n; i++) {
      _hearts.add(
          [x - 6 + rng.nextDouble() * 12, y + rng.nextDouble() * 4, -i * .12]);
    }
  }

  void knock(double x, double y) {
    for (var i = 0; i < 4; i++) {
      _sparks.add([x - 8 + i * 5.0, y - rng.nextDouble() * 3, 0]);
    }
  }

  void puff(double x, double y) {
    for (var i = 0; i < 4; i++) {
      _smoke.add([x + rng.nextDouble() * 3 - 1, y - i * 2.0, -i * .1]);
    }
  }

  void ripple(double x, double y) {
    _ripples.add([x, y, 0]);
    _ripples.add([x, y, -.35]);
  }

  void mark(double x, double y) => _marks.add([x, y, 0]);

  void shootingStar(double x, double y) => _shoot.add([x + 20, y - 6, 0]);

  /// Dokunuş patlaması: [n] kare [spread] genişliğinde saçılır, [up] hızla
  /// yükselip düşer (0: yalnız dökülür).
  void burst(double x, double y, int n, List<Color> colors,
      {double spread = 10, double up = 6}) {
    for (var i = 0; i < n; i++) {
      _bits.add(_Bit(
          x + (rng.nextDouble() - .5) * spread,
          y + (rng.nextDouble() - .5) * spread * .4,
          (rng.nextDouble() - .5) * 14,
          -up * (.5 + rng.nextDouble()),
          .7 + rng.nextDouble() * .6,
          colors[rng.nextInt(colors.length)]));
    }
  }

  void _ageAll(List<List<double>> list, double dt, double life,
      void Function(List<double> p) move) {
    for (final p in list) {
      p[2] += dt;
      if (p[2] > 0) move(p);
    }
    list.removeWhere((p) => p[2] > life);
  }

  void update(double dt, GardenTime time, GardenCat cat) {
    final l = _l;
    if (l == null) return;
    t += dt;
    _boost = max(0, _boost - dt);
    _wiggle.updateAll((_, v) => v - dt);
    if (time.season != GardenSeason.summer) {
      final n = time.winter ? _fall.length : 18;
      for (var i = 0; i < n; i++) {
        final p = _fall[i];
        final slow = time.winter ? 1.0 : .6;
        p[1] += p[2] * dt * slow;
        p[0] += sin(t * 1.3 + p[3]) * 3 * dt;
        if (p[1] > l.h) {
          p[1] = 0;
          p[0] = rng.nextDouble() * l.w;
        }
      }
    }
    for (final f in _flies) {
      f[0] += cos(t * .7 + f[2]) * 2.5 * dt;
      f[1] += sin(t * .9 + f[2] * 1.3) * 1.8 * dt;
    }
    for (final b in _bflies) {
      final dx = b[2] - b[0], dy = b[3] - b[1];
      final d = sqrt(dx * dx + dy * dy);
      if (d < 1) {
        final p = _flowerPoint(l);
        b[2] = p.x;
        b[3] = p.y;
      } else {
        b[0] += dx / d * 9 * dt;
        b[1] += dy / d * 9 * dt + sin(t * 6 + b[4]) * 4 * dt;
      }
    }
    _ageAll(_hearts, dt, 1.2, (p) => p[1] -= 9 * dt);
    _ageAll(_sparks, dt, .45, (p) => p[1] -= 6 * dt);
    _ageAll(_ripples, dt, 1.3, (_) {});
    _ageAll(_marks, dt, .5, (_) {});
    _ageAll(_shoot, dt, .9, (p) {
      p[0] -= 80 * dt;
      p[1] += 34 * dt;
    });
    for (final b in _bits) {
      b.age += dt;
      b.vy += 38 * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.vx *= exp(-2 * dt);
    }
    _bits.removeWhere((b) => b.age > b.life);
    if (cat.sleeping) {
      _zTimer += dt;
      if (_zTimer > 1.4) {
        _zTimer = 0;
        _zs.add([cat.x + (cat.faceLeft ? -9 : 8), cat.y - 13, 0]);
      }
    }
    _ageAll(_zs, dt, 2.2, (p) {
      p[1] -= 3.5 * dt;
      p[0] += 1.5 * dt;
    });
    if (time.winter || time.dark) {
      _smokeTimer += dt;
      if (_smokeTimer > .9) {
        _smokeTimer = 0;
        final c = l.chimney;
        _smoke.add([c.x.toDouble(), c.y.toDouble(), 0]);
      }
    }
    _ageAll(_smoke, dt, 3.2, (p) {
      p[1] -= 3 * dt;
      p[0] += 1.4 * dt;
    });
  }

  final _pts = <double>[];

  void _dot(double x, double y) => _pts
    ..add(x.floorToDouble() + .5)
    ..add(y.floorToDouble() + .5);

  void _flush(Canvas canvas, Color c) {
    if (_pts.isEmpty) return;
    _paint.color = c;
    canvas.drawRawPoints(
        ui.PointMode.points, Float32List.fromList(_pts), _paint);
    _pts.clear();
  }

  void _rect(Canvas canvas, double x, double y, double w, double h, Color c) {
    _paint.color = c;
    canvas.drawRect(
        Rect.fromLTWH(x.floorToDouble(), y.floorToDouble(), w, h), _paint);
  }

  bool _lit(int i) => _boost > 0
      ? ((t * 14 - i * .8) % 4) < 2.6
      : sin(t * 1.9 + i * 2.39) > -.55;

  /// Ampulün sallanan tabela ya da çamla birlikte kayması.
  int _lightDx(int group, Point<int> p) {
    if (group == 2) return swingDx('title');
    if (group == 3) {
      final (_, ty) = pineOrigin(_l!);
      return _rowShift(bendOf('pine'), (p.y - ty).clamp(0, 45), 46);
    }
    return 0;
  }

  void paint(Canvas canvas, GardenTime time) {
    final l = _l;
    if (l == null) return;
    // Göz kırpan yıldızlar.
    if (time.night) {
      for (var i = 0; i < _stars.length; i += 5) {
        if ((t * 1.6 + i * .37) % 3 < 1) {
          _dot(_stars[i].x.toDouble(), _stars[i].y.toDouble());
        }
      }
      _flush(canvas, const Color(0xFFFFFFFF));
    }
    // Kayan yıldız: parlak baş, sönen kuyruk.
    for (final s in _shoot) {
      final fade = 1 - s[2] / .9;
      for (var k = 0; k < 9; k++) {
        _dot(s[0] + k * 2.3, s[1] - k * 1.0);
        _flush(
            canvas,
            const Color(0xFFFFF4D6)
                .withAlpha((255 * fade * (1 - k / 9)).round().clamp(0, 255)));
      }
    }
    if (time.christmas) {
      // Tabela ve çamın ampul telleri (sallanınca onlarla kayar).
      for (final (k, wire) in _wires.indexed) {
        for (final p in wire) {
          _dot(p.x + _lightDx(k + 2, p) + 0.0, p.y + 0.0);
        }
      }
      _flush(canvas, time.shade(const Color(0xFF243626)));
      // Noel ampulleri: her biri kendi renginde, kendi zamanında kısılır;
      // karanlıkta (ve dokununca) çevresinde yarı saydam hale.
      for (var k = 0; k < kBulbColors.length; k++) {
        final c = kBulbColors[k];
        if (time.dark || _boost > 0) {
          for (var i = k; i < _lights.length; i += kBulbColors.length) {
            if (!_lit(i)) continue;
            final p = _lights[i];
            final x = p.x + _lightDx(_lightGroup[i], p) + 0.0;
            final y = p.y.toDouble();
            _dot(x - 1, y);
            _dot(x + 1, y);
            _dot(x, y - 1);
            _dot(x, y + 1);
          }
          _flush(canvas, c.withAlpha(_boost > 0 ? 0x8A : 0x6A));
        }
        for (var i = k; i < _lights.length; i += kBulbColors.length) {
          final p = _lights[i];
          if (_lit(i)) {
            _dot(p.x + _lightDx(_lightGroup[i], p) + 0.0, p.y + 0.0);
          }
        }
        _flush(canvas, c);
        for (var i = k; i < _lights.length; i += kBulbColors.length) {
          final p = _lights[i];
          if (!_lit(i)) {
            _dot(p.x + _lightDx(_lightGroup[i], p) + 0.0, p.y + 0.0);
          }
        }
        _flush(canvas, Color.lerp(c, const Color(0xFF000000), .5)!);
      }
    }
    // Baca dumanı.
    for (final p in _smoke) {
      if (p[2] < 0) continue;
      final s = p[2] < 1 ? 1.0 : 2.0;
      _rect(canvas, p[0], p[1], s, s, time.shade(const Color(0xFFD8D8E8)));
    }
    // Ateş böcekleri.
    if (time.dark) {
      for (final f in _flies) {
        if ((t * 1.4 + f[2]) % 2.4 < 1.6) _dot(f[0], f[1]);
      }
      _flush(canvas, const Color(0xFFFFF3A0));
    }
    // Kelebekler (kış dışında, gündüz).
    if (!time.dark && !time.winter) {
      for (final b in _bflies) {
        final open = ((t * 9 + b[4]).floor()).isEven;
        final wing = const [
          Color(0xFF5EC8FF),
          Color(0xFFFFB3D1),
          Color(0xFFFFE27A)
        ][b[4].toInt() % 3];
        _rect(canvas, b[0], b[1], 1, 2, const Color(0xFF2B2140));
        _rect(canvas, b[0] - (open ? 2 : 1), b[1], open ? 2 : 1, 2,
            time.shade(wing));
        _rect(canvas, b[0] + 1, b[1], open ? 2 : 1, 2, time.shade(wing));
      }
    }
    // Su halkaları.
    for (final r in _ripples) {
      if (r[2] < 0) continue;
      final rad = 2 + r[2] * 9, a = 1 - r[2] / 1.3;
      final n = (rad * 4).round();
      for (var k = 0; k < n; k++) {
        final ang = k / n * 2 * pi;
        _dot(r[0] + cos(ang) * rad, r[1] + sin(ang) * rad * .4);
      }
      _flush(canvas, const Color(0xFFE2F4FB).withAlpha((a * 200).round()));
    }
    // Kedinin çağrıldığı yer: küçük halka.
    for (final m in _marks) {
      final rad = 1.5 + m[2] * 8;
      for (var k = 0; k < 10; k++) {
        final ang = k / 10 * 2 * pi;
        _dot(m[0] + cos(ang) * rad, m[1] + sin(ang) * rad * .5);
      }
      _flush(canvas,
          const Color(0xFFFFF4D6).withAlpha(((1 - m[2] / .5) * 220).round()));
    }
    // Dokunuş patlamaları (renge göre toplu).
    if (_bits.isNotEmpty) {
      final byColor = <Color, List<_Bit>>{};
      for (final b in _bits) {
        (byColor[b.color] ??= []).add(b);
      }
      for (final e in byColor.entries) {
        for (final b in e.value) {
          _dot(b.x, b.y);
        }
        _flush(canvas, time.soft(e.key));
      }
    }
    // Kar / yaprak / çiçek yaprağı.
    if (time.season != GardenSeason.summer) {
      final n = time.winter ? _fall.length : 18;
      for (var i = 0; i < n; i++) {
        _dot(_fall[i][0], _fall[i][1]);
        if (time.season == GardenSeason.autumn) {
          _dot(_fall[i][0] + 1, _fall[i][1]);
        }
      }
      _flush(
          canvas,
          time.shade(switch (time.season) {
            GardenSeason.winter => const Color(0xFFFFFFFF),
            GardenSeason.spring => const Color(0xFFFFC2DA),
            _ => const Color(0xFFE08A2E),
          }));
    }
    // Kalpler.
    for (final h in _hearts) {
      if (h[2] < 0) continue;
      const c = Color(0xFFFF5D8F);
      final x = h[0], y = h[1];
      _rect(canvas, x, y, 2, 1, c);
      _rect(canvas, x + 3, y, 2, 1, c);
      _rect(canvas, x, y + 1, 5, 1, c);
      _rect(canvas, x + 1, y + 2, 3, 1, c);
      _rect(canvas, x + 2, y + 3, 1, 1, c);
    }
    // Uyuyan kedinin "z"leri.
    for (final z in _zs) {
      const c = Color(0xFFF4F0FF);
      _rect(canvas, z[0], z[1], 3, 1, c);
      _rect(canvas, z[0] + 1, z[1] + 1, 1, 1, c);
      _rect(canvas, z[0], z[1] + 2, 3, 1, c);
    }
    for (final s in _sparks) {
      _dot(s[0], s[1]);
    }
    _flush(canvas, const Color(0xFFFFF4D6));
  }
}
