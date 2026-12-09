part of 'yumak_screen.dart';

/// Yumağın bütün karelerini (üç paletle) ve alevi önceden hazırlar
/// (bkz. `warmGameArt`).
Future<void> warmYumakArt() async {
  for (final palette in const [
    kYumakPalette,
    kYumakWarmPalette,
    kYumakHotPalette,
  ]) {
    for (final rows in [
      ...kYumakBall,
      ...kYumakBallBlink,
      kYumakBallDizzy,
      kYumakBallHappy,
    ]) {
      await SpriteBank.instance.warm(rows, palette: palette);
    }
  }
  for (final rows in kYumakFlame) {
    await SpriteBank.instance.warm(rows, palette: kYumakFlamePalette);
  }
}

// ═══════════════════════════ Çizim ═══════════════════════════
//
// Dünya "sanat pikseli" biriminde çizilir: tuval Transform ile en-yakın-
// komşu büyütüldüğü için 1 birim = ekranda keskin bir piksel karesi.
//
// Sıra (arkadan öne): gökyüzü → yumağın altındaki halkalar (en alttan
// yukarı; her halkada arka yarı → direk dilimi → ön yarı) → yumak ve alevi →
// yumağın üstündeki halkalar → parçacıklar. Halkalar iki `drawVertices`
// çağrısında toplu çizilir.

/// Halka çevresinin 10°'lik adımları (dilim başına 3 adım).
const int _steps = kYumakSectors * 3;
final Float64List _cosT = Float64List.fromList(
    [for (var i = 0; i <= _steps; i++) math.cos(i * 2 * math.pi / _steps)]);
final Float64List _sinT = Float64List.fromList(
    [for (var i = 0; i <= _steps; i++) math.sin(i * 2 * math.pi / _steps)]);

// Sabit renkler (ARGB).
// Tehlike dilimleri: koyu, doygun kırmızı; her temada keçeden net ayrılır.
const int _cuke = 0xFFE0353F, _cukeLight = 0xFFFF7468, _cukeSkin = 0xFFA81C2B;
const int _cukeSkinDark = 0xFF6E0F1B, _cukeSeed = 0xFFFFB0A6;
const int _sisal = 0xFFD9B27A, _sisalLight = 0xFFF0D3A0;
const int _sisalShade = 0xFFB88E58, _sisalDark = 0xFF8A6236;
const int _ink = 0xFF2B1220;

