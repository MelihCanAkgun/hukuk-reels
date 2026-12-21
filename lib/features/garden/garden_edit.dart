import 'dart:math';
import 'dart:ui';

import 'garden_facing.dart';
import 'garden_items.dart';
import 'garden_lands.dart';

/// Uzun basma süresi, sürükleme eşiği, kenar kaydırma marjı ve ızgara adımı.
const Duration kEditLongPress = Duration(milliseconds: 380);
const double kEditMoveSlop = 6.0;
const double kEditEdgeMargin = 40.0;
const int kEditGridSnap = 2;
const int kEditBorderMargin = 2;
const double kEditReturnDuration = 0.25;
const double kEditSyncGlideDuration = 0.60;

/// Köy koordinatını 2 birimlik ızgaraya yuvarlar.
int snapToGardenGrid(double v) => (v / kEditGridSnap).round() * kEditGridSnap;

/// İki tam sayı dikdörtgenin içleri çakışıyor mu? (Kenardan değme serbest.)
bool rectsOverlap(Rectangle<int> a, Rectangle<int> b) =>
    a.left < b.left + b.width &&
    b.left < a.left + a.width &&
    a.top < b.top + b.height &&
    b.top < a.top + a.height;

bool _segmentIntersectsRect(
  double ax,
  double ay,
  double bx,
  double by,
  double x0,
  double y0,
  double x1,
  double y1,
) {
  var t0 = 0.0, t1 = 1.0;
  final dx = bx - ax, dy = by - ay;
  bool clip(double p, double q) {
    if (p == 0) return q >= 0;
    final r = q / p;
    if (p < 0) {
      if (r > t1) return false;
      if (r > t0) t0 = r;
    } else {
      if (r < t0) return false;
      if (r < t1) t1 = r;
    }
    return true;
  }

  return clip(-dx, ax - x0) &&
      clip(dx, x1 - ax) &&
      clip(-dy, ay - y0) &&
      clip(dy, y1 - ay) &&
      t0 <= t1;
}

double _pointToRectDistSq(
    double px, double py, double x0, double y0, double x1, double y1) {
  final dx = px < x0 ? x0 - px : (px > x1 ? px - x1 : 0.0);
  final dy = py < y0 ? y0 - py : (py > y1 ? py - y1 : 0.0);
  return dx * dx + dy * dy;
}

double _pointToSegDistSq(
    double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final len2 = dx * dx + dy * dy;
  if (len2 <= 1e-12) {
    final ex = px - ax, ey = py - ay;
    return ex * ex + ey * ey;
  }
  final t = (((px - ax) * dx + (py - ay) * dy) / len2).clamp(0.0, 1.0);
  final cx = ax + t * dx, cy = ay + t * dy;
  final ex = px - cx, ey = py - cy;
  return ex * ex + ey * ey;
}

/// [rect] ayak izi, [path] yolunun `width / 2` tamponlu alanına giriyor mu?
bool rectHitsPath(Rectangle<int> rect, GardenPath path) {
  final pts = path.points;
  if (pts.isEmpty || path.width <= 0) return false;
  final r = path.width / 2.0;
  final r2 = r * r;
  final x0 = rect.left.toDouble();
  final y0 = rect.top.toDouble();
  final x1 = (rect.left + rect.width).toDouble();
  final y1 = (rect.top + rect.height).toDouble();

  if (pts.length == 1) {
    final p = pts.first;
    return _pointToRectDistSq(p.x.toDouble(), p.y.toDouble(), x0, y0, x1, y1) <
        r2;
  }

  for (var i = 0; i + 1 < pts.length; i++) {
    final a = pts[i], b = pts[i + 1];
    final ax = a.x.toDouble(), ay = a.y.toDouble();
    final bx = b.x.toDouble(), by = b.y.toDouble();
    if (_segmentIntersectsRect(ax, ay, bx, by, x0, y0, x1, y1)) return true;
    var best = _pointToRectDistSq(ax, ay, x0, y0, x1, y1);
    final dB = _pointToRectDistSq(bx, by, x0, y0, x1, y1);
    if (dB < best) best = dB;
    for (final (cx, cy) in [
      (x0, y0),
      (x1, y0),
      (x0, y1),
      (x1, y1),
    ]) {
      final d = _pointToSegDistSq(cx, cy, ax, ay, bx, by);
      if (d < best) best = d;
    }
    if (best < r2) return true;
  }
  return false;
}

