import 'dart:math';
import 'dart:ui';

import 'garden_facing.dart';
import 'garden_items.dart';
import 'garden_lands.dart';

/// Uzun basma süresi, sürükleme eşiği, kenar kaydırma marjı ve ızgara adımı.
const Duration kEditLongPress = Duration(milliseconds: 380);
const double kEditMoveSlop = 6.0;
const double kEditEdgeMargin = 40.0;
const double kEditTouchBox = 44.0;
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

/// Eşyanın ekran kutusunu parmağın tutabileceği boya (en az [least] px)
/// ortasından büyütür; zaten büyükse olduğu gibi kalır.
Rect gardenTouchBox(Rect r, {double least = kEditTouchBox}) => Rect.fromCenter(
    center: r.center, width: max(r.width, least), height: max(r.height, least));

/// [r] kutusunu [area] içinde görünür yapan en kısa kaydırma. Kutu alana
/// sığmıyorsa alanı doldurması yeter.
Offset gardenRevealShift(Rect r, Rect area) {
  double axis(double lo, double hi, double from, double to) {
    final a = from - lo, b = to - hi;
    // Sığıyorsa a <= b: kayma bu aralığa girmeli; sığmıyorsa tersi.
    return max(min(a, b), min(0.0, max(a, b)));
  }

  return Offset(axis(r.left, r.right, area.left, area.right),
      axis(r.top, r.bottom, area.top, area.bottom));
}

/// Kolay yerleştirme ayarı (köy birimi). Uzaktan bakarken bir parmak piksel
/// çok birim ettiği için çekim ve arama alanı yakınlaştırmaya göre büyür:
/// tam yerine koymak için ekranı yaklaştırmak gerekmez.
class GardenMagnet {
  const GardenMagnet(
      {required this.pull, required this.reach, this.grid = kEditGridSnap});

  /// [u]: ekran pikseli / köy birimi.
  factory GardenMagnet.forZoom(double u) => GardenMagnet(
        pull: (11 / u).clamp(2.0, 8.0).toDouble(),
        reach: (34 / u).clamp(8.0, 28.0).toDouble(),
        grid: kEditGridSnap * u < 7 ? 2 * kEditGridSnap : kEditGridSnap,
      );

  /// Komşunun hizasına bu kadar yaklaşınca yapışır.
  final double pull;

  /// Dolu yerin üstündeyken en çok bu kadar uzaktaki boş yere atlar.
  final double reach;

  /// Hizalanacak komşu yoksa yuvarlanan ızgara.
  final int grid;
}