int _lerpArgb(int a, int b, double t) {
  int ch(int s) {
    final x = (a >> s) & 0xFF, y = (b >> s) & 0xFF;
    return (x + (y - x) * t).round().clamp(0, 255);
  }

  return (ch(24) << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
}

int _withAlpha(int argb, double a) =>
    ((a.clamp(0.0, 1.0) * 255).round() << 24) | (argb & 0x00FFFFFF);

class _WorldPainter extends CustomPainter {
  _WorldPainter(this.g, {required Listenable repaint})
      : super(repaint: repaint);
  final _YumakScreenState g;

  static final QuadBatch _back = QuadBatch(), _front = QuadBatch();
  static final Paint _vPaint = Paint()..isAntiAlias = false;

  // Halka başına geçici: dönmüş açının cos/sin değerleri.
  static final Float64List _c = Float64List(_steps + 1);
  static final Float64List _s = Float64List(_steps + 1);

  @override
  void paint(Canvas canvas, Size size) {
    // Bu tuvalin cihaz pikseli = sanat pikseli.
    final dpr = g.dpr;
    canvas.save();
    canvas.scale(1 / dpr);
    final w = size.width * dpr, h = size.height * dpr;
    final sh = g.shake.offset;
    final cam = (g.camY - sh.dy).roundToDouble();
    final cx = (w / 2 + sh.dx).roundToDouble();

    _sky(_back, w, h, cam);

    // Yumağın hemen altındaki halka: bu ve altındakiler yumağın arkasında.
    final ballRing =
        ((g.ballY - _YumakScreenState.ballR * 0.2) / _YumakScreenState.spacing)
            .ceil();
    final top = g._topRing(), bottom = g._bottomRing();

    // En alttaki halkanın altından ekran sonuna direk.
    _pole(_back, cx, g.ringY(bottom) - cam - _YumakScreenState.frontDrop, h);
    for (var k = bottom; k >= top; k--) {
      final batch = k >= ballRing ? _back : _front;
      _ring(batch, g.level.ring(k), cx, cam, k == top);
      if (k == ballRing) _shadow(batch, cx, cam, k);
    }
    _back.flush(canvas, _vPaint);

    _ball(canvas, cx, cam);

    _front.flush(canvas, _vPaint);
    _particles(canvas, cam);
    canvas.restore();
  }

  // ───────────── Gökyüzü ─────────────
  void _sky(QuadBatch b, double w, double h, double cam) {
    final now = yumakTheme(g.stage), was = yumakTheme(g.fromStage);
    final k = Curves.easeInOut.transform(g.stageBlend);
    final top = _lerpArgb(was.skyTop, now.skyTop, k);
    final bot = _lerpArgb(was.skyBottom, now.skyBottom, k);
    // 8 düz bant: piksel sanatı geçişi (yumuşak gradyan yerine).
    const bands = 8;
    for (var i = 0; i < bands; i++) {
      final y0 = (h * i / bands).floorToDouble();
      final y1 = (h * (i + 1) / bands).ceilToDouble();
      b.rect(0, y0, w, y1 - y0, _lerpArgb(top, bot, i / (bands - 1)));
    }
    // Yavaş kayan, yer yer parlayan piksel tozları (paralaks).
    final speck = _lerpArgb(was.speck, now.speck, k);
    for (var i = 0; i < 34; i++) {
      final fx = ((i * 0.6180339 + 0.13) % 1.0);
      final fy = ((i * 0.3819660 + 0.71) % 1.0);
      final y = (fy * (h + 40) - cam * 0.18) % (h + 40) - 20;
      final x = (fx * w).floorToDouble();
      final tw = math.sin(g.t * 1.7 + i * 2.3);
      final s = i % 5 == 0 && tw > 0.6 ? 2.0 : 1.0;
      b.rect(x, y.floorToDouble(), s, s,
          tw > 0.6 ? _lerpArgb(speck, 0xFFFFFFFF, 0.35) : speck);
    }
  }

  // ───────────── Direk (sisal ip sarılı) ─────────────
  void _pole(QuadBatch b, double cx, double y0, double y1) {
    if (y1 <= y0) return;
    const r = _YumakScreenState.poleR;
    final l = cx - r;
    b.rect(l, y0, r * 2, y1 - y0, _sisal);
    b.rect(l, y0, 2, y1 - y0, _sisalShade);
    b.rect(cx + r - 4, y0, 4, y1 - y0, _sisalShade);
    b.rect(cx + r - 1.5, y0, 1.5, y1 - y0, _sisalDark);
    b.rect(cx - r * 0.45, y0, 2, y1 - y0, _sisalLight);
    // İp sargıları: kule döndükçe yukarı aşağı kayan eğik çizgiler.
    const pitch = 5.0;
    final phase = (g.rot * 9) % pitch;
    var y = ((y0 - phase) / pitch).floorToDouble() * pitch + phase;
    for (; y < y1; y += pitch) {
      final a = math.max(y, y0), bb = math.min(y + 3, y1);
      if (bb <= a) continue;
      b.quadXY(l, a, cx + r, a + 2, cx + r, bb + 2, l, bb,
          _withAlpha(_sisalDark, 0.55));
    }
  }

  // ───────────── Halka ─────────────
  void _ring(QuadBatch b, YumakRing r, double cx, double cam, bool isTop) {
    const rr = _YumakScreenState.ringR, r0 = _YumakScreenState.poleR;
    const tl = _YumakScreenState.tilt, th = _YumakScreenState.ringTh;
    var cy = g.ringY(r.index) - cam - _YumakScreenState.frontDrop;
    var ox = 0.0, alpha = 1.0;
    final a = g.rot + r.offsetAt(g.t);
    final ca = math.cos(a), sa = math.sin(a);
    for (var i = 0; i <= _steps; i++) {
      // cos/sin(θ + a)
      _c[i] = _cosT[i] * ca - _sinT[i] * sa;
      _s[i] = _sinT[i] * ca + _cosT[i] * sa;
    }
    final theme = yumakTheme(r.stage);
    var spread = 0.0;
    // Direk dilimi halkanın gerçek yerinde kalır (kırık parçalar düşse de).
    final poleTop = isTop ? -2.0 : cy - _YumakScreenState.spacing;
    final poleBottom = cy + r0 * tl + 1;
    if (r.broken) {
      final bt = r.breakT;
      if (bt > 0.55) {
        _pole(b, cx, poleTop, poleBottom);
        return;
      }
      spread = bt * 95;
      cy += 260 * bt * bt;
      alpha = 1 - bt / 0.55;
      ox = 0;
    }

    // Arka yarı (direğin arkası)
    _half(b, r, cx + ox, cy, rr, r0, tl, th, theme,
        back: true, spread: spread, alpha: alpha);
    // Direk dilimi: bu halkadan bir üstteki halkaya kadar.
    _pole(b, cx, poleTop, poleBottom);
    // Ön yarı
    _half(b, r, cx + ox, cy, rr, r0, tl, th, theme,
        back: false, spread: spread, alpha: alpha);
  }

  void _half(QuadBatch b, YumakRing r, double cx, double cy, double rr,
      double r0, double tl, double th, YumakTheme theme,
      {required bool back, required double spread, required double alpha}) {
    final cells = r.cells;
    // Boşluk duvarları önce: önlerindeki dilimler onları doğru örtsün.
    _walls(b, r, cx, cy, rr, r0, tl, th, theme, spread, alpha, back: back);
    // Adımları önce kenarlardan öne doğru sırala: ön yüzler doğru örtüşsün.
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < _steps; i++) {
        final cell = cells[i ~/ 3];
        if (cell == YumakCell.gap) continue;
        final cm = (_c[i] + _c[i + 1]) * 0.5;
        if ((cm < 0) != back) continue;
        // pass 0: yanlar (|sin| büyük), pass 1: tam ön/arka (|cos| > .7)
        if ((cm.abs() > 0.7) != (pass == 1)) continue;
        final sm = (_s[i] + _s[i + 1]) * 0.5;
        final dx = sm * spread, dy = cm * spread * tl;
        _step(b, i, cell, cx + dx, cy + dy, rr, r0, tl, th, theme, cm, alpha,
            r.squashed);
      }
    }
  }

  void _step(
      QuadBatch b,
      int i,
      YumakCell cell,
      double cx,
      double cy,
      double rr,
      double r0,
      double tl,
      double th,
      YumakTheme theme,
      double cm,
      double alpha,
      bool squashed) {
    final c0 = _c[i], c1 = _c[i + 1], s0 = _s[i], s1 = _s[i + 1];
    double x(double rad, double s) => (cx + rad * s);
    double y(double rad, double c) => (cy + rad * tl * c);

    final cuke = cell == YumakCell.cucumber;
    // Derinlik sisi: arkaya gittikçe hafifçe koyulaşır. Sürekli değişir;
    // basamaklı bantlar dönerken renkleri birden atlatıyordu.
    final fog = (1 - cm) * 0.5 * 0.26;
    int shade(int base, int dark) => _lerpArgb(base, dark, fog);

    // Dış yan yüz (yalnız kameraya dönük kısım: cos > 0). Işık önden-soldan;
    // kenara döndükçe yumuşakça kararır.
    if (cm > 0) {
      final side = cuke ? _cukeSkin : theme.feltSide;
      final sideDark = cuke ? _cukeSkinDark : theme.feltDark;
      final sm = (s0 + s1) * 0.5;
      final light = (0.75 * cm - 0.35 * sm).clamp(0.0, 1.0);
      final sc = _lerpArgb(side, sideDark, 0.5 * (1 - light));
      final ax = x(rr, s0), ay = y(rr, c0), bx = x(rr, s1), by = y(rr, c1);
      b.quadXY(ax, ay, bx, by, bx, by + th, ax, ay + th, _withAlpha(sc, alpha));
      // Alt kontur (1 piksel).
      b.quadXY(ax, ay + th - 1, bx, by + th - 1, bx, by + th, ax, ay + th,
          _withAlpha(sideDark, alpha));
    }

    // Üst yüz: iç → dış halka bantları.
    void band2(double ra, double rb, int col) {
      b.quadXY(x(ra, s0), y(ra, c0), x(rb, s0), y(rb, c0), x(rb, s1), y(rb, c1),
          x(ra, s1), y(ra, c1), _withAlpha(col, alpha));
    }

    if (cuke) {
      final flesh = squashed ? _lerpArgb(_cuke, 0xFF4A0A12, 0.4) : _cuke;
      band2(r0, rr - 4, shade(flesh, _cukeSkinDark));
      band2(rr - 4, rr - 2, shade(_cukeLight, _cuke));
      band2(rr - 2, rr, shade(_cukeSkin, _cukeSkinDark));
      // Parlama pikselleri: dilim ortasında, az ve sade.
      if (i % 3 == 1) {
        final sx = x(rr * 0.62, (s0 + s1) / 2),
            sy = y(rr * 0.62, (c0 + c1) / 2);
        b.rect(sx.floorToDouble(), sy.floorToDouble(), 1, 1,
            _withAlpha(_cukeSeed, alpha));
      }
    } else {
      final base = shade(theme.felt, theme.feltDark);
      band2(r0, r0 + 3, shade(theme.feltSide, theme.feltDark)); // direk dibi
      band2(r0 + 3, rr - 2.5, base);
      // Dış kenar parlaklığı (önde) / gölge (arkada).
      band2(rr - 2.5, rr,
          _lerpArgb(theme.feltLight, theme.feltSide, (1 - cm) * 0.5 * 0.7));
    }
  }

  /// Boşluk kenarlarındaki dik duvarlar (kameraya dönük olanlar).
  void _walls(
      QuadBatch b,
      YumakRing r,
      double cx,
      double cy,
      double rr,
      double r0,
      double tl,
      double th,
      YumakTheme theme,
      double spread,
      double alpha,
      {required bool back}) {
    final cells = r.cells;
    for (var s = 0; s < kYumakSectors; s++) {
      final cur = cells[s], next = cells[(s + 1) % kYumakSectors];
      if ((cur == YumakCell.gap) == (next == YumakCell.gap)) continue;
      final i = (s + 1) * 3; // sınır adımı
      final c = _c[i], sn = _s[i];
      if ((c < 0) != back) continue;
      // Duvar, dolu dilimin boşluğa bakan uç yüzüdür. Açı arttıkça teğetin
      // kameraya doğru bileşeni −sin: dolu dilim sınırın önündeyse (boşluk
      // sonra) yüz +θ'ya, değilse −θ'ya bakar. Arkası dönük duvar çizilmez;
      // dönerken genişliği |sin| ile sıfırdan büyüdüğü için atlama olmaz.
      final facing = cur == YumakCell.gap ? sn : -sn;
      if (facing <= 0) continue;
      final solid = cur == YumakCell.gap ? next : cur;
      // Yan yüzle aynı ışık: kameraya döndükçe aydınlanır.
      final base = solid == YumakCell.cucumber ? _cukeSkin : theme.feltSide;
      final dark = solid == YumakCell.cucumber ? _cukeSkinDark : theme.feltDark;
      final col = _lerpArgb(base, dark, 0.55 - 0.4 * facing);
      final dx = sn * spread, dy = c * spread * tl;
      final x0 = cx + dx + r0 * sn, y0 = cy + dy + r0 * tl * c;
      final x1 = cx + dx + rr * sn, y1 = cy + dy + rr * tl * c;
      b.quadXY(
          x0, y0, x1, y1, x1, y1 + th, x0, y0 + th, _withAlpha(col, alpha));
    }
  }

  /// Yumağın altındaki halkaya düşen gölge (yaklaştıkça büyür).
  void _shadow(QuadBatch b, double cx, double cam, int k) {
    final r = g.level.ring(k);
    if (r.broken || g._phase == _Phase.over) return;
    if (r.frontCell(g.rot, g.t) == YumakCell.gap) return;
    final dist = g.ringY(k) - (g.ballY + _YumakScreenState.ballR);
    if (dist > 60) return;
    final f = 1 - (dist / 60).clamp(0.0, 1.0);
    final hw = (4 + 4 * f).roundToDouble();
    final y = (g.ringY(k) - cam).roundToDouble();
    final col = _withAlpha(_ink, 0.18 + 0.22 * f);
    b.rect(cx - hw, y - 1, hw * 2, 2, col);
    b.rect(cx - hw + 2, y - 2, hw * 2 - 4, 1, col);
    b.rect(cx - hw + 2, y + 1, hw * 2 - 4, 1, col);
  }

  // ───────────── Yumak ─────────────
  static final Paint _sprite = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  void _drawRows(
      Canvas canvas, List<String> rows, Map<String, Color> pal, Rect dst) {
    final img = SpriteBank.instance.of(rows, palette: pal);
    canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        dst,
        _sprite);
  }

  void _ball(Canvas canvas, double cx, double cam) {
    const br = _YumakScreenState.ballR;
    final by = g.ballY - cam;
    final dying =
        g._phase == _Phase.dying || (g._phase == _Phase.over && !g._newRecord);

    // Ezilme / uzama: temas anında yassılaşır, havada hıza göre uzar.
    var sx = 1.0, sy = 1.0;
    final q = g.squashT;
    if (q < 1) {
      final e = math.sin(q * math.pi) * (1 - q);
      sx = 1 + 0.34 * e;
      sy = 1 - 0.30 * e;
    } else if (!dying) {
      final v = (g.vy.abs() / _YumakScreenState.maxFall).clamp(0.0, 1.0);
      sx = 1 - 0.10 * v;
      sy = 1 + 0.14 * v;
    }
    final wpx = (17 * sx).roundToDouble(), hpx = (17 * sy).roundToDouble();
    final left = (cx - wpx / 2).roundToDouble();
    final bottomY = (by + br).roundToDouble();
    final dst = Rect.fromLTWH(left, bottomY - hpx, wpx, hpx);

    // Alev (yumağın üstünde, iz gibi yukarı doğru)
    if (g.fireT > 0.01 && !dying) {
      final f = kYumakFlame[(g.t * 14).floor() % kYumakFlame.length];
      final fh = (26 * g.fireT).roundToDouble();
      final fw = (17 * (0.8 + 0.2 * g.fireT)).roundToDouble();
      final fd = Rect.fromLTWH((cx - fw / 2).roundToDouble(),
          (bottomY - hpx + 9 * sy - fh).roundToDouble(), fw, fh);
      _drawRows(canvas, f, kYumakFlamePalette, fd);
    }

    final pal = g.fire || g.fireT > 0.5
        ? kYumakHotPalette
        : g.combo >= 2
            ? kYumakWarmPalette
            : kYumakPalette;
    final List<String> rows;
    if (dying) {
      rows = kYumakBallDizzy;
    } else if (g._phase == _Phase.over && g._newRecord) {
      rows = kYumakBallHappy;
    } else {
      final fi = (g.rollAcc * 1.6).floor() % kYumakBall.length;
      rows = g.blinkT < 0.13 ? kYumakBallBlink[fi] : kYumakBall[fi];
    }
    _drawRows(canvas, rows, pal, dst);
  }

  // ───────────── Parçacıklar ─────────────
  static final QuadBatch _fx = QuadBatch();

  void _particles(Canvas canvas, double cam) {
    for (final p in g.particles.items) {
      final s = p.size.roundToDouble().clamp(1.0, 3.0);
      final a = p.t > 0.5
          ? 1.0
          : p.t > 0.25
              ? 0.7
              : 0.4;
      _fx.rect(p.x.floorToDouble(), (p.y - cam).floorToDouble(), s, s,
          _withAlpha(p.color.toARGB32(), a));
    }
    _fx.flush(canvas, _vPaint);
  }

  @override
  bool shouldRepaint(_WorldPainter old) => old.g != g;
}