/// [item] eşyası ([nx], [ny]) köy ayak noktasına yerleştirilebilir mi?
///
/// Kurallar:
/// - eşya taşınabilir olmalı;
/// - ayak izi köy sınırları içinde (her kenardan 2 birim içeride);
/// - ev, gölet ve diğer eşyaların ayak iziyle çakışmaz;
/// - `onPath == false` ise hiçbir yol alanına girmez.
bool canPlaceGardenItem(
  GardenItem item,
  int nx,
  int ny,
  GardenVillage village,
  List<GardenItem> items, {
  bool winter = true,
  bool anyKind = false,
  Set<String> owned = const {},
}) {
  final spec = item.spec;
  if (!spec.movable && !anyKind) return false;
  final fp = item.moved(nx, ny).footprint;
  final worldW = village.w == kLandBaseW ? kLandWorldW : village.w;
  if (fp.left < kEditBorderMargin ||
      fp.top < kEditBorderMargin ||
      fp.left + fp.width > worldW - kEditBorderMargin ||
      fp.top + fp.height > village.h - kEditBorderMargin) {
    return false;
  }
  if (fp.right > kLandBaseW || nx >= kLandBaseW) {
    final footLand = landAt(nx, ny);
    for (final land in kGardenLands) {
      if (!owned.contains(land.id) &&
          (footLand == land || rectsOverlap(fp, land.rect(village.h)))) {
        return false;
      }
    }
  }
  if (rectsOverlap(fp, village.cottageRect)) return false;
  if (rectsOverlap(fp, village.pondRect)) return false;
  for (final other in items) {
    if (other.uid == item.uid) continue;
    if (!winter && other.kind == 'snowman') continue;
    if (rectsOverlap(fp, other.footprint)) return false;
  }
  if (!spec.onPath) {
    for (final path in village.paths) {
      if (rectHitsPath(fp, path)) return false;
    }
  }
  return true;
}

/// Parmak ekran kenarına [edgeMargin] (40 px) yaklaşınca kamerayı kaydıracak
/// ekran-piksel/sn hızını döndürür.
Offset computeEdgeAutoScroll(
  Offset screenPos,
  Size viewSize, {
  double edgeMargin = kEditEdgeMargin,
  double maxSpeed = 220,
}) {
  if (viewSize.isEmpty || edgeMargin <= 0) return Offset.zero;
  double axis(double pos, double span) {
    if (pos < edgeMargin) {
      return ((edgeMargin - pos) / edgeMargin).clamp(0.0, 1.0) * maxSpeed;
    }
    if (pos > span - edgeMargin) {
      return -((pos - (span - edgeMargin)) / edgeMargin).clamp(0.0, 1.0) *
          maxSpeed;
    }
    return 0;
  }

  return Offset(
    axis(screenPos.dx, viewSize.width),
    axis(screenPos.dy, viewSize.height),
  );
}

/// Sürükleme bırakılınca dönen sonuç.
class GardenDropResult {
  const GardenDropResult({
    required this.item,
    required this.x,
    required this.y,
    required this.valid,
    required this.moved,
    this.followers = const [],
  });

  final GardenItem item;
  final int x, y;
  final bool valid;
  final bool moved;

  /// Sıra seçiliyken eşyayla birlikte taşınan öteki parçalar (eski hâlleri);
  /// hepsi aynı (x - item.x, y - item.y) kadar kayar.
  final List<GardenItem> followers;
}

