// Bahçe ekranının çiftlik araçları: kaydırarak ekme, sulama ve hasat
// ([FarmStroke]), tarlanın yanında açılan küçük tepsi ([FarmTray]), hazır ve
// süren işlerin işaretleri ([farmMarks]), ambara uçan ürünler
// ([FarmFlights]) ve alttaki yuvarlak düğmeler ([GardenHudButton]).
// Ekran (garden_screen.dart) bunları yalnız bağlar.

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/widgets/pressable.dart';
import '../farm/farm_icon.dart';
import '../farm/farm_rules.dart';
import '../farm/farm_state.dart';
import '../shop/upgrades.dart' show formatUpgradeTime;
import 'garden_items.dart';
import 'garden_world.dart' show GardenLayout;

const _ink = Color(0xFF3A1F12);
const _wood = Color(0xFF7A4A2E);
const _paper = Color(0xFFFFF4DE);

/// Görünmeyen eşyaları çizmeden geç. Bütün sahneyi tek resme döken önizleme
/// testleri kapatır.
bool debugGardenCull = true;

// ── Kaydırarak çalışma ──

/// Tek istekte en çok bu kadar yapı (sunucu sınırı).
const int kFarmBatchMax = 40;

enum FarmTool { seed, water, sickle }

/// Parmağın değebileceği bir yapı (dünya birimi).
class FarmTarget {
  const FarmTarget(this.uid, this.rect,
      {this.good, this.need = 1, this.cost = 1});
  final String uid;
  final Rect rect;

  /// Uçacak ürün (hasatta).
  final String? good;

  /// Bütçeden ([FarmStroke.budget]) en az [need] kalmışsa alınır, [cost]
  /// harcanır: ekimde tohum altını, hasatta ambar yeri.
  final int need, cost;
}

/// Süren tek bir kaydırma: parmağın geçtiği uygun yapıları sırayla toplar.
class FarmStroke {
  FarmStroke(this.tool, this._targets, {this.recipe, int? budget})
      : budget = budget ?? 1 << 30;

  final FarmTool tool;
  final String? recipe;
  final List<FarmTarget> _targets;
  int budget;
  final picked = <String>[];

  /// Altın ya da ambar yeri yetmediği için atlanan oldu.
  bool short = false;
  Offset? _last;

  /// Yalnız [uid] (dokunuş); bütçe yetmezse ya da uygun değilse null.
  FarmTarget? take(String uid) {
    final i = _targets.indexWhere((t) => t.uid == uid);
    if (i < 0) return null;
    final t = _targets[i];
    if (budget < t.need) {
      short = true;
      return null;
    }
    budget -= min(budget, t.cost);
    picked.add(uid);
    return _targets.removeAt(i);
  }

  /// Parmak [p] dünya noktasına geldi; yeni değilen yapıları döner. Hızlı
  /// harekette aradaki tarlalar atlanmasın diye yol 3 birimde bir taranır.
  List<FarmTarget> moveTo(Offset p) {
    final from = _last ?? p;
    _last = p;
    final steps = max(1, ((p - from).distance / 3).ceil());
    final out = <FarmTarget>[];
    for (var i = 1; i <= steps; i++) {
      final q = Offset.lerp(from, p, i / steps)!;
      _targets.removeWhere((t) {
        if (!t.rect.contains(q) || picked.length >= kFarmBatchMax) {
          return false;
        }
        if (budget < t.need) {
          short = true;
          return false;
        }
        budget -= min(budget, t.cost);
        picked.add(t.uid);
        out.add(t);
        return true;
      });
    }
    return out;
  }
}

/// Sunucu yanıtlayana dek yapının görünecek hâli.
class FarmGhost {
  const FarmGhost(this.tool, {this.recipe, this.cost = 0});
  final FarmTool tool;
  final String? recipe;

  /// Yolda olan tohum altını (ikinci kaydırma aynı altını harcamasın).
  final int cost;
}

/// "+18 Buğday, +4 Yumurta"
String gainText(Map<String, int> gained) => [
      for (final e in gained.entries)
        '+${e.value} ${kFarmGoodById[e.key]?.label ?? e.key}',
    ].join(', ');

// ── Hazır / süren işaretleri ──

/// Bir yapının üstündeki küçük işaret. Saniyede bir ve durum değişince
/// hesaplanır; her karede yalnız çizilir.
class FarmMark {
  const FarmMark(this.item, {this.ready, this.count = 0, this.work, this.idle});
  final GardenItem item;

  /// İlk hazır ürün ve hazır toplam adet.
  final String? ready;
  final int count;

  /// Süren iş: (başlangıç, bitiş) ms.
  final (int, int)? work;

  /// Boşta: 'zz' (atölye) ya da 'feed' (aç hayvan).
  final String? idle;
}

