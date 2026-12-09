import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/services/activity_area.dart';
import '../../core/services/progress_service.dart';
import '../../core/services/sfx_service.dart';
import '../../core/widgets/fit_panel.dart';
import '../../core/widgets/pixel_logo.dart';
import '../../core/widgets/pressable.dart';
import '../reels/widgets/music_button.dart';
import 'arcade/arcade_kit.dart';
import 'arcade/quad_batch.dart';
import 'game_leaderboard.dart';
import 'game_pause_overlay.dart';
import 'game_pop_scope.dart';
import 'revive_overlay.dart';
import 'yumak_rules.dart';
import '../shop/earn.dart';
import '../shop/gold_coin.dart';
import '../shop/shop_contract.dart';

part 'yumak_painter.dart';

/// "Silly Yumak": yün yumağına sarılmış kedi, dönen tırmalama direğinden
/// seke seke iner (sarmal kule türü).
///
/// Parmakla sağa sola kaydırınca kule döner. Yumak keçe dilimlerde seker,
/// boşluklardan düşer; her geçilen halka puan, sekmeden art arda geçilen
/// halkalar kombo çarpanıdır. Üç halka art arda geçilince yumak alev alır ve
/// değdiği ilk halkayı (salatalıklar dahil) kırar. Salatalık dilimine değmek
/// oyunu bitirir. Her 10 halkada renk teması değişir.
///
/// Çizim gerçek piksel sanatıdır: dünya ~150 piksel genişlikte küçük bir
/// tuvale çizilir ve en-yakın-komşu ile büyütülür (tek ImageFilter katmanı).
/// Kule her karede iki `drawVertices` çağrısıyla çizilir (yumağın arkası ve
/// önü); kare başına bellek ayrılmaz, sprite'lar önbellekten gelir.
class YumakScreen extends StatefulWidget {
  const YumakScreen({super.key});

  @override
  State<YumakScreen> createState() => _YumakScreenState();
}

enum _Phase { ready, playing, dying, over }

class _Popup {
  _Popup(this.text, this.x, this.y, this.color, this.size);
  final String text;
  final double x, y; // x: sanat pikseli, y: dünya
  final Color color;
  final double size;
  double life = 0.9;
}