class _ItemGlide {
  _ItemGlide(this.fromX, this.fromY, this.toX, this.toY, this.duration);

  final double fromX, fromY, toX, toY, duration;
  double elapsed = 0;

  double get progress =>
      duration <= 0 ? 1.0 : (elapsed / duration).clamp(0.0, 1.0);

  Offset get position {
    final p = progress;
    final e = 1 - pow(1 - p, 3).toDouble();
    return Offset(fromX + (toX - fromX) * e, fromY + (toY - fromY) * e);
  }
}

/// Saf Dart bahçe düzenleme denetleyicisi: sürükle-bırak durumu, ızgaraya
/// tutunma, geçerlilik, geri kayma (0.25 sn), uzak oyuncu kayması (0.6 sn)
/// ve bırakma sıçraması.
class GardenEditController {
  Set<String> owned = const {};
  GardenItem? _dragging;
  List<GardenItem> _followers = const [];
  double _grabDx = 0, _grabDy = 0;
  int _ghostX = 0, _ghostY = 0;
  bool _ghostValid = false;
  double _dragElapsed = 0;

  final Map<String, _ItemGlide> _glides = {};
  final Map<String, double> _bounces = {};

  static const _bounceDuration = 0.26;

  bool get isDragging => _dragging != null;
  GardenItem? get dragging => _dragging;

  /// Sürüklenen eşyayla birlikte giden sıra parçaları.
  List<GardenItem> get followers => _followers;
  int get ghostDx => _ghostX - (_dragging?.x ?? _ghostX);
  int get ghostDy => _ghostY - (_dragging?.y ?? _ghostY);

  /// [uid] şu an elde mi (sürüklenen eşya ya da sıra parçası)?
  bool isLifted(String uid) =>
      _dragging?.uid == uid || _followers.any((f) => f.uid == uid);

  /// Elde olan her parçanın hayalet ayak izi.
  List<Rectangle<int>> get ghostFootprints => [
        if (_dragging != null) _dragging!.moved(_ghostX, _ghostY).footprint,
        for (final f in _followers)
          f.moved(f.x + ghostDx, f.y + ghostDy).footprint,
      ];

  bool _validAt(GardenVillage village, List<GardenItem> items, bool winter) {
    final lead = _dragging;
    if (lead == null) return false;
    if (_followers.isEmpty) {
      return canPlaceGardenItem(lead, _ghostX, _ghostY, village, items,
          owned: owned, winter: winter);
    }
    final group = {lead.uid, for (final f in _followers) f.uid};
    final rest = [
      for (final o in items)
        if (!group.contains(o.uid)) o
    ];
    final dx = ghostDx, dy = ghostDy;
    if (!canPlaceGardenItem(lead, _ghostX, _ghostY, village, rest,
        owned: owned, winter: winter)) {
      return false;
    }
    for (final f in _followers) {
      if (!canPlaceGardenItem(f, f.x + dx, f.y + dy, village, rest,
          owned: owned, winter: winter)) {
        return false;
      }
    }
    return true;
  }

  int get ghostX => _ghostX;
  int get ghostY => _ghostY;
  bool get ghostValid => _ghostValid;

  /// Kaldırılan eşyanın yukarı yükselmesi (1..2 birim yumuşak salınım).
  double get dragLift =>
      isDragging ? 1.0 + 0.5 * (1 + sin(_dragElapsed * 7.0)) : 0.0;

  /// Sürüklenen eşyanın hayalet ayak izi (köy koordinatı).
  Rectangle<int>? get ghostFootprint =>
      _dragging?.moved(_ghostX, _ghostY).footprint;

  bool get hasActiveAnimations =>
      isDragging || _glides.isNotEmpty || _bounces.isNotEmpty;