/// Hazır ürün ve adedi ([uid] tarla, hayvan, meyve ya da atölye).
(String, int)? readyGood(FarmState st, String uid, int now) {
  final job = st.jobs[uid];
  if (job != null && job.readyAtTime(now)) return (job.recipe, job.yieldCount);
  String? first;
  var n = 0;
  for (final b in st.queueOf(uid)) {
    if (!b.readyAtTime(now)) break;
    first ??= b.recipe;
    n += b.yieldCount;
  }
  return first == null ? null : (first, n);
}

/// Şu an pişen iş: ürün ve (başlangıç, bitiş).
(String, int, int)? runningJob(FarmState st, String uid, int now) {
  final job = st.jobs[uid];
  if (job != null && !job.readyAtTime(now)) {
    return (job.recipe, job.startedAt, job.readyAt);
  }
  for (final b in st.queueOf(uid)) {
    if (!b.readyAtTime(now)) return (b.recipe, b.startedAt, b.readyAt);
  }
  return null;
}

List<FarmMark> farmMarks(GardenLayout l, FarmState st, int now,
    {Map<String, FarmGhost> ghosts = const {}}) {
  final out = <FarmMark>[];
  for (final kind in kFarmBuildings) {
    // Olgun ekin kendi çizimiyle belli olur; tarlalar baloncukla örtülmez.
    if (kind == kCropPlot) continue;
    for (final it in l.itemsOfKind(kind)) {
      final ready =
          ghosts.containsKey(it.uid) ? null : readyGood(st, it.uid, now);
      if (ready != null) {
        out.add(FarmMark(it, ready: ready.$1, count: ready.$2));
        continue;
      }
      if (kFruitBuildings.contains(kind)) continue;
      final run = runningJob(st, it.uid, now);
      if (run != null) {
        out.add(FarmMark(it, work: (run.$2, run.$3)));
      } else if (st.loaded && !ghosts.containsKey(it.uid)) {
        out.add(FarmMark(it, idle: kMachines.contains(kind) ? 'zz' : 'feed'));
      }
    }
  }
  return out;
}

final _edge = Paint()..color = const Color(0xFF2E2018);
final _cream = Paint()..color = const Color(0xFFFFF8DE);
final _track = Paint()..color = const Color(0xFF6B4A30);
final _fill = Paint()..color = const Color(0xFF7CD65A);
final _img = Paint()
  ..filterQuality = FilterQuality.none
  ..isAntiAlias = false;
final _dimImg = Paint()
  ..filterQuality = FilterQuality.none
  ..isAntiAlias = false
  ..color = const Color(0xB3FFFFFF);
final _counts = <int, ui.Paragraph>{};

ui.Paragraph _countText(int n) => _counts[n] ??= (ui.ParagraphBuilder(
        ui.ParagraphStyle(fontFamily: 'PixelifySans', fontSize: 24))
      ..pushStyle(ui.TextStyle(
          color: const Color(0xFFFFF8DE),
          fontFamily: 'PixelifySans',
          fontSize: 24))
      ..addText('$n'))
    .build()
  ..layout(const ui.ParagraphConstraints(width: 120));

/// [r]: baloncuğun 16×18'lik yeri (dünya birimi).
void paintFarmMark(Canvas canvas, FarmMark m, Rect r, int now, double t,
    ui.Image? Function(String key) image) {
  if (m.ready case final good?) {
    final img = image('good:$good');
    if (img == null) return;
    final c = r.topCenter + const Offset(0, 8);
    canvas.drawRect(Rect.fromLTWH(c.dx - 2, r.bottom - 4, 4, 4), _edge);
    canvas.drawCircle(c, 8.5, _edge);
    canvas.drawCircle(c, 7.5, _cream);
    canvas.drawRect(Rect.fromLTWH(c.dx - 1, r.bottom - 4, 2, 3), _cream);
    canvas.drawImage(img, Offset(c.dx - 6, c.dy - 6), _img);
    if (m.count > 1) {
      final p = _countText(m.count);
      const k = .25;
      final w = p.longestLine * k + 3;
      final b = Rect.fromLTWH(c.dx + 9 - w, c.dy + 2, w, 7);
      canvas.drawRect(b, _edge);
      canvas.save();
      canvas.translate(b.left + 1.5, b.top + (7 - p.height * k) / 2);
      canvas.scale(k);
      canvas.drawParagraph(p, Offset.zero);
      canvas.restore();
    }
  } else if (m.work case (final from, final to)) {
    final f = to <= from ? 1.0 : ((now - from) / (to - from)).clamp(0.0, 1.0);
    final x = r.left, y = r.bottom - 5;
    canvas.drawRect(Rect.fromLTWH(x - 1, y - 1, 18, 4), _edge);
    canvas.drawRect(Rect.fromLTWH(x, y, 16, 2), _track);
    canvas.drawRect(Rect.fromLTWH(x, y, (16 * f).roundToDouble(), 2), _fill);
  } else if (m.idle == 'zz') {
    // Arada bir süzülen tek "z": boş, ama dikkat dağıtmasın.
    final ph = (t * .3 + m.item.x * .07) % 2;
    if (ph > 1) return;
    final z = image('zz${ph < .5 ? 0 : 1}');
    if (z != null) {
      canvas.drawImage(
          z,
          Offset((r.center.dx + ph * 3).roundToDouble(),
              (r.bottom - 6 - ph * 7).roundToDouble()),
          _dimImg);
    }
  } else if (m.idle == 'feed') {
    final img = image('good:feed');
    if (img == null) return;
    canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
        Rect.fromLTWH(r.left + 4, r.bottom - 10, 9, 9),
        _dimImg);
  }
}