/// Normal çözünürlükte üst katman: puan baloncukları ve aşama şeridi
/// (piksel yazı tipi okunaklı kalsın diye büyütülmüş tuvale çizilmez).
class _FxPainter extends CustomPainter {
  _FxPainter(this.g, {required Listenable repaint}) : super(repaint: repaint);
  final _YumakScreenState g;

  @override
  void paint(Canvas canvas, Size size) {
    final px = g.px;
    // Halka boşluklarında süzülen altınlar (geçince toplanır).
    if (g._phase != _Phase.ready) {
      final cp = (px * .9).clamp(1.5, 3.0);
      final tt = g.t;
      final k0 = math.max(1, (g.camY / _YumakScreenState.spacing).floor());
      final k1 =
          ((g.camY + size.height / px) / _YumakScreenState.spacing).ceil();
      for (var k = k0; k <= k1; k++) {
        if (!_YumakScreenState.coinRing(k)) continue;
        final r = g.level.ring(k);
        if (r.passed || r.broken) continue;
        final y = (g.ringY(k) - 9 - g.camY) * px + math.sin(tt * 4 + k) * 2;
        paintGoldCoin(canvas, g.artW / 2 * px - 4.5 * cp, y - 4.5 * cp, cp,
            squash: .4 + .6 * math.cos(tt * 3 + k).abs());
      }
      // Altın sayacı (sağ üst, puanın altında).
      final hy = MediaQuery.paddingOf(g.context).top + 96;
      paintGoldCoin(canvas, size.width - 64, hy, 2);
      drawOutlinedText(
          canvas, '${g.coins}', Offset(size.width - 30, hy + 9), 15,
          fill: const Color(0xFFFFE08A));
    }
    for (final p in g.popups) {
      final age = 0.9 - p.life;
      final y = (p.y - g.camY - age * 26) * px;
      final pop =
          age < 0.12 ? 0.6 + age / 0.12 * 0.5 : 1.1 - math.min(0.1, age);
      drawOutlinedText(canvas, p.text, Offset(p.x * px, y), p.size,
          fill: p.color, opacity: math.min(1, p.life / 0.3), scale: pop);
    }
    if (g.bannerT < 1.6) {
      final th = yumakTheme(g.stage);
      final a = g.bannerT < 0.2
          ? g.bannerT / 0.2
          : g.bannerT > 1.25
              ? (1.6 - g.bannerT) / 0.35
              : 1.0;
      final y = size.height * 0.62;
      final slide = g.bannerT < 0.2 ? (1 - g.bannerT / 0.2) * 40 : 0.0;
      drawOutlinedText(
          canvas, 'AŞAMA ${g.stage + 1}', Offset(size.width / 2 + slide, y), 26,
          fill: Color(th.feltLight), opacity: a);
      drawOutlinedText(canvas, th.name.toUpperCase(),
          Offset(size.width / 2 - slide, y + 28), 15,
          fill: Colors.white, opacity: a);
    }
  }

  @override
  bool shouldRepaint(_FxPainter old) => old.g != g;
}