  /// [item] eşyasını sürüklemeye başlar; tutma farkını korur.
  bool startDrag(
    GardenItem item,
    Offset fingerVillage,
    GardenVillage village,
    List<GardenItem> items, {
    bool winter = true,
    List<GardenItem> followers = const [],
  }) {
    if (!item.spec.movable) return false;
    _dragging = item;
    _followers = [
      for (final f in followers)
        if (f.uid != item.uid && f.spec.movable) f
    ];
    _grabDx = item.x - fingerVillage.dx;
    _grabDy = item.y - fingerVillage.dy;
    _ghostX = item.x;
    _ghostY = item.y;
    _ghostValid = _validAt(village, items, winter);
    _dragElapsed = 0;
    for (final it in [item, ..._followers]) {
      _glides.remove(it.uid);
      _bounces.remove(it.uid);
    }
    return true;
  }

  /// Parmağın yeni köy konumuna göre eşyayı 2 birimlik ızgarada günceller.
  void updateDrag(
    Offset fingerVillage,
    GardenVillage village,
    List<GardenItem> items, {
    bool winter = true,
  }) {
    final item = _dragging;
    if (item == null) return;
    _ghostX = snapToGardenGrid(fingerVillage.dx + _grabDx);
    _ghostY = snapToGardenGrid(fingerVillage.dy + _grabDy);
    if (item.kind == 'cropPlot' && _followers.isEmpty) {
      final (x, y) = snapToPlots(item, _ghostX, _ghostY, items);
      _ghostX = x;
      _ghostY = y;
    }
    _ghostValid = _validAt(village, items, winter);
  }

  /// Sürüklemeyi bitirir: geçerliyse sıçrama başlatır, değilse 0.25 sn'de
  /// eski yerine kayar.
  GardenDropResult? endDrag() {
    final item = _dragging;
    if (item == null) return null;
    final nx = _ghostX, ny = _ghostY, valid = _ghostValid;
    final dx = nx - item.x, dy = ny - item.y;
    final moved = valid && (dx != 0 || dy != 0);
    final followers = _followers;
    _dragging = null;
    _followers = const [];
    _dragElapsed = 0;
    for (final it in [item, ...followers]) {
      if (!valid) {
        _glideBack(it, dx, dy);
      } else {
        triggerBounce(it.uid);
      }
    }
    return GardenDropResult(
      item: item,
      x: nx,
      y: ny,
      valid: valid,
      moved: moved,
      followers: followers,
    );
  }

  void _glideBack(GardenItem it, int dx, int dy) {
    if (dx == 0 && dy == 0) return;
    startGlide(
      it.uid,
      (it.x + dx).toDouble(),
      (it.y + dy).toDouble(),
      it.x.toDouble(),
      it.y.toDouble(),
      duration: kEditReturnDuration,
    );
  }

  /// Sürüklemeyi kaydetmeden iptal eder (ör. işletim sistemi kesintisi).
  void cancelDrag() {
    final item = _dragging;
    if (item == null) return;
    final dx = _ghostX - item.x, dy = _ghostY - item.y;
    final followers = _followers;
    _dragging = null;
    _followers = const [];
    _dragElapsed = 0;
    for (final it in [item, ...followers]) {
      _glideBack(it, dx, dy);
    }
  }

  /// Bir eşyayı eski yerinden yeni yerine kaydırır (uzak eşitleme: 0.6 sn).
  void startGlide(
    String uid,
    double fromX,
    double fromY,
    double toX,
    double toY, {
    double duration = kEditSyncGlideDuration,
  }) {
    if ((fromX - toX).abs() < 0.01 && (fromY - toY).abs() < 0.01) return;
    _glides[uid] = _ItemGlide(fromX, fromY, toX, toY, duration);
  }

  /// Geçerli bırakmada kısa bir zıplama başlatır.
  void triggerBounce(String uid) {
    _bounces[uid] = 0;
  }