/// Hizalama çizgisi (köy koordinatı): dikeyse x = [at], değilse y = [at].
typedef GardenGuide = ({bool vertical, double at, double from, double to});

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

  /// Elde olan her parça, hayaletin durduğu yerde.
  List<GardenItem> get ghostItems => [
        if (_dragging != null) _dragging!.moved(_ghostX, _ghostY),
        for (final f in _followers) f.moved(f.x + ghostDx, f.y + ghostDy),
      ];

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

  /// Hayaletin hizalandığı komşu çizgileri (yalnız mıknatıslı sürüklemede).
  List<GardenGuide> guides = const [];

  /// Aramanın kaçındığı ama sürüklemeyi yasaklamayan yer (hediye tabelası).
  bool Function(GardenItem)? avoid;

  bool _fits(
      int x, int y, GardenVillage village, List<GardenItem> rest, bool winter) {
    final lead = _dragging!;
    if (!canPlaceGardenItem(lead, x, y, village, rest,
        owned: owned, winter: winter)) {
      return false;
    }
    final dx = x - lead.x, dy = y - lead.y;
    for (final f in _followers) {
      if (!canPlaceGardenItem(f, f.x + dx, f.y + dy, village, rest,
          owned: owned, winter: winter)) {
        return false;
      }
    }
    return avoid == null || !avoid!(lead.moved(x, y));
  }

  List<GardenItem> _rest(List<GardenItem> items) => [
        for (final o in items)
          if (!isLifted(o.uid)) o
      ];

  /// Ham konumu ([rx], [ry]) komşulara hizalar; doluysa en yakın boş yere
  /// oturtur. Yakında yer yoksa ızgaradaki (geçersiz) nokta kalır.
  void _magnetize(double rx, double ry, GardenVillage village,
      List<GardenItem> items, bool winter, GardenMagnet m,
      {double? joinReach}) {
    final lead = _dragging!;
    final rest = _rest(items);
    final gx = (rx / m.grid).round() * m.grid;
    final gy = (ry / m.grid).round() * m.grid;
    bool fits(int x, int y) => _fits(x, y, village, rest, winter);

    if (lead.kind == 'cropPlot' && _followers.isEmpty) {
      final (x, y) = snapToPlots(lead, gx, gy, rest,
          pullX: max(6, m.pull.round()), pullY: max(4, m.pull.round()));
      if ((x != gx || y != gy) && fits(x, y)) {
        _ghostX = x;
        _ghostY = y;
        return;
      }
    }

    final fp = lead.moved(0, 0).footprint;
    if (_joinKinds.contains(lead.kind)) {
      final end = _joinSpot(lead, rx, ry, rest, joinReach ?? m.pull * 2, fits);
      if (end != null) {
        _ghostX = end.$1;
        _ghostY = end.$2;
        return;
      }
    }
    final xs = <(int, double)>[], ys = <(int, double)>[];
    void add(
        List<(int, double)> to, int at, double raw, int ghost, double weight) {
      final d = (at - raw).abs();
      if (d > m.reach) return;
      // Yapıştığı yerde biraz direnir: parmak titreyince iki hiza arasında
      // gidip gelmesin.
      to.add((at, max(0.0, d / weight - (at == ghost ? m.pull * .3 : 0))));
    }

    add(xs, lead.x, rx, _ghostX, .5);
    add(ys, lead.y, ry, _ghostY, .5);
    for (final o in rest) {
      if (o.uid.startsWith('obs-') || !o.spec.movable) continue;
      final f = o.footprint;
      final gapX = max(f.left - (rx + fp.right), rx + fp.left - f.right);
      final gapY = max(f.top - (ry + fp.bottom), ry + fp.top - f.bottom);
      if (max(gapX, gapY) > 72) continue;
      final same = o.kind == lead.kind;
      final w = same ? 1.0 : .6;
      final gap = same && _joinKinds.contains(o.kind) ? 0 : kEditGridSnap;
      add(xs, f.left - fp.left, rx, _ghostX, w);
      add(xs, f.right - fp.right, rx, _ghostX, w);
      add(xs, o.x, rx, _ghostX, w);
      add(ys, f.top - fp.top, ry, _ghostY, w);
      add(ys, f.bottom - fp.bottom, ry, _ghostY, w);
      // Yan yana ve alt alta dizme: yalnız öbür eksende komşuysa.
      if (gapY < m.pull) {
        add(xs, f.right + gap - fp.left, rx, _ghostX, w);
        add(xs, f.left - gap - fp.right, rx, _ghostX, w);
      }
      if (gapX < -min(f.width, fp.width) / 3) {
        add(ys, f.bottom + gap - fp.top, ry, _ghostY, w);
        add(ys, f.top - gap - fp.bottom, ry, _ghostY, w);
      }
    }
    int byScore((int, double) a, (int, double) b) => a.$2.compareTo(b.$2);
    xs.sort(byScore);
    ys.sort(byScore);
    final sx = xs.isNotEmpty && xs.first.$2 <= m.pull ? xs.first.$1 : gx;
    final sy = ys.isNotEmpty && ys.first.$2 <= m.pull ? ys.first.$1 : gy;
    for (final (x, y) in [(sx, sy), (sx, gy), (gx, sy), (gx, gy)]) {
      if (fits(x, y)) {
        _ghostX = x;
        _ghostY = y;
        return;
      }
    }

    // Dolu: hizalı komşu yerler ve halka halka ızgara; en yakını kazanır.
    (int, int)? spot;
    var best = m.reach * m.reach;
    double dist(int x, int y) => (x - rx) * (x - rx) + (y - ry) * (y - ry);
    for (final x in {for (final e in xs.take(8)) e.$1, gx}) {
      for (final y in {for (final e in ys.take(8)) e.$1, gy}) {
        final d = dist(x, y) * .7;
        if (d < best && fits(x, y)) {
          best = d;
          spot = (x, y);
        }
      }
    }
    void check(int x, int y) {
      final d = dist(x, y);
      if (d < best && fits(x, y)) {
        best = d;
        spot = (x, y);
      }
    }

    const g = kEditGridSnap;
    final cx = snapToGardenGrid(rx), cy = snapToGardenGrid(ry);
    for (var r = g; (r - g) * (r - g) < best && r <= m.reach + g; r += g) {
      for (var i = -r; i <= r; i += g) {
        check(cx + i, cy + r);
        check(cx + i, cy - r);
        if (i.abs() < r) {
          check(cx + r, cy + i);
          check(cx - r, cy + i);
        }
      }
    }
    final to = spot ?? (gx, gy);
    _ghostX = to.$1;
    _ghostY = to.$2;
  }

  /// Aynı türden bir parçanın ucu: kenarı da hizası da birlikte tutar, sıra
  /// kaymadan uzar. [reach] içinde boş uç yoksa null.
  (int, int)? _joinSpot(GardenItem lead, double rx, double ry,
      List<GardenItem> rest, double reach, bool Function(int, int) fits) {
    final fp = lead.moved(0, 0).footprint;
    (int, int)? spot;
    var best = reach * reach;
    void check(int x, int y) {
      final d = (x - rx) * (x - rx) + (y - ry) * (y - ry);
      if (d < best && fits(x, y)) {
        best = d;
        spot = (x, y);
      }
    }

    for (final o in rest) {
      if (o.kind != lead.kind || o.dir != lead.dir) continue;
      final f = o.footprint;
      if (fp.width * 1.5 >= fp.height) {
        check(f.right - fp.left, o.y);
        check(f.left - fp.right, o.y);
      }
      if (fp.height * 1.5 >= fp.width) {
        check(o.x, f.bottom - fp.top);
        check(o.x, f.top - fp.bottom);
      }
    }
    return spot;
  }

  /// Hayaletin kenarı ya da ayağı bir komşununkiyle aynı hizadaysa çizgi.
  void _findGuides(List<GardenItem> items) {
    final fp = _dragging!.moved(_ghostX, _ghostY).footprint;
    GardenGuide? v, h;
    var bestV = 73, bestH = 73;
    for (final o in items) {
      if (isLifted(o.uid) || o.uid.startsWith('obs-') || !o.spec.movable) {
        continue;
      }
      final f = o.footprint;
      final gapX = max(f.left - fp.right, fp.left - f.right);
      final gapY = max(f.top - fp.bottom, fp.top - f.bottom);
      if (gapY >= 0 && gapY < bestV) {
        final at = f.left == fp.left
            ? f.left
            : f.right == fp.right
                ? f.right
                : o.x == _ghostX
                    ? o.x
                    : null;
        if (at != null) {
          bestV = gapY;
          v = (
            vertical: true,
            at: at.toDouble(),
            from: min(f.top, fp.top).toDouble(),
            to: max(f.bottom, fp.bottom).toDouble()
          );
        }
      }
      if (gapX >= 0 && gapX < bestH) {
        final at = f.bottom == fp.bottom
            ? f.bottom
            : f.top == fp.top
                ? f.top
                : null;
        if (at != null) {
          bestH = gapX;
          h = (
            vertical: false,
            at: at.toDouble(),
            from: min(f.left, fp.left).toDouble(),
            to: max(f.right, fp.right).toDouble()
          );
        }
      }
    }
    guides = [if (v != null) v, if (h != null) h];
  }

  /// Tutma noktasını parmağın yeni yerine taşır; hayalet yerinde kalır.
  void regrab(Offset fingerVillage) {
    _grabDx = _ghostX - fingerVillage.dx;
    _grabDy = _ghostY - fingerVillage.dy;
  }

  /// Bahçe değişti (öteki oyuncu): hayaletin geçerliliğini tazeler.
  void revalidate(GardenVillage village, List<GardenItem> items,
      {bool winter = true}) {
    if (isDragging) _ghostValid = _validAt(village, items, winter);
  }

  /// Dokunulan noktaya gider: ayak izinin ortası [p] olur, mıknatıs uygulanır.
  void jumpTo(
      Offset p, GardenVillage village, List<GardenItem> items, GardenMagnet m,
      {bool winter = true}) {
    final item = _dragging;
    if (item == null) return;
    final fp = item.moved(0, 0).footprint;
    _magnetize(p.dx - fp.left - fp.width / 2, p.dy - fp.top - fp.height / 2,
        village, items, winter, m,
        joinReach: m.reach * 1.2);
    _ghostValid = _validAt(village, items, winter);
    _findGuides(items);
  }

  /// Ok düğmesi: bir ızgara adımı kaydırır, önü doluysa engelin ardındaki
  /// ilk boş yere atlar. O yönde yer yoksa false döner, yerinde kalır.
  bool nudge(int dx, int dy, GardenVillage village, List<GardenItem> items,
      {bool winter = true}) {
    if (_dragging == null) return false;
    final rest = _rest(items);
    for (var n = 1; n <= 40; n++) {
      final x = _ghostX + dx * n * kEditGridSnap;
      final y = _ghostY + dy * n * kEditGridSnap;
      if (!_fits(x, y, village, rest, winter)) continue;
      _ghostX = x;
      _ghostY = y;
      _ghostValid = true;
      _findGuides(items);
      return true;
    }
    return false;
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
    guides = const [];
    for (final it in [item, ..._followers]) {
      _glides.remove(it.uid);
      _bounces.remove(it.uid);
    }
    return true;
  }

  /// Parmağın yeni köy konumuna göre eşyayı 2 birimlik ızgarada günceller;
  /// [magnet] verilirse komşulara hizalar ve en yakın boş yere oturtur.
  void updateDrag(
    Offset fingerVillage,
    GardenVillage village,
    List<GardenItem> items, {
    bool winter = true,
    GardenMagnet? magnet,
  }) {
    final item = _dragging;
    if (item == null) return;
    if (magnet != null) {
      _magnetize(fingerVillage.dx + _grabDx, fingerVillage.dy + _grabDy,
          village, items, winter, magnet);
      _ghostValid = _validAt(village, items, winter);
      _findGuides(items);
      return;
    }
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

/// Aynı türden komşusuyla boşluksuz birleşenler.
const _joinKinds = {'cropPlot', 'picketFence', 'hedge'};

/// Mevcut yönü atlayarak ilk sığan yönü bulur. Çit ve çalı dönünce yola ya da
/// komşusuna birkaç piksel değiyorsa en az kayarak sığar; yoksa dikey yön
/// sebebi görünmeden atlanırdı.
GardenItem? nextFittingFacing(
    GardenItem it, GardenVillage village, List<GardenItem> items,
    {required bool winter, Set<String> owned = const {}}) {
  final slides = it.kind == 'picketFence' || it.kind == 'hedge';
  var dir = it.dir;
  for (var n = 1; n < facingCycle(it.kind).length; n++) {
    dir = nextFacing(it.kind, dir);
    final candidate = it.turned(dir);
    for (final (dx, dy) in slides ? _turnSlides : const [(0, 0)]) {
      final x = it.x + dx, y = it.y + dy;
      if (canPlaceGardenItem(candidate, x, y, village, items,
          owned: owned, winter: winter)) {
        return candidate.moved(x, y);
      }
    }
  }
  return null;
}

/// Dönen çitin deneyeceği kaymalar, en yakından uzağa.
const _turnSlideMax = 14;
final List<(int, int)> _turnSlides = [
  for (var y = -_turnSlideMax; y <= _turnSlideMax; y++)
    for (var x = -_turnSlideMax; x <= _turnSlideMax; x++)
      if (x * x + y * y <= _turnSlideMax * _turnSlideMax) (x, y)
]..sort((a, b) {
    final d = a.$1 * a.$1 + a.$2 * a.$2 - b.$1 * b.$1 - b.$2 * b.$2;
    if (d != 0) return d;
    // Eşitlikte düz kayma, sonra aşağı/sağa olan: sonuç hep aynı çıksın.
    final straight = (a.$1 * a.$2).abs() - (b.$1 * b.$2).abs();
    if (straight != 0) return straight;
    return b.$2 != a.$2 ? b.$2 - a.$2 : b.$1 - a.$1;
  });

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
/// [GardenPlacement.move]: bahçedeki eşya aynı kolaylıkla taşınır ("Taşı").
class GardenPlacement {
  GardenPlacement(this.edit, Future<bool> Function(GardenItem) place,
      {this.level = 1})
      : _place = place;
  GardenPlacement.move(this.edit, {this.level = 1}) : _place = null;

  final GardenEditController edit;
  final Future<bool> Function(GardenItem)? _place;

  /// Bahçedeki bir eşya taşınıyor (çanta kaydı yok).
  bool get moving => _place == null;

  /// Çantadaki kaydın görünen seviyesi (yükseltilmiş eşya çantaya kalkınca
  /// seviyesini korur; önizleme ve etki halkası bu seviyeden çizilir).
  final int level;
  bool busy = false;

  GardenItem get item => edit.dragging!.moved(edit.ghostX, edit.ghostY);

  Future<bool> confirm() async {
    final place = _place;
    if (place == null || busy || !edit.ghostValid || !edit.isDragging) {
      return false;
    }
    busy = true;
    try {
      final ok = await place(item);
      if (ok) edit.endDrag();
      return ok;
    } finally {
      busy = false;
    }
  }
}

/// Komşu tarlanın sırasına yaklaşan tarla ona tam oturur (28 × 12 aralık):
/// parmakla tek tek konan tarlalar da boşluksuz tek bir tarla olur.
(int, int) snapToPlots(GardenItem plot, int x, int y, List<GardenItem> items,
    {int pullX = 6, int pullY = 4}) {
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
    if (ex > pullX || ey > pullY) continue;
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
