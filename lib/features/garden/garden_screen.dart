import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/services/sfx_service.dart';
import '../../core/widgets/pressable.dart';
import 'garden_cat.dart';
import 'garden_gifts.dart';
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

/// Aşk Bahçesi: hediyelerin bitki olarak açtığı, gerçek saate ve mevsime
/// göre değişen piksel bahçe. Hareket 30 kare/sn adımlarla çizilir.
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
  late final List<GardenGift> _gifts = widget.gifts ?? visibleGardenGifts();
  late final Random _rng = widget.random ?? Random();
  late GardenTime _time = GardenTime.at(widget.clock());
  late final _fx = _GardenFx(_rng);
  GardenLayout? _layout;
  GardenArt? _art;
  GardenCat? _cat;
  Timer? _clockTimer;
  int _loadId = 0, _frame = -1;
  Duration _last = Duration.zero;
  double _elapsed = 0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      final now = GardenTime.at(widget.clock());
      if (now != _time) {
        _time = now;
        _load();
      }
    });
  }

  /// Tabela yazıları (hediye başına bir kez dizilir).
  final _texts = <int, ui.Paragraph>{};

  ui.Paragraph _plaqueText(int i) => _texts[i] ??= () {
        final g = _gifts[i];
        final b = ui.ParagraphBuilder(ui.ParagraphStyle(
            textAlign: TextAlign.center,
            fontFamily: 'PixelifySans',
            fontSize: 10,
            height: 1.05))
          ..pushStyle(ui.TextStyle(
              color: _ink,
              fontFamily: 'PixelifySans',
              fontSize: 10,
              height: 1.05))
          ..addText('${g.title}\n${g.date}');
        final p = b.build()..layout(const ui.ParagraphConstraints(width: 600));
        return p
          ..layout(ui.ParagraphConstraints(
              width: p.maxIntrinsicWidth.ceilToDouble() + 1));
      }();

  @override
  void dispose() {
    for (final p in _texts.values) {
      p.dispose();
    }
    _ticker.dispose();
    _clockTimer?.cancel();
    _art?.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _ensureLayout(GardenLayout l) {
    final old = _layout;
    if (old != null &&
        old.w == l.w &&
        old.h == l.h &&
        old.top == l.top &&
        old.gifts == l.gifts) {
      return;
    }
    _layout = l;
    final cat = _cat;
    cat == null ? _cat = GardenCat(l, rng: _rng) : cat.relayout(l);
    _fx.relayout(l);
    _load();
  }

  void _load() {
    final l = _layout;
    if (l == null) return;
    final id = ++_loadId;
    GardenArt.load(l, _time).then((art) {
      if (!mounted || id != _loadId) {
        art.dispose();
        return;
      }
      final old = _art;
      setState(() => _art = art);
      // Eski görüntüler bu karede hâlâ çizilebilir; sonra bırakılır.
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      }
    });
  }

  void _tick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = now;
    _elapsed += dt;
    final cat = _cat;
    if (_art == null || cat == null) return;
    cat.update(dt, cozy: _time.winter || _time.dark);
    _fx.update(dt, _time, cat);
    final f = (_elapsed * 30).floor();
    if (f != _frame) {
      _frame = f;
      _repaint.value = f;
    }
  }

  void _tap(Offset p) {
    final l = _layout, cat = _cat;
    if (l == null || cat == null || _art == null) return;
    // Kedi bir tabelanın önündeyse önce kedi, arkasındaysa tabela.
    int? plaque;
    for (var i = 0; i < _gifts.length; i++) {
      if (l.plaque(i).inflate(1).contains(p)) plaque = i;
    }
    if (cat.hits(p.dx, p.dy) &&
        (plaque == null || cat.y > l.plaque(plaque).bottom + 2)) {
      cat.tap();
      SfxService.instance.meow();
      _fx.hearts(cat.x, cat.y - 20, 3);
      return;
    }
    if (plaque != null) {
      _openGift(plaque);
      return;
    }
    if (l.house.inflate(2).contains(p)) {
      SfxService.instance.knock();
      _fx.knock(l.house.topCenter.dx, l.house.top + 4);
      if (cat.state == CatState.inside) {
        Future<void>.delayed(const Duration(milliseconds: 450), () {
          if (mounted) cat.knock();
        });
      }
      return;
    }
    for (var i = 0; i < _gifts.length; i++) {
      final b = l.bed(i);
      final hit =
          Rect.fromLTWH(b.x - 2.0, b.y - 18.0, GardenLayout.bedW + 4.0, 44);
      if (hit.contains(p)) {
        _openGift(i);
        return;
      }
    }
  }

  void _openGift(int i) {
    final l = _layout;
    if (l == null) return;
    final base = l.plantBase(i);
    _fx.hearts(base.x.toDouble(), base.y - 20.0, 5);
    _fx.wiggle(i);
    // Senkron: hediyenin şarkısı dokunuşun içinde başlamalı (web/iOS).
    _gifts[i].open(context);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: gardenGroundColor(_time),
      body: LayoutBuilder(builder: (context, box) {
        // Birim tam sayı fiziksel piksel: keskin, eşit kareler.
        final dpr = mq.devicePixelRatio;
        final u = max(2, (box.maxWidth * dpr / 120).floor()) / dpr;
        final vh = (box.maxHeight / u).ceil();
        _ensureLayout(GardenLayout((box.maxWidth / u).ceil(), vh,
            (mq.padding.top / u).ceil(), _gifts.length));
        final l = _layout!, art = _art;
        final title = l.title;
        final content = SizedBox(
          width: box.maxWidth,
          height: l.h * u,
          child: Stack(children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _tap(d.localPosition / u),
                child: art == null
                    ? ColoredBox(color: gardenSkyColor(_time))
                    : CustomPaint(painter: _GardenPainter(this, art, u)),
              ),
            ),
            if (art != null) ...[
              Positioned.fromRect(
                rect: Rect.fromLTWH(title.left * u, title.top * u,
                    title.width * u, title.height * u),
                child: IgnorePointer(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 3 * u),
                    child: FittedBox(
                      child: Text('AŞK BAHÇESİ',
                          style: TextStyle(
                              fontFamily: 'PixelifySans',
                              fontSize: 20,
                              color:
                                  _time.dark ? const Color(0xFFFFE9C2) : _ink,
                              height: 1)),
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < min(_gifts.length, art.layout.gifts); i++)
                _plaque(i, l.plaque(i), u),
            ],
          ]),
        );
        return Stack(children: [
          Positioned.fill(
            child: l.h > vh
                ? SingleChildScrollView(
                    physics: const ClampingScrollPhysics(), child: content)
                : content,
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
        ]);
      }),
    );
  }

  /// Tabela: görünmez dokunma ve erişilebilirlik alanı (yazısı tuvalde,
  /// derinlik sırasıyla çizilir; dokunuş kediyle birlikte değerlendirilir).
  Widget _plaque(int i, Rect r, double u) {
    return Positioned.fromRect(
      rect: Rect.fromLTWH(r.left * u, r.top * u, r.width * u, r.height * u),
      child: Semantics(
        button: true,
        label: '${_gifts[i].title} hediyesi',
        excludeSemantics: true,
        onTap: () => _openGift(i),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _tap(r.topLeft + d.localPosition / u),
        ),
      ),
    );
  }
}