  /// Sürükleme, kayma ve bırakma sıçramalarını [dt] saniye ilerletir.
  void update(double dt) {
    if (isDragging) _dragElapsed += dt;
    if (_glides.isNotEmpty) {
      final done = <String>[];
      _glides.forEach((uid, g) {
        g.elapsed += dt;
        if (g.elapsed >= g.duration) done.add(uid);
      });
      for (final uid in done) {
        _glides.remove(uid);
      }
    }
    if (_bounces.isNotEmpty) {
      final done = <String>[];
      _bounces.forEach((uid, age) {
        final next = age + dt;
        if (next >= _bounceDuration) {
          done.add(uid);
        } else {
          _bounces[uid] = next;
        }
      });
      for (final uid in done) {
        _bounces.remove(uid);
      }
    }
  }

  /// Eşyanın ekrandaki güncel köy ayak noktası (kayma varsa ara konum).
  Offset visualVillageFoot(GardenItem item) {
    final g = _glides[item.uid];
    if (g != null) return g.position;
    return Offset(item.x.toDouble(), item.y.toDouble());
  }

  /// Bırakma sıçraması için yukarı dikey kayma (0..2 birim).
  double bounceOffset(String uid) {
    final age = _bounces[uid];
    if (age == null) return 0;
    final p = (age / _bounceDuration).clamp(0.0, 1.0);
    return (sin(p * pi * 1.5).abs() * (1 - p) * 2.2);
  }
}

/// Mevcut yönü atlayarak ilk sığan yönü bulur.
GardenItem? nextFittingFacing(
    GardenItem it, GardenVillage village, List<GardenItem> items,
    {required bool winter, Set<String> owned = const {}}) {
  var dir = it.dir;
  for (var n = 1; n < facingCycle(it.kind).length; n++) {
    dir = nextFacing(it.kind, dir);
    final candidate = it.turned(dir);
    if (canPlaceGardenItem(candidate, it.x, it.y, village, items,
        owned: owned, winter: winter)) {
      return candidate;
    }
  }
  return null;
}

/// Yan çitler derinliğe, ön ve arka çitler enine uzar.
List<GardenItem> gardenRow(GardenItem it, List<GardenItem> items) {
  final vertical = it.dir.isOdd;
  int axis(GardenItem o) => vertical ? o.y : o.x;
  final same = [
    for (final o in items)
      if (o.kind == it.kind &&
          o.dir.isOdd == vertical &&
          (vertical ? o.x == it.x : o.y == it.y))
        o
  ]..sort((a, b) => axis(a).compareTo(axis(b)));
  final step = vertical ? it.spec.fh : it.spec.fw;
  bool joined(GardenItem a, GardenItem b) {
    final d = axis(b) - axis(a);
    // Köyün yatay çitlerinde küçük aralıklar var.
    return d >= step && d <= step + (vertical ? 0 : 2);
  }

  final i = same.indexWhere((o) => o.uid == it.uid);
  if (i < 0) return [it];
  var lo = i, hi = i;
  while (lo > 0 && joined(same[lo - 1], same[lo])) {
    lo--;
  }
  while (hi < same.length - 1 && joined(same[hi], same[hi + 1])) {
    hi++;
  }
  return same.sublist(lo, hi + 1);
}

List<GardenItem> gardenChainEnds(GardenItem anchor, List<GardenItem> items) {
  final row = gardenRow(anchor, items);
  final dx = anchor.dir.isOdd ? 0 : anchor.spec.fw;
  final dy = anchor.dir.isOdd ? anchor.spec.fh : 0;
  final ghost = GardenItem('shop-ghost', anchor.kind, 0, 0,
      variant: anchor.variant, dir: anchor.dir);
  return [
    ghost.moved(row.last.x + dx, row.last.y + dy),
    ghost.moved(row.first.x - dx, row.first.y - dy)
  ];
}

/// Çantadan kaldırılan eşya, parmak kalkınca da elde kalır. Yalnız onay
/// kayda gider. Başarısız kayıt aynı konumdan yeniden denenebilir.
class GardenPlacement {
  GardenPlacement(this.edit, this._place, {this.level = 1});

  final GardenEditController edit;
  final Future<bool> Function(GardenItem) _place;