class _YumakScreenState extends State<YumakScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // ── Dünya ölçüleri (sanat pikseli) ──
  static const double ringR = 58; // halka dış yarıçapı
  static const double poleR = 14; // direk yarıçapı = halka iç yarıçapı
  static const double tilt = 0.34; // halkaların basıklığı (bakış açısı)
  static const double ringTh = 7; // halka kalınlığı (ön yüz)
  static const double spacing =
      80; // halkalar arası dikey mesafe (sekerken üst halkaya ~33 px boşluk)
  static const double ballR = 8.5;
  static const double ballOrbit = 36; // yumağın direk ekseninden uzaklığı
  static const double gravity = 540; // düşük: süzülür gibi
  static const double bounceH = 34;
  static const double maxFall = 400;
  static double get bounceV => math.sqrt(2 * gravity * bounceH);

  /// Halkanın yumak altındaki ön noktası, halka merkez çizgisinden bu kadar
  /// aşağıda görünür.
  static const double frontDrop = ballOrbit * tilt;

  final _rng = math.Random();
  late final Ticker _ticker;
  Duration? _last;
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final ValueNotifier<int> _hud = ValueNotifier(0);

  bool _paused = false;
  _Phase _phase = _Phase.ready;
  bool _reviveUsed = false;
  bool _reviving = false;
  bool _newRecord = false;
  bool _overShown = false;

  // Ekran
  double screenW = 390, screenH = 844, dpr = 1;
  double get px => math.max(2.0, math.min(screenW / 150, screenH / 300));
  double get artW => screenW / px;
  double get artH => screenH / px;
  double get anchor => artH * 0.36;

  // Kule
  late YumakLevel level;
  double rot = 0, t = 0;
  double _keyDir = 0;

  // Yumak (dünya y'si aşağı doğru artar; halka k'nin teması k·spacing'de)
  double ballY = -ballR, vy = 0;
  double squashT = 1; // 0 → temas anı, 1 → bitti
  double rollAcc = 0;
  double blinkT = 0, nextBlink = 3;
  double fireT = 0; // alev görünürlüğü 0..1
  bool fire = false;
  int combo = 0;

  // Skor
  int score = 0, rings = 0, maxCombo = 0, smashes = 0;

  /// Bu koşuda toplanan altınlar (oyun sonunda kumbaraya geçer).
  int coins = 0;

  /// [k]. halkanın boşluğunda altın var mı (~%30, sabit desen).
  static bool coinRing(int k) => k >= 1 && (k * 53) % 10 < 3;

  /// Halkadan geçerken altını topla ([bonus]: alevli/kırma ikiye katlar).
  void _takeCoin(YumakRing r, {bool bonus = false}) {
    if (!coinRing(r.index)) return;
    final got = bonus ? 2 : 1;
    coins += got;
    SfxService.instance.coin(coins);
    popups.add(_Popup('+$got ALTIN', artW / 2 - 22, ringY(r.index) - 4,
        const Color(0xFFFFC93C), 13));
  }

  int stage = 0;
  double scorePop = 0;
  double stageBlend = 1; // tema geçişi 0..1
  int fromStage = 0;
  double bannerT = 99;

  // Ölüm
  double dieT = 0;
  YumakRing? _deathRing;

  // Kamera
  double camY = 0, camGoal = 0;

  // Efektler
  final particles = ParticleSystem();
  final shake = Shake();
  final List<_Popup> popups = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SfxService.instance.init();
    LeaderboardGame.yumak.syncLocalBest().ignore();
    _resetWorld();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  @override
  void didChangeMetrics() {
    if (_phase == _Phase.playing) _pause();
  }

  void _pause() {
    if (_paused || _phase == _Phase.over) return;
    _ticker.stop();
    _last = null;
    _keyDir = 0;
    setState(() => _paused = true);
  }

  void _resume() {
    if (WidgetsBinding.instance.lifecycleState != null &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    _last = null;
    setState(() => _paused = false);
    _ticker.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _frame.dispose();
    _hud.dispose();
    super.dispose();
  }

  // ───────────────────────── Kurulum ─────────────────────────
  void _resetWorld() {
    level = YumakLevel(_rng.nextInt(1 << 30));
    rot = 0;
    t = 0;
    ballY = -ballR;
    vy = -bounceV * 0.6;
    squashT = 1;
    fire = false;
    fireT = 0;
    combo = score = rings = maxCombo = smashes = coins = 0;
    stage = fromStage = 0;
    stageBlend = 1;
    bannerT = 99;
    dieT = 0;
    _deathRing = null;
    camGoal = camY = ballY - anchor;
    particles.clear();
    popups.clear();
    shake.reset();
    _overShown = false;
    _hud.value++;
  }

  double ringY(int k) => k * spacing;

  // ───────────────────────── Döngü ─────────────────────────
  void _tick(Duration now) {
    final last = _last;
    _last = now;
    if (last == null) return;
    final dt = (now - last).inMicroseconds / 1e6;
    if (dt <= 0) return;
    // Geçen süre kadar, ≤ 1/120 sn'lik eşit alt adımlarla ilerle (hızlı
    // düşüşte halka atlanmaz, titrek karelerde hareket düzgün kalır).
    final frame = math.min(dt, 0.05);
    final n = math.max(1, (frame * 120).ceil());
    for (var i = 0; i < n; i++) {
      _update(frame / n);
    }
    _frame.value++;
  }

  void _update(double dt) {
    t += dt;
    shake.update(dt);
    particles.update(dt);
    scorePop = math.max(0, scorePop - dt * 5);
    bannerT += dt;
    if (stageBlend < 1) stageBlend = math.min(1, stageBlend + dt / 0.8);
    for (final p in popups) {
      p.life -= dt;
    }
    popups.removeWhere((p) => p.life <= 0);
    squashT = math.min(1, squashT + dt / 0.16);
    fireT =
        fire ? math.min(1, fireT + dt / 0.15) : math.max(0, fireT - dt / 0.25);

    // Göz kırpma
    blinkT += dt;
    if (blinkT > nextBlink) {
      blinkT = 0;
      nextBlink = 2.2 + _rng.nextDouble() * 2.8;
    }

    // Kırılan halkaların parçaları
    final top = _topRing(), bottom = _bottomRing();
    for (var k = top; k <= bottom; k++) {
      final r = level.ring(k);
      if (r.broken) r.breakT += dt;
    }

    if (_keyDir != 0 && _phase != _Phase.dying && _phase != _Phase.over) {
      _rotate(_keyDir * 4.2 * dt);
    }

    switch (_phase) {
      case _Phase.ready:
      case _Phase.playing:
        _physics(dt);
        if (fire && _rng.nextDouble() < dt * 40) _ember();
      case _Phase.dying:
        dieT += dt;
        if (dieT > 0.95 && !_reviving && !_overShown) _onDeathSettled();
      case _Phase.over:
        break;
    }

    // Kamera yalnız aşağı iner; sekerken sabit kalır.
    camGoal = math.max(camGoal, ballY - anchor);
    final d = camGoal - camY;
    camY += d * math.min(1, dt * 9);
  }

  void _rotate(double by) {
    rot += by;
    // Kule dönerken yumak da yuvarlanıyormuş gibi (iplik dönüşü).
    rollAcc += by.abs();
  }

  void _physics(double dt) {
    final prevBottom = ballY + ballR;
    vy = math.min(maxFall, vy + gravity * dt);
    ballY += vy * dt;
    rollAcc += vy.abs() * dt * 0.02;
    if (vy <= 0) return;
    final bottom = ballY + ballR;
    // Bu adımda yüzeyini geçtiğimiz halkalar (yukarıdan aşağı).
    final k0 = (prevBottom / spacing).ceil();
    final k1 = (bottom / spacing).floor();
    for (var k = math.max(0, k0); k <= k1; k++) {
      final r = level.ring(k);
      if (r.passed || r.broken) continue;
      final cell =
          _phase == _Phase.ready ? YumakCell.felt : r.frontCell(rot, t);
      if (cell == YumakCell.gap) {
        _pass(r);
        continue;
      }
      if (fire) {
        _smash(r);
        return;
      }
      if (cell == YumakCell.cucumber) {
        ballY = ringY(k) - ballR;
        _die(r);
        return;
      }
      _bounce(k);
      return;
    }
  }

  void _bounce(int k) {
    ballY = ringY(k) - ballR;
    final hard = vy > bounceV * 1.4;
    vy = -bounceV;
    squashT = 0;
    if (combo >= 2) {
      // Kombo bitti: kısa bir "puf".
      particles.burst(artW / 2, ringY(k), 6,
          const [Color(0xFFFFE0B0), Color(0xFFFFC2D6), Color(0xFFFFFFFF)],
          speed: 40,
          life: 0.35,
          size: 1.6,
          gravity: 60,
          angle: -math.pi / 2,
          spread: math.pi);
    }
    combo = 0;
    _fluff(k, hard ? 6 : 3);
    SfxService.instance.yumakBounce();
    if (hard) HapticFeedback.lightImpact();
  }

  void _pass(YumakRing r) {
    r.passed = true;
    if (_phase == _Phase.ready) return;
    combo++;
    rings++;
    maxCombo = math.max(maxCombo, combo);
    final pts = yumakPoints(combo, r.stage);
    score += pts;
    scorePop = 1;
    _takeCoin(r, bonus: combo >= kYumakFireCombo);
    popups.add(_Popup(
        '+$pts',
        artW / 2 + 20,
        ringY(r.index) - 6,
        combo >= kYumakFireCombo
            ? const Color(0xFFFFD36A)
            : combo == 2
                ? const Color(0xFFFFC2D6)
                : Colors.white,
        combo >= kYumakFireCombo ? 16 : 13));
    SfxService.instance.yumakPass(combo);
    if (combo == kYumakFireCombo && !fire) {
      fire = true;
      SfxService.instance.yumakFire();
      HapticFeedback.mediumImpact();
      shake.kick(1.2, 0.2);
    }
    _checkStage(r.index + 1);
    _hud.value++;
  }

  void _smash(YumakRing r) {
    r
      ..passed = true
      ..broken = true
      ..breakT = 0;
    combo++;
    rings++;
    smashes++;
    maxCombo = math.max(maxCombo, combo);
    final pts = yumakPoints(combo, r.stage) * 2;
    score += pts;
    scorePop = 1;
    _takeCoin(r, bonus: true);
    popups.add(_Popup('KIRDIN! +$pts', artW / 2, ringY(r.index) - 10,
        const Color(0xFFFFB347), 17));
    fire = false;
    combo = 0;
    // Enkazdan seker: kırmanın ardından oyuncuya dönmek için zaman kalır.
    ballY = ringY(r.index) - ballR;
    vy = -bounceV * 0.85;
    squashT = 0;
    final th = yumakTheme(r.stage);
    particles.burst(
        artW / 2,
        ringY(r.index),
        26,
        [
          Color(th.felt),
          Color(th.feltLight),
          Color(th.feltSide),
          const Color(0xFFFFD36A),
          const Color(0xFFFF9A3C)
        ],
        speed: 120,
        life: 0.7,
        size: 2.2,
        gravity: 260,
        spread: math.pi * 2);
    shake.kick(2.5, 0.28);
    SfxService.instance.yumakSmash();
    HapticFeedback.heavyImpact();
    _checkStage(r.index + 1);
    _hud.value++;
  }

  void _checkStage(int passedRings) {
    final s = passedRings ~/ kYumakRingsPerStage;
    if (s <= stage) return;
    fromStage = stage;
    stage = s;
    stageBlend = 0;
    bannerT = 0;
    SfxService.instance.yumakStage();
  }

  void _die(YumakRing r) {
    _deathRing = r..squashed = true;
    vy = 0;
    squashT = 0;
    fire = false;
    combo = 0;
    dieT = 0;
    particles.burst(artW / 2, ringY(r.index) - 2, 16,
        const [Color(0xFFA9DB86), Color(0xFFD6F0B5), Color(0xFF2F7A4A)],
        speed: 70,
        life: 0.6,
        size: 1.8,
        gravity: 220,
        angle: -math.pi / 2,
        spread: math.pi * 1.2);
    shake.kick(3, 0.35);
    SfxService.instance.yumakDie();
    HapticFeedback.heavyImpact();
    setState(() => _phase = _Phase.dying);
  }

  void _onDeathSettled() {
    if (!_reviveUsed && score > 0) {
      setState(() => _reviving = true);
      return;
    }
    _finish();
  }

  void _doRevive() {
    final r = _deathRing;
    setState(() {
      _reviveUsed = true;
      _reviving = false;
      _phase = _Phase.playing;
    });
    if (r != null) {
      r
        ..defuse()
        ..squashed = false;
      ballY = ringY(r.index) - ballR;
    }
    vy = -bounceV;
    squashT = 0;
    particles.burst(artW / 2, ballY, 18,
        const [Color(0xFFFFFFFF), Color(0xFFFFF3B0), Color(0xFFFFC2D6)],
        speed: 70, life: 0.6, size: 1.6, spread: math.pi * 2);
    popups.add(_Popup(
        'İKİNCİ ŞANS!', artW / 2, ballY - 18, const Color(0xFFB8F5D8), 15));
  }

  void _giveUp() {
    setState(() => _reviving = false);
    _finish();
  }

  void _finish() {
    GoldRewards.instance
        .reward(context, EarnSource.yumak, EarnRules.collected(coins))
        .ignore();
    LeaderboardGame.yumak.report(score).ignore();
    final best = ProgressService.instance.yumakHigh;
    ProgressService.instance.submitYumakScore(score).then((rec) {
      if (!mounted) return;
      if (rec) {
        setState(() => _newRecord = true);
        SfxService.instance.medal();
      }
    });
    setState(() {
      _phase = _Phase.over;
      _overShown = true;
      _newRecord = score > best;
    });
  }

  void _restart() {
    setState(() {
      _phase = _Phase.ready;
      _reviveUsed = false;
      _reviving = false;
      _newRecord = false;
      _resetWorld();
    });
  }

  void _start() {
    if (_phase != _Phase.ready || _paused) return;
    setState(() => _phase = _Phase.playing);
  }

  // ───────────────────────── Efektler ─────────────────────────
  void _fluff(int k, int n) {
    particles.burst(artW / 2, ringY(k) - 1, n,
        const [Color(0xFFFFC2D6), Color(0xFFFF80AB), Color(0xFFFFFFFF)],
        speed: 34,
        life: 0.4,
        size: 1.4,
        gravity: 120,
        angle: -math.pi / 2,
        spread: math.pi * 0.9);
  }

  void _ember() {
    particles.burst(artW / 2 + (_rng.nextDouble() - 0.5) * 10, ballY - 4, 1,
        const [Color(0xFFFFD36A), Color(0xFFFF9A3C), Color(0xFFFFF3B0)],
        speed: 30,
        life: 0.45,
        size: 1.3,
        gravity: -140,
        angle: -math.pi / 2,
        spread: 1.4);
  }

  int _topRing() => math.max(0, ((camY - ringR * tilt - 20) / spacing).floor());
  int _bottomRing() =>
      math.max(0, ((camY + artH + ringR * tilt + 20) / spacing).ceil());

  // ───────────────────────── Girdi ─────────────────────────
  void _onDrag(double dx) {
    if (_paused || _phase == _Phase.dying || _phase == _Phase.over) return;
    _start();
    // Telefon genişliği boyunca kaydırma ≈ 1 tur (geniş ekranda da aynı his).
    _rotate(dx / screenW.clamp(240.0, 520.0) * math.pi * 2.1);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    final k = e.logicalKey;
    final left =
        k == LogicalKeyboardKey.arrowLeft || k == LogicalKeyboardKey.keyA;
    final right =
        k == LogicalKeyboardKey.arrowRight || k == LogicalKeyboardKey.keyD;
    if (!left && !right) return KeyEventResult.ignored;
    if (e is KeyDownEvent) {
      _start();
      _keyDir = right ? 1 : -1;
    } else if (e is KeyUpEvent) {
      if ((right && _keyDir > 0) || (left && _keyDir < 0)) _keyDir = 0;
    }
    return KeyEventResult.handled;
  }

  // ───────────────────────── Test yardımcıları ─────────────────────────
  @visibleForTesting
  String get phaseName => _phase.name;

  @visibleForTesting
  void debugStart() => _start();

  @visibleForTesting
  void debugRevive() => _doRevive();

  @visibleForTesting
  void debugGiveUp() => _giveUp();

  /// Testlerde: kuleyi, yumağın altındaki halkanın en yakın boşluğu (yoksa
  /// keçe) öne gelecek şekilde çevirir. [die] ise salatalığa yönelir.
  @visibleForTesting
  void autopilot({bool die = false}) {
    if (_phase == _Phase.ready) _start();
    if (_phase != _Phase.playing) return;
    final k = ((ballY + ballR) / spacing).ceil();
    final r = level.ring(k);
    final front = r.frontCell(rot, t);
    // Halkaya çok yakınken (düşerken) salatalığın üstünden geçmemek için
    // güvenli dilimde bekle.
    final near = vy > 0 && ringY(k) - (ballY + ballR) < 22;
    if (!die && near && front != YumakCell.cucumber) return;
    double? nearest(YumakCell want, [YumakCell? or]) {
      double? best;
      for (var s = 0; s < kYumakSectors; s++) {
        if (r.cells[s] != want && r.cells[s] != or) continue;
        // Dilim ortası öne gelsin: -(rot + off) = (s + .5)·açı
        final target = -(s + 0.5) * kYumakSectorAngle - r.offsetAt(t);
        var d = (target - rot) % (2 * math.pi);
        if (d > math.pi) d -= 2 * math.pi;
        if (best == null || d.abs() < best.abs()) best = d;
      }
      return best;
    }

    // Halkaya varış süresi: o ana kadar dönebildiği kadar boşluğa ilerler;
    // varacağı yer salatalık olacaksa en yakın güvenli dilime gider.
    final d = math.max(0.0, ringY(k) - (ballY + ballR));
    final tArr = (-vy + math.sqrt(vy * vy + 2 * gravity * d)) / gravity;
    final gap = nearest(YumakCell.gap);
    double? best;
    if (die) {
      best = nearest(YumakCell.cucumber) ?? gap;
    } else if (near || gap == null) {
      best = nearest(YumakCell.felt, YumakCell.gap);
    } else {
      final reach = math.max(0.0, tArr - 0.08) * 0.09 * 60;
      final land = gap.sign * math.min(gap.abs(), reach);
      best = r.frontCell(rot + land, t + tArr) == YumakCell.cucumber
          ? nearest(YumakCell.felt, YumakCell.gap)
          : land;
    }
    if (best == null) return;
    final step = math.min(best.abs(), near ? 0.14 : 0.09);
    _rotate(best.sign * step);
  }

  // ───────────────────────── Arayüz ─────────────────────────
  @override
  Widget build(BuildContext context) =>
      ActivityAreaScope(area: 'yumak', child: _areaBody(context));

  Widget _areaBody(BuildContext context) => GamePopScope(
      playing: _phase == _Phase.playing && !_paused, child: _screen(context));

  Widget _screen(BuildContext context) {
    final best = ProgressService.instance.yumakHigh;
    dpr = MediaQuery.devicePixelRatioOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF1C0B19),
      body: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        child: LayoutBuilder(builder: (context, c) {
          if (c.maxWidth > 0 && c.maxHeight > 0) {
            final changed =
                (screenW - c.maxWidth).abs() + (screenH - c.maxHeight).abs() >
                    1;
            screenW = c.maxWidth;
            screenH = c.maxHeight;
            if (changed && _phase == _Phase.ready) {
              camGoal = camY = ballY - anchor;
            }
          }
          // Dünya küçük bir tuvale çizilir; Transform en-yakın-komşu ile
          // büyütür: her sanat pikseli ekranda px×px'lik keskin kare olur.
          final k = px * dpr;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _start(),
            onHorizontalDragUpdate: (d) => _onDrag(d.delta.dx),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: ClipRect(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Transform.scale(
                          scale: k,
                          alignment: Alignment.topLeft,
                          filterQuality: FilterQuality.none,
                          child: SizedBox(
                            width: screenW / k + 1 / dpr,
                            height: screenH / k + 1 / dpr,
                            child: CustomPaint(
                                painter: _WorldPainter(this, repaint: _frame)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                          painter: _FxPainter(this, repaint: _frame)),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        _topBar(best),
                        _scoreHud(),
                      ],
                    ),
                  ),
                ),
                if (_phase == _Phase.ready) _readyOverlay(best),
                if (_reviving)
                  ReviveOverlay(onRevive: _doRevive, onGiveUp: _giveUp),
                if (_phase == _Phase.over && _overShown) _overOverlay(best),
                if (_paused) GamePauseOverlay(onResume: _resume),
              ],
            ),
          );
        }),
      ),
    );
  }

  static const _pixelFont = 'PixelifySans';

  void _openLeaderboard() {
    _pause();
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const GameLeaderboard(game: LeaderboardGame.yumak)));
  }

  Widget _topBar(int best) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 14, 4),
      child: Row(
        children: [
          _circleBtn(
              Icons.arrow_back_rounded, () => Navigator.of(context).maybePop()),
          const SizedBox(width: 6),
          const PixelLogo(kLogoSillyYumak, size: 24),
          const SizedBox(width: 6),
          const Expanded(
            child: Text(
              'Silly Yumak',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: _pixelFont,
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                shadows: [Shadow(color: Color(0xFF2B1220), blurRadius: 4)],
              ),
            ),
          ),
          _circleBtn(Icons.leaderboard_rounded, _openLeaderboard,
              label: 'İkimizin sıralaması'),
          const SizedBox(width: 6),
          MusicButton(onOpen: _pause),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PixelLogo(kLogoTrophy, size: 15),
                const SizedBox(width: 5),
                Text('$best',
                    style: const TextStyle(
                        fontFamily: _pixelFont,
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Skor, kombo ve aşama çubuğu. Yalnız değerler değişince yeniden kurulur.
  Widget _scoreHud() => ValueListenableBuilder<int>(
        valueListenable: _hud,
        builder: (context, _, __) {
          if (_phase == _Phase.ready) return const SizedBox.shrink();
          final inStage = rings % kYumakRingsPerStage;
          final th = yumakTheme(stage);
          return IgnorePointer(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                children: [
                  Text('$score',
                      key: const ValueKey('yumak-score'),
                      style: const TextStyle(
                        fontFamily: _pixelFont,
                        fontSize: 40,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                              color: Color(0xFF2B1220), offset: Offset(3, 3)),
                          Shadow(
                              color: Color(0xFF2B1220), offset: Offset(-2, -2)),
                        ],
                      )),
                  const SizedBox(height: 6),
                  // Aşama ilerlemesi: 10 piksel kare.
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < kYumakRingsPerStage; i++)
                        Container(
                          width: 9,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          decoration: BoxDecoration(
                            color: i < inStage
                                ? Color(th.feltLight)
                                : Colors.black.withValues(alpha: 0.35),
                            border: Border.all(
                                color: const Color(0xFF2B1220), width: 1.5),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _circleBtn(IconData icon, VoidCallback onTap,
      {String label = 'Oyunlara dön'}) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.3),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _readyOverlay(int best) {
    return IgnorePointer(
      child: Column(
        children: [
          const Spacer(flex: 5),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 24),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF2B1220).withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFFFC2D6), width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0xFF2B1220), offset: Offset(0, 4)),
              ],
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Silly Yumak',
                    style: TextStyle(
                      fontFamily: _pixelFont,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFC2D6),
                      shadows: [
                        Shadow(color: Color(0xFF8E2350), offset: Offset(2, 2)),
                      ],
                    )),
                SizedBox(height: 6),
                Text('Kaydır ve başla',
                    style: TextStyle(
                        fontFamily: _pixelFont,
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text(
                    'Kuleyi çevir, boşluklardan düş.\n'
                    'Kırmızı alanlara değme! 3 halka art arda = alev 🔥',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12.5)),
              ],
            ),
          ),
          const Spacer(flex: 2),
        ],
      ),
    );
  }

  Widget _overOverlay(int best) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width > size.height * 1.15;
    return Align(
      alignment: wide ? Alignment.centerRight : Alignment.bottomCenter,
      child: SafeArea(
        top: wide,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 460),
          curve: Curves.easeOutBack,
          builder: (context, v, child) => Transform.translate(
              offset: Offset(0, (1 - v) * 160),
              child: Opacity(opacity: v.clamp(0.0, 1.0), child: child)),
          child: GestureDetector(
            onTap: () {},
            onHorizontalDragUpdate: (_) {},
            child: FitPanel(
              padding: EdgeInsets.zero,
              alignment: wide ? Alignment.centerRight : Alignment.bottomCenter,
              child: Container(
                key: const ValueKey('yumak-over'),
                margin: wide
                    ? EdgeInsets.fromLTRB(
                        22, 52, math.max(22, size.width * 0.04), 14)
                    : const EdgeInsets.fromLTRB(22, 0, 22, 14),
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                constraints: BoxConstraints(
                    maxWidth: wide ? math.min(380, size.width * 0.36) : 380),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4E3C1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF2B1220), width: 3),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFF2B1220), offset: Offset(0, 6)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_newRecord ? 'Yeni Rekor!' : 'Yumak Durdu',
                        style: const TextStyle(
                          fontFamily: _pixelFont,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFD63F78),
                        )),
                    const SizedBox(height: 2),
                    Text(
                        'Aşama ${stage + 1} · ${yumakTheme(stage).name}'
                        '${smashes > 0 ? ' · $smashes kırma' : ''}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF8A5A3A))),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _stat('SKOR', '$score')),
                        Expanded(
                            child: _stat('EN İYİ', '${math.max(best, score)}')),
                        Expanded(child: _stat('HALKA', '$rings')),
                        Expanded(child: _stat('KOMBO', '$maxCombo')),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _btn('Tekrar Oyna', primary: true, onTap: _restart),
                    const SizedBox(height: 8),
                    _btn('Oyunlara Dön',
                        primary: false,
                        onTap: () => Navigator.of(context).maybePop()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Column(
        children: [
          Text(label,
              maxLines: 1,
              style: const TextStyle(
                  fontFamily: _pixelFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFC0892E))),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: const TextStyle(
                    fontFamily: _pixelFont,
                    fontSize: 26,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2B1220))),
          ),
        ],
      );

  Widget _btn(String label,
      {required bool primary, required VoidCallback onTap}) {
    return Pressable(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? const Color(0xFFFF80AB) : const Color(0xFFE2C998),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF2B1220), width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF2B1220), offset: Offset(0, 3)),
          ],
        ),
        child: Text(label,
            style: TextStyle(
                fontFamily: _pixelFont,
                color: primary ? Colors.white : const Color(0xFF2B1220),
                fontSize: 18,
                fontWeight: FontWeight.w700,
                shadows: primary
                    ? const [
                        Shadow(color: Color(0xFF8E2350), offset: Offset(1, 2))
                      ]
                    : null)),
      ),
    );
  }
}