class _GardenPainter extends CustomPainter {
  _GardenPainter(this.s, this.art, this.u) : super(repaint: s._repaint);

  final _GardenScreenState s;
  final GardenArt art;
  final double u;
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

  static final _shadow = Paint()..color = const Color(0x30000000);
  static final _eyes = Paint()..color = const Color(0xFFFFE27A);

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
    final l = art.layout;
    canvas.save();
    canvas.scale(u);
    _image(canvas, art.background, 0, 0);
    // Derinlik: her şey ayak hizasına göre sıralanır (eşitlikte ekleme sırası).
    final items = <(double, int, VoidCallback)>[];
    void add(num y, VoidCallback f) =>
        items.add((y.toDouble(), items.length, f));
    for (var i = 0; i < min(s._gifts.length, l.gifts); i++) {
      final b = l.plantBase(i);
      final frames = art.plants[s._gifts[i].plant]!;
      add(
          b.y,
          () => _image(canvas, frames[s._fx.sway(i) + 1], b.x - kPlantSize / 2,
              b.y - (kPlantSize - 1.0)));
      final r = l.plaque(i);
      add(r.bottom + 2, () {
        _image(canvas, art.plaque, r.left, r.top - 1);
        _text(canvas, s._plaqueText(i), r);
      });
    }
    for (final p in l.lamps) {
      add(
          p.y,
          () => _image(
              canvas, art.lamp, p.x - kLampW ~/ 2 + 0.0, p.y - (kLampH - 1.0)));
    }
    final snowman = art.snowman;
    if (snowman != null) {
      final p = l.snowman;
      add(
          p.y,
          () => _image(canvas, snowman, p.x - snowman.width ~/ 2 + 0.0,
              p.y - (snowman.height - 1.0)));
    }
    final cat = s._cat;
    add(l.houseBase, () {
      _image(canvas, art.house, l.houseX - 2.0,
          l.houseBase - (art.house.height - 1.0));
      // İçerideki kedinin karanlıkta parlayan gözleri.
      if (cat != null && cat.state == CatState.inside && s._fx.t % 3.3 > .18) {
        canvas.drawRect(
            Rect.fromLTWH(l.houseX + 9.0, l.houseBase - 5.0, 1, 1), _eyes);
        canvas.drawRect(
            Rect.fromLTWH(l.houseX + 13.0, l.houseBase - 5.0, 1, 1), _eyes);
      }
    });
    if (cat != null && cat.visible) {
      add(cat.y, () {
        final x = cat.x.roundToDouble(), y = cat.y.roundToDouble();
        final w = cat.sleeping ? 20.0 : 14.0;
        canvas.drawRect(Rect.fromLTWH(x - w / 2, y, w, 1), _shadow);
        canvas.drawRect(Rect.fromLTWH(x - w / 2 + 2, y + 1, w - 4, 1), _shadow);
        _image(canvas, art.cat[cat.pose]!, x - kCatFootX, y - (kCatH - 1),
            flip: cat.faceLeft);
      });
    }
    items.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      return c != 0 ? c : a.$2.compareTo(b.$2);
    });
    for (final it in items) {
      it.$3();
    }
    s._fx.paint(canvas, art.time);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GardenPainter old) => old.art != art || old.u != u;
}

