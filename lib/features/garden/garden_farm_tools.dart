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
import 'garden_rise.dart';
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

enum FarmTool {
  seed,
  water,
  sickle,
  feed,
  make,
  rush,
  cut;

  /// Parmakla birkaç yapının üstünden sürülebilir (ötekiler yalnız dokunuş).
  bool get drags => index <= feed.index;
}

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

ui.Paragraph _countText(int n) => _counts[n] ??=
    (ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'Alagard', fontSize: 24))
          ..pushStyle(ui.TextStyle(
              color: const Color(0xFFFFF8DE),
              fontFamily: 'Alagard',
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

/// Baloncuktaki malzeme: ürün, gereken, eldeki.
typedef FarmNeed = (String good, int need, int have);

/// Yapının yanındaki baloncukta bir kutucuk: tohum, yem, tarif, balta…
class FarmTrayItem {
  const FarmTrayItem(this.tool,
      {this.recipe,
      this.icon,
      required this.label,
      this.caption,
      this.lines = const [],
      this.needs = const [],
      this.gains = const [],
      this.gold,
      this.lockLevel,
      this.enabled = true,
      this.armed = false,
      this.all = false});
  final FarmTool tool;
  final String? recipe;

  /// Arayüz simgesi (verilmezse alet ya da tarif belirler).
  final String? icon;
  final String label;

  /// Simgenin altındaki kalın kısa ad ("Yem ver", "Kes").
  final String? caption;

  /// Simgenin altındaki kısa yazı (süre).
  final List<String> lines;
  final List<FarmNeed> needs;

  /// Kazandıracakları: ('ui:heart', 2), ('good:wood', 5).
  final List<(String key, int n)> gains;
  final int? gold;

  /// Doluysa kilitli: bu seviyede açılır.
  final int? lockLevel;
  final bool enabled;

  /// İkinci onay dokunuşunu bekliyor (altın harcatan ya da geri alınmayan).
  final bool armed;

  /// Uygun bütün yapılara birden ("Hepsine").
  final bool all;

  /// Uçuş ve imleç resminin anahtarı.
  String get imageKey => farmToolImage(tool, recipe);
}

/// Aletin parmağın ucundaki resmi (GardenArt props anahtarı).
String farmToolImage(FarmTool tool, String? recipe) => switch (tool) {
      FarmTool.seed || FarmTool.make => 'good:$recipe',
      FarmTool.water => 'ui:wateringCan',
      FarmTool.sickle => 'ui:sickle',
      FarmTool.feed => 'good:feed',
      FarmTool.rush => 'ui:coin',
      FarmTool.cut => 'ui:axe',
    };

/// Atölye kuyruğunda bir yuva; [good] null ise boş.
class FarmTraySlot {
  const FarmTraySlot(this.good, {this.ready = false, this.running = false});
  final String? good;
  final bool ready, running;
}

/// Süren işin adı, çubuğu ve kalan süresi; atölyede kuyruk yuvaları.
class FarmTrayStatus {
  const FarmTrayStatus(this.good, this.progress, this.leftMs,
      {this.slots = const []});

  /// Süren ürün; boş atölyede null.
  final String? good;
  final double progress;
  final int leftMs;
  final List<FarmTraySlot> slots;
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

  /// Bir sırada en çok bu kadar kutucuk; fazlası alt sıraya iner.
  static const _perRow = 6;

  @override
  Widget build(BuildContext context) {
    // Durum satırının sağında duran (bitir, hasat, sula) ve alttaki tarifler.
    bool aside(FarmTrayItem it) =>
        status != null && it.tool != FarmTool.make && it.tool != FarmTool.seed;
    final top = items.where(aside).toList();
    final rest = items.where((it) => !aside(it)).toList();
    return GardenRiseItem(
      travel: 22,
      fade: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: _wood, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0x452E2018), offset: Offset(0, 2)),
              ],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (status case final s?)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  s.slots.isEmpty ? _status(s) : _slots(s),
                  for (final (i, it) in top.indexed) _wave(i + 1, it),
                ]),
              for (var i = 0; i < rest.length; i += _perRow)
                Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (j, it) in rest.skip(i).take(_perRow).indexed)
                        _wave(j + i ~/ _perRow, it)
                    ]),
            ]),
          ),
        ),
      ),
    );
  }

  /// Kutucuklar baloncuğun içinde soldan sağa hafifçe yetişir.
  Widget _wave(int index, FarmTrayItem it) =>
      GardenRiseItem(index: index, travel: 9, child: _item(it));

  static const _small =
      TextStyle(fontFamily: 'Alagard', fontSize: 12, height: 1.1, color: _ink);
  static const _bad = Color(0xFFAE3122);

  static Widget _bar(double value, double width) => SizedBox(
        width: width,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
              value: value,
              minHeight: 4,
              backgroundColor: const Color(0xFFE3CFA8),
              color: const Color(0xFF6BBF4E)),
        ),
      );

  static String _left(FarmTrayStatus s) => s.leftMs <= 0
      ? 'Hazır'
      : formatUpgradeTime(Duration(milliseconds: s.leftMs));

  Widget _status(FarmTrayStatus s) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 6, 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (s.good case final g?) FarmIcon(g, size: 28),
          const SizedBox(width: 6),
          Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kFarmGoodById[s.good]?.label ?? '',
                    style: _small.copyWith(
                        fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                _bar(s.progress, 72),
                const SizedBox(height: 2),
                Text(_left(s), style: _small),
              ]),
        ]),
      );

  /// Atölye kuyruğu: küçük yuvalar, pişenin altında çubuk ve kalan süre.
  Widget _slots(FarmTrayStatus s) => Padding(
        padding: const EdgeInsets.fromLTRB(3, 1, 6, 3),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                for (final (i, slot) in s.slots.indexed) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: slot.ready
                          ? const Color(0xFFD9EDC2)
                          : const Color(0xFFF3E2C0),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          width: slot.running ? 2 : 1.2,
                          color: slot.ready
                              ? const Color(0xFF3F9A43)
                              : slot.running
                                  ? _wood
                                  : const Color(0xFFD2B88A)),
                    ),
                    child: switch (slot.good) {
                      final g? => Opacity(
                          opacity: slot.ready || slot.running ? 1 : .55,
                          child: FarmIcon(g, size: 20)),
                      null => const SizedBox(),
                    },
                  ),
                ]
              ]),
              if (s.good != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    _bar(s.progress, 58),
                    const SizedBox(width: 5),
                    Text(_left(s), style: _small),
                  ]),
                ),
            ]),
      );

  /// Simge ve sayı: "[yem] 1/2" ya da "[odun] +5".
  static Widget _count(String key, String text, {Color color = _ink}) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        key.startsWith('ui:')
            ? FarmUiIcon(key.substring(3), size: 11)
            : FarmIcon(key.substring(5), size: 11),
        const SizedBox(width: 1),
        Text(text,
            style: _small.copyWith(fontWeight: FontWeight.w700, color: color)),
      ]);

  Widget _icon(FarmTrayItem it) {
    if (it.icon case final id?) return FarmUiIcon(id, size: 30);
    return switch (it.tool) {
      FarmTool.seed || FarmTool.make => FarmIcon(it.recipe!, size: 30),
      FarmTool.water => const FarmUiIcon('wateringCan', size: 30),
      FarmTool.sickle => const FarmUiIcon('sickle', size: 30),
      FarmTool.feed => const FarmIcon('feed', size: 30),
      FarmTool.rush => const FarmUiIcon('clock', size: 26),
      FarmTool.cut => const FarmUiIcon('axe', size: 30),
    };
  }

  Widget _item(FarmTrayItem it) {
    final locked = it.lockLevel != null;
    // Asıl iş (yem, topla, kes) sarı; seçmelik tohum ve tarifler sade.
    final main = it.tool != FarmTool.seed && it.tool != FarmTool.make;
    final ink = it.armed ? const Color(0xFFFFF8EC) : _ink;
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
        child: Padding(
          padding: const EdgeInsets.all(1.5),
          child: Opacity(
            opacity: locked || !it.enabled ? .5 : 1,
            child: Container(
              constraints: BoxConstraints(minWidth: main ? 58 : 50),
              padding: const EdgeInsets.fromLTRB(4, 3, 4, 4),
              decoration: BoxDecoration(
                color: it.armed
                    ? const Color(0xFFE8613C)
                    : main
                        ? const Color(0xFFFFD873)
                        : const Color(0xFFF8E6C2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: main ? _wood : const Color(0xFFD9BE8E), width: 1.5),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _icon(it),
                  const SizedBox(height: 1),
                  if (locked)
                    Text('Sv ${it.lockLevel}', style: _small)
                  else ...[
                    if (it.caption case final c?)
                      Text(it.armed ? 'Onayla' : c,
                          style: _small.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: ink)),
                    if (it.gold case final g?)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const FarmUiIcon('coin', size: 11),
                        const SizedBox(width: 2),
                        Text('$g',
                            style: _small.copyWith(
                                fontWeight: FontWeight.w700,
                                color: it.enabled ? ink : _bad)),
                      ]),
                    if (it.needs.isNotEmpty)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        for (final (i, (good, need, have))
                            in it.needs.indexed) ...[
                          if (i > 0) const SizedBox(width: 3),
                          _count('good:$good',
                              it.needs.length == 1 ? '$have/$need' : '$need',
                              color: have < need ? _bad : ink),
                        ]
                      ]),
                    if (it.gains.isNotEmpty)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        for (final (i, (key, n)) in it.gains.indexed) ...[
                          if (i > 0) const SizedBox(width: 4),
                          _count(key, '+$n', color: ink),
                        ]
                      ]),
                    for (final l in it.lines)
                      Text(l, style: _small.copyWith(color: ink)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tepsiyi [anchor]'ın (ekrandaki tarla) hemen üstüne, sığmazsa altına koyar.
/// Eşyanın yanındaki baloncuğun ölçeği: harita açılış yakınlığından ([start])
/// uzaklaştıkça eşyadan yavaş küçülür, dokunulamayacak kadar ufalmaz.
double trayScale(double zoom, double start) => zoom <= 0 || start <= 0
    ? 1
    : pow(zoom / start, .4).clamp(.66, 1.0).toDouble();

class FarmTrayLayout extends SingleChildLayoutDelegate {
  const FarmTrayLayout(this.anchor, this.safe, [this.scale = 1]);
  final Rect anchor;
  final EdgeInsets safe;

  /// Çocuğun sol üstten çizim ölçeği ([trayScale]).
  final double scale;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
          maxWidth: max(0, constraints.maxWidth - 16) / scale,
          maxHeight: constraints.maxHeight / scale);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final box = childSize * scale;
    const gap = 8.0;
    final left = max(gap, safe.left);
    final right = max(left, size.width - max(gap, safe.right) - box.width);
    final low = max(safe.top, size.height - safe.bottom - box.height);
    final x = (anchor.center.dx - box.width / 2).clamp(left, right).toDouble();
    final above = anchor.top - box.height - gap;
    if (above >= safe.top) return Offset(x, min(above, low));
    final below = anchor.bottom + gap;
    if (below <= low) return Offset(x, max(below, safe.top));
    // Alçak ekran (yatay telefon): eşyayı örtmesin, yanında açılsın.
    final y =
        (anchor.center.dy - box.height / 2).clamp(safe.top, low).toDouble();
    if (anchor.right + gap <= right) return Offset(anchor.right + gap, y);
    final before = anchor.left - gap - box.width;
    if (before >= left) return Offset(before, y);
    return Offset(x, below.clamp(safe.top, low).toDouble());
  }

  @override
  bool shouldRelayout(FarmTrayLayout old) =>
      old.anchor != anchor || old.safe != safe || old.scale != scale;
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
                        fontFamily: 'Alagard',
                        fontSize: 12,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ),
        ]),
      );
}