// ── Uçan ürünler ve imleç (ekran koordinatı) ──

class _Flight {
  _Flight(this.key, this.from, this.to, this.age);
  final String key;
  final Offset from, to;
  double age;
}

/// Toplanan ürünler ambar düğmesine uçar; imleç parmağın üstünde durur.
/// Tek tuvalde çizilir: uçuş başına widget ya da setState yok.
class FarmFlights extends ChangeNotifier {
  static const _life = .6;
  final _list = <_Flight>[];
  String? _cursorKey;
  Offset _cursor = Offset.zero;

  /// Bir ürün ambara vardı.
  VoidCallback? onLand;
  int get length => _list.length;

  void add(String key, Offset from, Offset to, {double delay = 0}) =>
      _list.add(_Flight(key, from, to, -delay));

  void setCursor(String? key, [Offset at = Offset.zero]) {
    _cursorKey = key;
    _cursor = at;
    notifyListeners();
  }

  void update(double dt) {
    if (_list.isEmpty) return;
    var landed = false;
    _list.removeWhere((f) {
      f.age += dt;
      if (f.age < _life) return false;
      return landed = true;
    });
    if (landed) onLand?.call();
    notifyListeners();
  }
}

class FarmFlightPainter extends CustomPainter {
  FarmFlightPainter(this.flights, this.image) : super(repaint: flights);
  final FarmFlights flights;
  final ui.Image? Function(String key) image;

  void _icon(Canvas canvas, String key, Offset c, double size) {
    final img = image(key);
    if (img == null) return;
    canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
        Rect.fromCenter(center: c, width: size, height: size),
        _img);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final f in flights._list) {
      if (f.age < 0) continue;
      final k = f.age / FarmFlights._life, e = k * k * (3 - 2 * k);
      _icon(canvas, f.key,
          Offset.lerp(f.from, f.to, e)! - Offset(0, 46 * sin(pi * k)), 26);
    }
    if (flights._cursorKey case final key?) {
      _icon(canvas, key, flights._cursor - const Offset(0, 34), 36);
    }
  }

  @override
  bool shouldRepaint(FarmFlightPainter old) => old.flights != flights;
}

// ── Tarlanın yanındaki tepsi ──

/// Tepsideki kısa süre: bir saatten uzunlar yarım saate yuvarlanır
/// ("52 dk", "2 sa", "3,5 sa"), dar sütunlar birbirine girmesin.
String trayTime(Duration d) {
  if (d.inMinutes < 60) return formatUpgradeTime(d);
  final halves = (d.inMinutes / 30).round();
  return halves.isEven ? '${halves ~/ 2} sa' : '${halves ~/ 2},5 sa';
}

/// Tepside bir araç: tohum, sulama kabı ya da orak.
class FarmTrayItem {
  const FarmTrayItem(this.tool,
      {this.recipe,
      required this.label,
      this.lines = const [],
      this.gold,
      this.lockLevel,
      this.enabled = true});
  final FarmTool tool;
  final String? recipe;
  final String label;

  /// Simgenin altındaki kısa yazı (süre).
  final List<String> lines;
  final int? gold;

  /// Doluysa kilitli: bu seviyede açılır.
  final int? lockLevel;
  final bool enabled;

  /// Uçuş ve imleç resminin anahtarı.
  String get imageKey => switch (tool) {
        FarmTool.seed => 'good:$recipe',
        FarmTool.water => 'ui:wateringCan',
        FarmTool.sickle => 'ui:sickle',
      };
}

/// Büyüyen ekinin adı, çubuğu ve kalan süresi.
class FarmTrayStatus {
  const FarmTrayStatus(this.good, this.progress, this.leftMs);
  final String good;
  final double progress;
  final int leftMs;
}

class FarmTray extends StatelessWidget {
  const FarmTray({
    super.key,
    required this.items,
    this.status,
    required this.onDown,
    required this.onMove,
    required this.onEnd,
    required this.onTap,
  });