/// Parçacıklar: kar / yaprak / çiçek yaprağı, ateş böcekleri, kelebekler,
/// baca dumanı, Noel ışıkları, göz kırpan yıldızlar, kalpler ve "z"ler.
/// Aynı renkteki kareler tek çağrıda çizilir.
class _GardenFx {
  _GardenFx(this.rng);

  final Random rng;
  GardenLayout? _l;
  double t = 0, _zTimer = 0, _smokeTimer = 0;
  List<Point<int>> _stars = const [], _lights = const [];
  final _fall = <List<double>>[]; // x, y, hız, faz
  final _flies = <List<double>>[]; // x, y, faz
  final _bflies = <List<double>>[]; // x, y, hedef x, hedef y, renk
  final _hearts = <List<double>>[]; // x, y, yaş
  final _zs = <List<double>>[];
  final _smoke = <List<double>>[];
  final _sparks = <List<double>>[];
  final _wiggle = <int, double>{};
  final _paint = Paint()
    ..isAntiAlias = false
    ..strokeWidth = 1
    ..strokeCap = StrokeCap.square;

  void relayout(GardenLayout l) {
    _l = l;
    _stars = gardenStars(l);
    _lights = gardenLights(l);
    _fall
      ..clear()
      ..addAll(List.generate(
          44,
          (_) => [
                rng.nextDouble() * l.w,
                rng.nextDouble() * l.h,
                5 + rng.nextDouble() * 7,
                rng.nextDouble() * 6.28
              ]));
    _flies
      ..clear()
      ..addAll(List.generate(
          11,
          (_) => [
                l.ox + 8 + rng.nextDouble() * 104,
                l.horizon + 8 + rng.nextDouble() * (l.houseBase - l.horizon),
                rng.nextDouble() * 6.28
              ]));
    _bflies
      ..clear()
      ..addAll(List.generate(2, (i) {
        final p = _flowerPoint(l);
        return [p.x, p.y, p.x, p.y, i.toDouble()];
      }));
  }