  /// Çantadaki kaydın görünen seviyesi (yükseltilmiş eşya çantaya kalkınca
  /// seviyesini korur; önizleme ve etki halkası bu seviyeden çizilir).
  final int level;
  bool busy = false;

  GardenItem get item => edit.dragging!.moved(edit.ghostX, edit.ghostY);

  Future<bool> confirm() async {
    if (busy || !edit.ghostValid || !edit.isDragging) return false;
    busy = true;
    try {
      final ok = await _place(item);
      if (ok) edit.endDrag();
      return ok;
    } finally {
      busy = false;
    }
  }
}

/// Komşu tarlanın sırasına yaklaşan tarla ona tam oturur (28 × 12 aralık):
/// parmakla tek tek konan tarlalar da boşluksuz tek bir tarla olur.
(int, int) snapToPlots(GardenItem plot, int x, int y, List<GardenItem> items) {
  final w = plot.spec.fw, h = plot.spec.fh;
  var best = (x, y);
  var bestD = 1 << 20;
  for (final o in items) {
    if (o.kind != plot.kind || o.uid == plot.uid) continue;
    final dx = x - o.x, dy = y - o.y;
    if (dx.abs() > 2 * w || dy.abs() > 2 * h) continue;
    final c = (dx / w).round(), r = (dy / h).round();
    if (c == 0 && r == 0) continue;
    final nx = o.x + c * w, ny = o.y + r * h;
    final ex = (nx - x).abs(), ey = (ny - y).abs();
    if (ex > 6 || ey > 4) continue;
    final d = dx * dx + dy * dy;
    if (d < bestD) {
      bestD = d;
      best = (nx, ny);
    }
  }
  return best;
}

/// Ayak izleriyle hizala. Görünüşün üst ve yan çizim payı aralık eklemez.
List<GardenItem> gardenChainCandidates(
    GardenItem anchor, List<GardenItem> items) {
  final ghost = GardenItem('shop-ghost', anchor.kind, anchor.x, anchor.y,
      variant: anchor.variant, dir: anchor.dir);
  if (anchor.kind != 'picketFence' && anchor.kind != 'hedge') {
    // Adım ızgaraya (2 birim) yuvarlanır: tek ölçülü yapılar (kümes fh 11)
    // tek koordinata düşüp sonraki sürüklemede kaymasın.
    // Tarlalar aralıksız birleşir (28 × 12).
    final gap = anchor.kind == 'cropPlot' ? 0 : 2;
    int step(int f) =>
        (f + gap + kEditGridSnap - 1) ~/ kEditGridSnap * kEditGridSnap;
    final dx = step(anchor.spec.fw), dy = step(anchor.spec.fh);
    return [
      for (final sign in [1, -1]) ghost.moved(anchor.x + sign * dx, anchor.y),
      for (final sign in [1, -1]) ghost.moved(anchor.x, anchor.y + sign * dy),
    ];
  }
  final row = gardenRow(anchor, items);
  final forward = row.last.uid == anchor.uid;
  final fp = anchor.footprint;
  final horizontal = ghost.turned(0), vertical = ghost.turned(1);
  final w = horizontal.spec.fw, h = vertical.spec.fh;
  // Dönüşü yeni parçanın serbest ucuna bağla.
  final x = forward
      ? fp.right - vertical.spec.fw + vertical.spec.fw ~/ 2
      : fp.left + vertical.spec.fw ~/ 2;
  final y = forward ? anchor.y : fp.top + horizontal.spec.fh - 1;
  return [
    // Uçlar çapanın yönünü korur (arkası dönük sıra arkası dönük sürer).
    ...gardenChainEnds(anchor, items),
    if (anchor.dir.isOdd) ...[
      horizontal.moved(fp.right + w ~/ 2, y),
      horizontal.moved(fp.left - w + w ~/ 2, y),
    ] else ...[
      vertical.moved(x, fp.bottom + h - 1),
      vertical.moved(x, fp.top - 1),
    ]
  ];
}