  final List<FarmTrayItem> items;
  final FarmTrayStatus? status;
  final void Function(FarmTrayItem item, PointerDownEvent e) onDown;
  final void Function(PointerMoveEvent e) onMove;
  final void Function(PointerEvent e) onEnd;

  /// Ekran okuyucudan dokunuş (parmakla dokunuşu [onEnd] ayırt eder).
  final void Function(FarmTrayItem item) onTap;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: _wood, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0x452E2018), offset: Offset(0, 2)),
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (status case final s?) _status(s),
              for (final it in items) _item(it),
            ]),
          ),
        ),
      );

  static const _small = TextStyle(
      fontFamily: 'PixelifySans', fontSize: 10, height: 1.1, color: _ink);

  Widget _status(FarmTrayStatus s) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 6, 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          FarmIcon(s.good, size: 24),
          const SizedBox(width: 6),
          Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kFarmGoodById[s.good]?.label ?? '',
                    style: _small.copyWith(
                        fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                SizedBox(
                  width: 72,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                        value: s.progress,
                        minHeight: 4,
                        backgroundColor: const Color(0xFFE3CFA8),
                        color: const Color(0xFF6BBF4E)),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                    s.leftMs <= 0
                        ? 'Hazır'
                        : formatUpgradeTime(Duration(milliseconds: s.leftMs)),
                    style: _small),
              ]),
        ]),
      );

  Widget _item(FarmTrayItem it) {
    final locked = it.lockLevel != null;
    return Semantics(
      button: true,
      enabled: it.enabled && !locked,
      label: it.label,
      excludeSemantics: true,
      onTap: () => onTap(it),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => onDown(it, e),
        onPointerMove: onMove,
        onPointerUp: onEnd,
        onPointerCancel: onEnd,
        child: Opacity(
          opacity: locked || !it.enabled ? .45 : 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 46),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                switch (it.tool) {
                  FarmTool.seed => FarmIcon(it.recipe!, size: 28),
                  FarmTool.water => const FarmUiIcon('wateringCan', size: 30),
                  FarmTool.sickle => const FarmUiIcon('sickle', size: 30),
                },
                if (locked)
                  Text('Sv ${it.lockLevel}', style: _small)
                else ...[
                  if (it.gold case final g?)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      const FarmUiIcon('coin', size: 11),
                      const SizedBox(width: 2),
                      Text('$g',
                          style: _small.copyWith(
                              fontWeight: FontWeight.w700,
                              color:
                                  it.enabled ? _ink : const Color(0xFFAE3122))),
                    ]),
                  for (final l in it.lines) Text(l, style: _small),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tepsiyi [anchor]'ın (ekrandaki tarla) hemen üstüne, sığmazsa altına koyar.
class FarmTrayLayout extends SingleChildLayoutDelegate {
  const FarmTrayLayout(this.anchor, this.safe);
  final Rect anchor;
  final EdgeInsets safe;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
          maxWidth: max(0, constraints.maxWidth - 16),
          maxHeight: constraints.maxHeight);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = (anchor.center.dx - childSize.width / 2)
        .clamp(8.0, max(8.0, size.width - childSize.width - 8))
        .toDouble();
    var y = anchor.top - childSize.height - 8;
    if (y < safe.top) y = anchor.bottom + 8;
    final low = max(safe.top, size.height - safe.bottom - childSize.height);
    return Offset(x, y.clamp(safe.top, low).toDouble());
  }

  @override
  bool shouldRelayout(FarmTrayLayout old) =>
      old.anchor != anchor || old.safe != safe;
}

// ── Alt düğmeler ──

/// Alt kümelerdeki 38 px düğme; [badge] köşede küçük yeşil sayı.
class GardenHudButton extends StatelessWidget {
  const GardenHudButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    this.alert = false,
    this.color = const Color(0xFFB07A4C),
    this.extent = size,
  });

  static const double size = 38;

  /// Düğmenin kenarı; tablette ve yatayda büyür.
  final double extent;
  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final String? badge;

  /// Rozet kırmızı (ambar dolu).
  final bool alert;
  final Color color;

  @override
  Widget build(BuildContext context) => Pressable(
        semanticLabel: badge == null ? label : '$label, $badge',
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: extent,
            height: extent,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              border: Border.all(color: _wood, width: 2),
              borderRadius: BorderRadius.circular(9),
              boxShadow: const [
                BoxShadow(color: Color(0x40000000), offset: Offset(0, 2)),
              ],
            ),
            child: icon,
          ),
          if (badge case final b?)
            Positioned(
              right: -4,
              top: -5,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16),
                height: 16,
                padding: const EdgeInsets.symmetric(horizontal: 3),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color:
                      alert ? const Color(0xFFC8372D) : const Color(0xFF3F9A43),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _paper),
                ),
                child: Text(b,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                        fontFamily: 'PixelifySans',
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ),
        ]),
      );
}