  Point<double> _flowerPoint(GardenLayout l) => Point(
      l.ox + 10 + rng.nextDouble() * 100,
      l.y0 - 14 + rng.nextDouble() * (l.fieldEnd - l.y0));

  int sway(int i) {
    final w = _wiggle[i];
    if (w != null && w > 0) return (w * 14).floor().isEven ? 1 : -1;
    final k = ((t * 1.2 + i * 1.7) % 4).floor();
    return const [0, 1, 0, -1][k];
  }

  void wiggle(int i) => _wiggle[i] = .6;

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

  void _age(List<List<double>> list, double dt, double life,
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
    _wiggle.updateAll((_, v) => v - dt);
    if (time.season != GardenSeason.summer) {
      final n = time.winter ? _fall.length : 10;
      for (var i = 0; i < n; i++) {
        final p = _fall[i];
        final slow = time.winter ? 1.0 : .6;
        p[1] += p[2] * dt * slow;
        p[0] += sin(t * 1.3 + p[3]) * 3 * dt;
        if (p[1] > l.h) {
          p[1] = l.top.toDouble();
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
    _age(_hearts, dt, 1.2, (p) => p[1] -= 9 * dt);
    _age(_sparks, dt, .45, (p) => p[1] -= 6 * dt);
    if (cat.sleeping) {
      _zTimer += dt;
      if (_zTimer > 1.4) {
        _zTimer = 0;
        _zs.add([cat.x + (cat.faceLeft ? -9 : 8), cat.y - 13, 0]);
      }
    }
    _age(_zs, dt, 2.2, (p) {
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
    _age(_smoke, dt, 3.2, (p) {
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

  bool _lit(int i) => sin(t * 1.9 + i * 2.39) > -.55;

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
    // Noel ampulleri: her biri kendi renginde, kendi zamanında kısılır;
    // karanlıkta çevresinde yarı saydam hale.
    if (time.christmas) {
      for (var k = 0; k < kBulbColors.length; k++) {
        final c = kBulbColors[k];
        if (time.dark) {
          for (var i = k; i < _lights.length; i += kBulbColors.length) {
            if (!_lit(i)) continue;
            final x = _lights[i].x.toDouble(), y = _lights[i].y.toDouble();
            _dot(x - 1, y);
            _dot(x + 1, y);
            _dot(x, y - 1);
            _dot(x, y + 1);
          }
          _flush(canvas, c.withAlpha(0x6A));
        }
        for (var i = k; i < _lights.length; i += kBulbColors.length) {
          if (_lit(i)) _dot(_lights[i].x.toDouble(), _lights[i].y.toDouble());
        }
        _flush(canvas, c);
        for (var i = k; i < _lights.length; i += kBulbColors.length) {
          if (!_lit(i)) _dot(_lights[i].x.toDouble(), _lights[i].y.toDouble());
        }
        _flush(canvas, Color.lerp(c, const Color(0xFF000000), .5)!);
      }
    }
    // Baca dumanı.
    for (final p in _smoke) {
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
        final wing =
            b[4] == 0 ? const Color(0xFF5EC8FF) : const Color(0xFFFFB3D1);
        _rect(canvas, b[0], b[1], 1, 2, const Color(0xFF2B2140));
        _rect(canvas, b[0] - (open ? 2 : 1), b[1], open ? 2 : 1, 2,
            time.shade(wing));
        _rect(canvas, b[0] + 1, b[1], open ? 2 : 1, 2, time.shade(wing));
      }
    }
    // Kar / yaprak / çiçek yaprağı.
    if (time.season != GardenSeason.summer) {
      final n = time.winter ? _fall.length : 10;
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
