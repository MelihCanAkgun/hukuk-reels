import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../core/utils/pixel_canvas.dart';
import '../farm/farm_crops_art.dart';
import '../farm/farm_icons_art.dart';
import '../farm/farm_rules.dart';
import '../farm/farm_state.dart';
import '../look2/background.dart';
import '../look2/look.dart';
import 'garden_cat_art.dart';
import 'garden_builders_art.dart';
import 'garden_decor_badges.dart';
import 'garden_critters_land.dart';
import 'garden_critters_pond.dart';
import 'garden_critters_water.dart';
import 'garden_critters_young.dart';
import 'garden_decor_any.dart';
import 'garden_decor_growth.dart';
import 'garden_extras.dart';
import 'garden_frame.dart';
import 'garden_house_art.dart';
import 'garden_items.dart';
import 'garden_land_art.dart';
import 'garden_land_blend.dart';
import 'garden_lands.dart';
import 'garden_look.dart';
import 'garden_props.dart';
import 'garden_shop_kinds.dart';
import 'garden_px.dart';
import 'garden_terrain.dart';
import 'garden_time.dart';
import 'garden_village.dart';

export 'garden_cat_art.dart'
    show CatPose, kCatW, kCatH, kCatFootX, kCatShadowW, kCatSleepShadowW;
export 'garden_props.dart' show kPlantSize, kBigTreeH, kBigTreeW, kBigTreeCx;
export 'garden_time.dart';

/// Aşk Bahçesi'nin saati, mevsimi, veri odaklı köy yerleşimi ve durağan
/// sahnesi.
///
/// Her şey "birim" cinsindendir: 1 birim = ekranda tam sayı fiziksel piksel
/// kadar bir kare. Gökyüzü, tepeler, arka çit, zemin, gölet, ev, yatak
/// altlıkları ve gece ışık havuzları tek bir arka plan görüntüsüne; her eşya
/// türü ([paintGardenKind]), bitki, tabela ve kedi kareleri küçük görüntülere
/// işlemcide çizilir ([PixelCanvas]).

enum GardenPlant { tulipBush, poemFlower }

/// Bahçe dünyasının yerleşimi: [GardenVillage] + gökyüzü bandı + taşımalar.
///
/// Köy koordinatı `(vx, vy)` dünya koordinatında `(vx, ground + vy)` olur.
class GardenLayout {
  GardenLayout(
    this.gifts, {
    int? top,
    this.owned = const {},
    this.house = 2,
    Map<String, GardenMove> moves = const {},
    GardenVillage? village,
  })  : top = top ?? (newLook.value ? 34 : 14),
        village =
            village ?? buildVillage(beds: max(6, ((gifts + 2) ~/ 3) * 3)) {
    horizon = this.top + 46;
    ground = horizon + 12;
    w = this.village.w == kLandBaseW ? kLandWorldW : this.village.w;
    h = ground + this.village.h;
    items = applyMoves(this.village.items, moves);
    _index();
  }

  static const bedW = 28, bedH = 12;

  final Set<String> owned;

  /// Evin görünen seviyesi (garden_house_art.dart).
  final int house;
  HouseLook get houseLookNow => houseLook(house);
  Rect signRect(GardenLand land) {
    final r = land.rect(village.h);
    return Rect.fromCenter(
        center:
            Offset(r.left + r.width / 2, ground + r.top + r.height ~/ 2 + 0.0),
        width: kLandSignW.toDouble(),
        height: kLandSignH.toDouble());
  }

  final int top, gifts;
  final GardenVillage village;
  late final int horizon, ground, w, h;
  late final List<GardenItem> items;

  late final Map<String, GardenItem> _byUid;
  late final Map<String, List<GardenItem>> _byKind;
  late final List<GardenItem> beds;
  late final List<Point<int>> wander;
  late final List<Point<int>> birdSpots;

  /// Aynı köy planı üstüne yeni taşımaları uygular.
  GardenLayout withMoves(Map<String, GardenMove> moves,
          {Set<String>? lands, int? house}) =>
      GardenLayout(gifts,
          top: top,
          moves: moves,
          village: village,
          owned: lands ?? owned,
          house: house ?? this.house);

  void _index() {
    final byUid = <String, GardenItem>{};
    final byKind = <String, List<GardenItem>>{};
    for (final it in items) {
      byUid[it.uid] = it;
      (byKind[it.kind] ??= []).add(it);
    }
    _byUid = byUid;
    _byKind = {
      for (final e in byKind.entries) e.key: List.unmodifiable(e.value),
    };
    final bedList = List<GardenItem>.of(byKind['bed'] ?? const []);
    bedList.sort((a, b) {
      final ia = _bedOrder(a.uid), ib = _bedOrder(b.uid);
      if (ia != ib) return ia.compareTo(ib);
      return a.uid.compareTo(b.uid);
    });
    beds = List.unmodifiable(bedList);
    _computeFreeSpots();
  }

  static int _bedOrder(String uid) {
    if (uid.startsWith('bed-')) {
      return int.tryParse(uid.substring(4)) ?? 1 << 20;
    }
    return 1 << 20;
  }

  /// Köy y'sini dünya y'sine çevirir.
  int worldY(int vy) => ground + vy;

  /// Eşyanın dünyadaki ayak noktası.
  Point<int> itemFoot(GardenItem it) => Point(it.x, ground + it.y);

  /// Eşya sprite'ının dünyadaki sol üst köşesi.
  Point<int> itemTopLeft(GardenItem it) => Point(
      it.x - lookBox(it.kind, it.dir).ax,
      ground + it.y - lookBox(it.kind, it.dir).ay);

  /// Eşya sprite'ının dünyadaki kaplama dikdörtgeni.
  Rect itemRect(GardenItem it) {
    final s = lookBox(it.kind, it.dir);
    return Rect.fromLTWH(
      (it.x - s.ax).toDouble(),
      (ground + it.y - s.ay).toDouble(),
      s.w.toDouble(),
      s.h.toDouble(),
    );
  }

  /// Zincir gölgesinin "x3" etiketi: gölgenin ayağında durur; dar ya da uzun
  /// yapıda [anchor]'ın resmine binecekse onun dışına kayar.
  Rect chainBadge(GardenItem ghost, GardenItem anchor) {
    const w = 13.0, h = 8.0;
    var x = ghost.x.toDouble();
    var y = worldY(ghost.y) - ghost.spec.fh / 2;
    final a = itemRect(anchor);
    if (ghost.y == anchor.y && ghost.x > anchor.x) {
      x = max(x, max(a.right + w / 2, anchor.x + w));
    } else if (ghost.y == anchor.y) {
      x = min(x, min(a.left - w / 2, anchor.x - w));
    } else if (ghost.x == anchor.x) {
      y = ghost.y > anchor.y ? max(y, a.bottom + h / 2) : min(y, a.top - h / 2);
    }
    return Rect.fromCenter(center: Offset(x, y), width: w, height: h);
  }

  /// Eşyanın dünyadaki çarpışma ayak izi.
  Rectangle<int> itemWorldFootprint(GardenItem it) {
    final f = it.footprint;
    return Rectangle(f.left, ground + f.top, f.width, f.height);
  }

  GardenItem? itemByUid(String uid) => _byUid[uid];
  List<GardenItem> itemsOfKind(String kind) => _byKind[kind] ?? const [];

  /// Bahçede en az bir tane duran türler.
  Set<String> get kinds => _byKind.keys.toSet();

  /// [uid] bir hediye yatağıysa (`bed-0`..) hediye indisini döndürür.
  int? giftIndexOf(String uid) {
    if (!uid.startsWith('bed-')) return null;
    final i = int.tryParse(uid.substring(4));
    if (i == null || i < 0 || i >= gifts) return null;
    return i;
  }

  /// [i]. ekim yatağı (`bed-i`, yoksa sıralı listeden).
  GardenItem? bedItem(int i) =>
      _byUid['bed-$i'] ?? (i >= 0 && i < beds.length ? beds[i] : null);

  /// [i]. yatağın dünyadaki sol üst köşesi.
  Point<int> bed(int i) {
    final it = bedItem(i);
    if (it != null) return itemTopLeft(it);
    return Point(w ~/ 2 - bedW ~/ 2, ground + 40);
  }

  /// Verilen yatak eşyası için bitkinin toprağa girdiği dünya noktası.
  Point<int> plantBaseFor(GardenItem it) => Point(it.x, ground + it.y - 4);

  /// [i]. hediye bitkisinin toprağa girdiği dünya noktası.
  Point<int> plantBase(int i) {
    final it = bedItem(i);
    if (it != null) return plantBaseFor(it);
    final b = bed(i);
    return Point(b.x + bedW ~/ 2, b.y + 7);
  }

  /// Verilen yatak eşyası için tabelanın yazı alanı (dünya birimi).
  Rect plaqueFor(GardenItem it) =>
      Rect.fromLTWH(it.x - 15.0, ground + it.y + 2.0, bedW + 2.0, 9);

  /// [i]. hediye tabelasının yazı alanı; ayakları 3 birim aşağı iner.
  Rect plaque(int i) {
    final it = bedItem(i);
    if (it != null) return plaqueFor(it);
    final b = bed(i);
    return Rect.fromLTWH(b.x - 1.0, b.y + 13.0, bedW + 2.0, 9);
  }

  /// Başlık tabelasının yazı kutusu (dünya birimi).
  /// Yeni görünümde ev uzundur: tabela çatının soluna, göğe asılır.
  int get titleX => newLook.value ? village.cottageX - 118 : village.titleX;

  Rect get title => Rect.fromLTWH(titleX + 1.0, top + 3.0, 60, 12);

  /// Başlık tabelası görüntüsünün (62×17) sol üst köşesi (ipler dahil).
  Point<int> get titleOrigin => Point(titleX, top);

  /// Başlık tabelasının dokunma/uzun basma alanı.
  Rect get titleBoardRect =>
      Rect.fromLTWH(titleX.toDouble(), top.toDouble(), 62, 17);

  /// Ana evin kapısı, gövdesi ve bacası (dünya birimi).
  Rect get cottage {
    final k = houseLookNow;
    return Rect.fromLTWH(village.cottageX + 19.0 - k.door, ground + 1.0 - k.h,
        k.w.toDouble(), k.h.toDouble());
  }

  Rect get cottageDoor =>
      Rect.fromLTWH(village.cottageX + 14.0, ground - 14.0, 10, 15);
  Point<int> get chimney {
    final c = houseLookNow.chimney, r = cottage;
    return Point(r.left.toInt() + c.x, r.top.toInt() + c.y);
  }

  /// Gölet merkezi ve yarıçapları (dünya birimi).
  Point<int> get pond => Point(village.pond.x, ground + village.pond.y);
  int get pondRx => village.pondRx;
  int get pondRy => village.pondRy;

  /// Suyun içinde mi (taş kenar hariç; ördekler ve balıklar için). Çizimdeki
  /// su elipsinden (pondRx-2.6, pondRy-2) bir parça içeride.
  bool inWater(double x, double y) {
    final rx = max(3.0, pondRx - 4.0), ry = max(2.0, pondRy - 3.0);
    final dx = (x - pond.x) / rx, dy = (y - pond.y - 1) / ry;
    return dx * dx + dy * dy < 1;
  }

  /// Kedinin gölete girmemesi için: [x],[y] (dünya) gölet elipsinin içinde mi?
  bool inPond(double x, double y) {
    final rx = pondRx + 3.0, ry = pondRy + 3.0;
    final dx = (x - pond.x) / rx, dy = (y - pond.y) / ry;
    return dx * dx + dy * dy < 1;
  }

  /// Kedi kulübesi (varsa ilk `catHouse` eşyası).
  GardenItem? get catHouse {
    final list = itemsOfKind('catHouse');
    return list.isEmpty ? null : list.first;
  }

  /// Kedi kulübesinin kapı girişi (dünya birimi).
  Point<int>? get door {
    final ch = catHouse;
    if (ch == null) return null;
    return Point(ch.x - 3, ground + ch.y + 1);
  }

  /// Sokak lambalarının dibi (dünya birimi).
  List<Point<int>> get lamps =>
      [for (final it in itemsOfKind('lamp')) itemFoot(it)];

  /// Kovanlı ağacın kovanı; ağaç dönünce o da yer değiştirir.
  Point<int> hiveSpot(GardenItem it) {
    final dx = switch (it.dir) {
      2 => 12,
      3 => it.spec.w - 1 - kHiveSpot.$1,
      _ => kHiveSpot.$1,
    };
    return Point(it.x - it.spec.ax + dx,
        ground + it.y - it.spec.ay + kHiveSpot.$2 - (it.dir == 2 ? 1 : 0));
  }

  /// Arı yuvalarının (kovanlı ağaç + arı kutusu) uçuş ağzı (dünya birimi).
  List<Point<int>> get hives => [
        for (final it in itemsOfKind('hiveTree')) hiveSpot(it),
        for (final it in itemsOfKind('apiary')) Point(it.x, ground + it.y - 7),
      ];

  /// Ana arı kovanı (yoksa null).
  Point<int>? get hive => hives.isEmpty ? null : hives.first;

  /// Ortam sesi kaynakları: su (gölet + çeşmeler), şömine (ev), arılar.
  List<Point<int>> get waterEmitters => [
        pond,
        for (final it in itemsOfKind('fountain'))
          Point(it.x, ground + it.y - 8),
      ];

  Point<int> get fireEmitter => Point(village.cottageX + 19, ground - 10);

  List<Point<int>> get beeEmitters => hives;

  /// Arıların ve kelebeklerin konabileceği çiçek başları (dünya birimi).
  List<Point<int>> beeFlowers(GardenSeason season) {
    final pts = <Point<int>>[];
    for (final it in items) {
      switch (it.kind) {
        case 'flowers' || 'flowerBed' || 'lavender':
          pts.add(Point(it.x, ground + it.y - 6));
        case 'roseBush':
          pts.add(Point(it.x, ground + it.y - 7));
        case 'planter':
          pts.add(Point(it.x, ground + it.y - 8));
        case 'sunflowers':
          pts.add(Point(it.x, ground + it.y - 16));
        case 'cherry' when season == GardenSeason.spring:
          pts.add(Point(it.x, ground + it.y - 28));
          pts.add(Point(it.x - 8, ground + it.y - 24));
          pts.add(Point(it.x + 8, ground + it.y - 24));
      }
    }
    for (var i = 0; i < gifts; i++) {
      final p = plantBase(i);
      pts.add(Point(p.x, p.y - 15));
    }
    return pts;
  }

  /// Kedinin hediye bitkisinin dibinde kıvrılıp uyuduğu dünya noktası.
  Point<int> napSpot(int i) {
    final it = bedItem(i);
    if (it == null) return wander.first;
    final x = (it.x - 7).clamp(8, w - 8);
    final y = (ground + it.y).clamp(ground + 8, h - 6);
    return Point(x, y);
  }

  /// [vx],[vy] köy koordinatı yürümek/konmak için boş mu?
  bool isVillageSpotFree(int vx, int vy, {int pad = 2}) {
    if (vx < 10 || vx > w - 10 || vy < 10 || vy > village.h - 10) {
      return false;
    }
    final cr = village.cottageRect;
    if (vx >= cr.left - pad - 2 &&
        vx < cr.left + cr.width + pad + 2 &&
        vy >= cr.top - pad &&
        vy < cr.top + cr.height + pad + 4) {
      return false;
    }
    final pr = village.pondRect;
    if (vx >= pr.left - pad &&
        vx < pr.left + pr.width + pad &&
        vy >= pr.top - pad &&
        vy < pr.top + pr.height + pad) {
      return false;
    }
    if (inPond(vx.toDouble(), (ground + vy).toDouble())) return false;
    if (inForest(vx, vy)) return false;
    for (final it in items) {
      final f = it.footprint;
      if (vx >= f.left - pad &&
          vx < f.left + f.width + pad &&
          vy >= f.top - pad &&
          vy < f.top + f.height + pad) {
        return false;
      }
    }
    return true;
  }

  /// Yeni görünümde satılmamış araziler ormandır: kimse ağaçların üstünde
  /// yürümez. Pay, sınırdaki taçların köye sarkan kısmıdır.
  bool inForest(num vx, num vy) =>
      newLook.value &&
      w == kLandWorldW &&
      vx > kLandBaseW - 8 &&
      kGardenLands.any((land) {
        if (owned.contains(land.id)) return false;
        final r = land.rect(village.h);
        return vx > r.left - 8 &&
            vx < r.left + r.width + 8 &&
            vy > r.top - 26 &&
            vy < r.top + r.height + 8;
      });

  /// Bir dünya noktası yürümek için güvenli mi?
  bool isWorldSpotFree(double wx, double wy, {int pad = 2}) =>
      isVillageSpotFree(wx.round(), (wy - ground).round(), pad: pad);

  // Kümes başına bir kez tara. Yürüyüş boyunca her ara nokta boş
  // kalır, her karede eşyalarla çarpışma sınaması gerekmez.
  final _runs = <String, List<(int, int, int)>>{};
  List<(int, int, int)> chickenRuns(GardenItem coop) =>
      _runs.putIfAbsent(coop.uid, () {
        final runs = <(int, int, int)>[];
        for (final dy in [8, 16, 23, 4, -3, -10, -17, 12, 20, -22]) {
          final y = coop.y + dy;
          final reach = sqrt(28 * 28 - dy * dy).floor();
          int? start;
          for (var x = coop.x - reach; x <= coop.x + reach + 1; x++) {
            if (x <= coop.x + reach && isVillageSpotFree(x, y, pad: 3)) {
              start ??= x;
            } else if (start != null) {
              if (x - start >= 5 &&
                  !runs.any((r) =>
                      (r.$3 - worldY(y)).abs() < 7 &&
                      start! < r.$2 + 8 &&
                      x > r.$1 - 8)) {
                // Dar geçitlerde kanatlar komşu eşyaya değmesin.
                final inset = min(4, (x - start - 5) ~/ 2);
                runs.add((start + inset, x - 1 - inset, worldY(y)));
                if (runs.length == 3) return runs;
              }
              start = null;
            }
          }
        }
        return runs;
      });

  void _computeFreeSpots() {
    const probes = [
      (0, 0),
      (8, 0),
      (-8, 0),
      (0, 8),
      (0, -8),
      (16, 0),
      (-16, 0),
      (0, 16),
      (0, -16),
      (12, 12),
      (-12, 12),
      (12, -12),
      (-12, -12),
    ];
    final free = <Point<int>>[];
    const cols = 10, rows = 6;
    final usableW = max(1, w - 24);
    final usableH = max(1, village.h - 24);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final cx = 12 + ((c + .5) * usableW / cols).round();
        final cy = 12 + ((r + .5) * usableH / rows).round();
        for (final (dx, dy) in probes) {
          final vx = cx + dx, vy = cy + dy;
          if (isVillageSpotFree(vx, vy, pad: 3)) {
            free.add(Point(vx, ground + vy));
            break;
          }
        }
      }
    }
    // Yollardan birkaç orta nokta da ekle (kedi patikalarda da yürüsün).
    final catPts = List<Point<int>>.of(free);
    for (final path in village.paths) {
      for (var i = 0; i + 1 < path.points.length; i++) {
        final a = path.points[i], b = path.points[i + 1];
        final mx = (a.x + b.x) ~/ 2, my = (a.y + b.y) ~/ 2;
        if (isVillageSpotFree(mx, my, pad: 2)) {
          catPts.add(Point(mx, ground + my));
        }
      }
    }
    if (catPts.isEmpty) {
      catPts.add(Point(w ~/ 2, ground + village.h ~/ 2));
    }
    wander = List.unmodifiable(catPts);

    // Kuş noktaları: çimen/açık alanlara dağılmış boş noktalar.
    final birds = <Point<int>>[];
    for (final p in free) {
      final vx = p.x, vy = p.y - ground;
      var onPlaza = false;
      for (final z in village.zones) {
        if (z.style == GardenZoneStyle.plaza &&
            vx >= z.rect.left &&
            vx < z.rect.left + z.rect.width &&
            vy >= z.rect.top &&
            vy < z.rect.top + z.rect.height) {
          onPlaza = true;
          break;
        }
      }
      if (!onPlaza) birds.add(p);
    }
    if (birds.length < 4) {
      birds
        ..clear()
        ..addAll(catPts);
    }
    birdSpots = List.unmodifiable(birds);
  }
}

int _seedOf(GardenLayout l) => l.w * 31 + l.h;

/// Yıldızlar (arka plan ve göz kırpan yıldızlar aynı tohumla).
List<Point<int>> gardenStars(GardenLayout l) {
  final rng = Random(_seedOf(l));
  return [
    for (var i = 0; i < l.w ~/ 2; i++)
      Point(
        rng.nextInt(l.w),
        l.top + rng.nextInt(max(1, l.horizon - l.top - 12)),
      ),
  ];
}

// ── Noel ampul dizileri ──

/// Bir tel: sarkarak uzar, her [every] birimde bir ampul taşır.
typedef GardenLightString = ({List<Point<int>> wire, List<Point<int>> bulbs});

GardenLightString _string(
    int x0, int x1, int y, int span, double sag, int every) {
  final wire = <Point<int>>[], bulbs = <Point<int>>[];
  for (var x = x0; x <= x1; x++) {
    final f = ((x - x0) % span) / span;
    final yy = y + (sag * sin(pi * f)).round();
    wire.add(Point(x, yy));
    if ((x - x0) % every == every ~/ 2) bulbs.add(Point(x, yy + 1));
  }
  return (wire: wire, bulbs: bulbs);
}

GardenLightString _eaveString(GardenLayout l) {
  final (x0, x1, up) = l.houseLookNow.eave;
  final left = l.cottage.left.toInt();
  return _string(left + x0, left + x1, l.ground - up, 10, 1.6, 3);
}

List<GardenLightString> _fenceStrings(GardenLayout l) {
  final list = <GardenLightString>[];
  final rightStart = l.cottage.right.toInt() + 6;
  if (rightStart + 18 < l.w) {
    list.add(_string(
        rightStart, min(l.w - 6, rightStart + 50), l.horizon + 5, 7, 1.8, 3));
  }
  for (var x = kLandBaseW + 6; x < l.w - 54; x += 80) {
    list.add(_string(x, x + 50, l.horizon + 5, 7, 1.8, 3));
  }
  final leftEnd = l.cottage.left.toInt() - 8;
  final leftStart = max(6, leftEnd - 50);
  if (leftEnd - leftStart >= 18) {
    list.add(_string(leftStart, leftEnd, l.horizon + 5, 7, 1.8, 3));
  }
  return list;
}

GardenLightString _fenceString(GardenLayout l) {
  final all = _fenceStrings(l);
  return (
    wire: [for (final s in all) ...s.wire],
    bulbs: [for (final s in all) ...s.bulbs],
  );
}

GardenLightString _titleString(GardenLayout l) {
  final t = l.title;
  return _string(
    t.left.toInt() - 1,
    t.right.toInt(),
    t.bottom.toInt() + 1,
    12,
    1.6,
    4,
  );
}

/// Büyük çamın (kBigTreeW×kBigTreeH) sprite içi Noel teli ve ampul konumları.
final GardenLightString kPineLightOffsets = () {
  final wire = <Point<int>>[], bulbs = <Point<int>>[];
  for (final (top, bottom, half) in kPineTiers) {
    final y0 = top + (bottom - top) * .4, y1 = bottom - 1.0;
    final x0 = kBigTreeCx - half * .55, x1 = kBigTreeCx + half * .85;
    final n = (x1 - x0).round();
    for (var k = 0; k <= n; k++) {
      final f = k / n;
      final p = Point(
        (x0 + (x1 - x0) * f).round(),
        (y0 + (y1 - y0) * f).round(),
      );
      wire.add(p);
      if (k % 3 == 1) bulbs.add(p);
    }
  }
  return (
    wire: List<Point<int>>.unmodifiable(wire),
    bulbs: List<Point<int>>.unmodifiable(bulbs),
  );
}();

/// Çardağın (46×42) saçak altı peri ışıkları (y=17 saçak çizgisinin hemen altı).
const List<Point<int>> kGazeboBulbOffsets = [
  Point(7, 18),
  Point(11, 19),
  Point(14, 18),
  Point(19, 18),
  Point(23, 19),
  Point(26, 18),
  Point(32, 18),
  Point(35, 19),
  Point(38, 18),
];

/// Sabit Noel ampul grupları: saçak (0), arka çit (1), başlık tabelası (2).
/// Çam ampulleri her `bigPine` eşyasıyla birlikte canlı çizilir.
List<GardenLightString> gardenLightGroups(GardenLayout l) =>
    [_eaveString(l), _fenceString(l), _titleString(l)];

const kBulbColors = [
  Color(0xFFFF4A5A),
  Color(0xFFFFD24A),
  Color(0xFF5ADB7A),
  Color(0xFF5AB8FF),
  Color(0xFFFF8AD8),
];

// ── Renkler ──

const _k = Color(0xFF3B2416);
const _wood = Color(0xFFB07A4C), _woodDark = Color(0xFF7A4A2E);
const _woodLight = Color(0xFFD19A68), _woodDeep = Color(0xFF5A3420);
const _snow = Color(0xFFF2F7FD), _snowShadow = Color(0xFFC3D3EA);
const _white = Color(0xFFFFFFFF);
const _warm = Color(0xFFFFD98A);

List<Color> _skyBands(GardenPhase p) => switch (p) {
      GardenPhase.night => const [
          Color(0xFF111A42),
          Color(0xFF172251),
          Color(0xFF1E2B60),
          Color(0xFF28366F),
          Color(0xFF35407E),
          Color(0xFF474C8C),
        ],
      GardenPhase.dawn => const [
          Color(0xFF3A3A7A),
          Color(0xFF6A5A9E),
          Color(0xFFB07AA8),
          Color(0xFFE89AA0),
          Color(0xFFFFBF9A),
          Color(0xFFFFD9A8),
        ],
      GardenPhase.day => const [
          Color(0xFF5FB7F0),
          Color(0xFF74C3F3),
          Color(0xFF8FD0F6),
          Color(0xFFA9DCF8),
          Color(0xFFC6E9FA),
          Color(0xFFE2F4FB),
        ],
      GardenPhase.dusk => const [
          Color(0xFF2D2A6A),
          Color(0xFF5A3A82),
          Color(0xFF9A4A86),
          Color(0xFFD9687A),
          Color(0xFFF59A6A),
          Color(0xFFFFC27A),
        ],
    };

/// Zemin: ana, açık, koyu.
(Color, Color, Color) _groundColors(GardenSeason s) => switch (s) {
      GardenSeason.winter => (_snow, _white, _snowShadow),
      GardenSeason.spring => (
          const Color(0xFF6CBF4A),
          const Color(0xFF8AD668),
          const Color(0xFF4F9A36),
        ),
      GardenSeason.summer => (
          const Color(0xFF5AAE3B),
          const Color(0xFF76C653),
          const Color(0xFF438A2C),
        ),
      GardenSeason.autumn => (
          const Color(0xFF9AA64A),
          const Color(0xFFB8B85A),
          const Color(0xFF7C8A38),
        ),
    };

/// Ekran kenarlarını boyamak için zeminin (gölgelenmiş) rengi.
Color gardenGroundColor(GardenTime t) => t.shade(_groundColors(t.season).$1);
Color gardenSkyColor(GardenTime t) => _skyBands(t.phase).first;

// ── Durağan sahne ──

/// [b] yerleşiminin arka planı [a]'nınkiyle aynı mı? Eşyaların çoğu ayrı
/// sprite'tır; arka plana yalnız araziler ve gece ışıkları (yatakların pembe
/// ışığı da) işlenir. Noel ampulleri birçok eşyaya asılır: o zaman hep
/// yeniden çizilir.
bool sameGardenBackground(GardenLayout a, GardenLayout b, GardenTime t) {
  // Yeni görünümde eşyanın gölgesi zemine işlenir.
  if (newLook.value) {
    return a.house == b.house &&
        identical(a.village, b.village) &&
        a.owned.length == b.owned.length &&
        a.owned.containsAll(b.owned) &&
        a.items.length == b.items.length &&
        a.items.indexed.every((e) {
          final p = e.$2, q = b.items[e.$1];
          return p.uid == q.uid && p.x == q.x && p.y == q.y && p.dir == q.dir;
        });
  }
  if (t.christmas ||
      !identical(a.village, b.village) ||
      a.top != b.top ||
      a.gifts != b.gifts ||
      a.house != b.house ||
      a.owned.length != b.owned.length ||
      !a.owned.containsAll(b.owned)) {
    return false;
  }
  bool same(List<GardenItem> x, List<GardenItem> y) {
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      final p = x[i], q = y[i];
      if (p.uid != q.uid || p.x != q.x || p.y != q.y || p.dir != q.dir) {
        return false;
      }
    }
    return true;
  }

  return !t.dark ||
      const ['lamp', 'gazebo', 'toolShed', 'bed']
          .every((k) => same(a.itemsOfKind(k), b.itemsOfKind(k)));
}

/// Kamera haritanın altına biraz taşar: resim orada bu kadar satır sürer.
const kGroundBelow = 128;

/// [below] verilirse haritanın altına zeminin devamı eklenir. Kilitli
/// arazilerin çalısı ve çiti oraya yansımaz.
/// Arka plan, çevresindeki ormanla; dünyada x = −[kFrameSide]'dan başlar.
PixelCanvas _framed(GardenLayout l, GardenTime t) => newLook.value
    ? paintBackground2(l, t, below: kGroundBelow)
    : frameGarden(paintGardenBackground(l, t, below: kGroundBelow), t,
        ground: l.ground,
        bottom: l.h,
        gap: l.w == kLandWorldW ? (584, 618) : null,
        trail: l.village.trail.isEmpty
            ? null
            : (x, y) => l.village.trailDistance(x, y - l.ground));

PixelCanvas paintGardenBackground(GardenLayout l, GardenTime t,
    {int below = 0}) {
  final px = GPx(PixelCanvas(l.w, l.h + below), t.shade);
  final rng = Random(_seedOf(l) + 1);
  _sky(px, l, t, rng);
  _hills(px, l, t);
  // Çit arkası dar şerit + köy zemini (paintTerrain).
  px.r(0, l.horizon + 2, l.w, l.ground - l.horizon - 2,
      _groundColors(t.season).$1);
  paintTerrain(px, l.village, t, oy: l.ground, worldW: l.w);
  final lands = l.w == kLandWorldW;
  if (lands) {
    // Araziler ortak zeminin üstüne oturur; kenarları o zemine karışır.
    final vh = l.village.h;
    final blend = LandBlend(px.c, oy: l.ground, villageH: vh);
    int seedOf(Rectangle<int> r) => r.left * 31 + r.top;
    for (final land in kGardenLands) {
      final r = land.rect(vh);
      paintLandGround(px, land, r, t,
          oy: l.ground, seed: seedOf(r), base: false);
    }
    blend.apply();
    paintLandSeams(px, t, oy: l.ground, villageH: vh);
  }
  px.c.mirrorBelow(l.h);
  if (lands) {
    final vh = l.village.h;
    int seedOf(Rectangle<int> r) => r.left * 31 + r.top;
    bool locked(int col, int row) => kGardenLands
        .any((o) => o.col == col && o.row == row && !l.owned.contains(o.id));
    for (final land in kGardenLands) {
      if (l.owned.contains(land.id)) continue;
      final r = land.rect(vh);
      paintLandLocked(px, land, r, t,
          oy: l.ground,
          seed: seedOf(r),
          left: !locked(land.col - 1, land.row),
          top: !locked(land.col, land.row - 1));
    }
  }
  _fence(px, l, t);
  _pond(px, l, t);
  px.blit(
      paintHouse(l.house, t), l.cottage.left.toInt(), l.cottage.top.toInt());
  if (t.christmas) _wires(px, l, t);
  if (t.dark) _nightLights(px, l, t);
  return px.c;
}

void _sky(GPx px, GardenLayout l, GardenTime t, Random rng) {
  final bands = _skyBands(t.phase), n = bands.length, h = l.horizon;
  for (var y = 0; y < h; y++) {
    final pos = y * n / h;
    final b = pos.floor().clamp(0, n - 1), f = pos - b;
    px.lit(0, y, l.w, 1, bands[b]);
    if (f > .66 && b + 1 < n) {
      for (var x = y % 2; x < l.w; x += 2) {
        px.lit(x, y, 1, 1, bands[b + 1]);
      }
    }
  }
  final arcTop = l.top + 23, arcLow = l.horizon - 17;
  final cx = (l.w * .14 + t.sky * l.w * .72).round();
  final cy = arcLow - (sin(pi * t.sky) * (arcLow - arcTop)).round();
  if (t.night) {
    final stars = gardenStars(l);
    for (var i = 0; i < stars.length; i++) {
      final s = stars[i];
      final col =
          i % 3 == 0 ? const Color(0xFFB9C8FF) : const Color(0xFFFFF4D6);
      if (i % 11 == 0) {
        px.lit(s.x - 1, s.y, 3, 1, col.withAlpha(0x80));
        px.lit(s.x, s.y - 1, 1, 3, col.withAlpha(0x80));
        px.lit(s.x, s.y, 1, 1, _white);
      } else {
        px.lit(s.x, s.y, 1, 1, col);
      }
    }
    // Ay: hale, kraterler, solda parlak kenar.
    px.c.glow(cx + .5, cy + .5, 20, 20, const Color(0xFFC9D6FF), .2, steps: 4);
    px.ellipse(cx + .5, cy + .5, 6.3, 6.3, const Color(0xFFFFF7DC), glow: true);
    px.ellipse(cx + 1.6, cy + 1.4, 4.4, 4.4, const Color(0xFFF1E6C2),
        glow: true);
    const crater = Color(0xFFDCCDA6);
    px.lit(cx - 2, cy - 2, 2, 2, crater);
    px.lit(cx + 2, cy + 1, 2, 2, crater);
    px.lit(cx - 1, cy + 3, 1, 1, crater);
    px.lit(cx + 3, cy - 3, 1, 1, crater);
    px.lit(cx - 5, cy - 1, 1, 3, _white);
    px.lit(cx - 4, cy - 3, 1, 1, _white);
    return;
  }
  final day = t.phase == GardenPhase.day;
  final sun = day ? const Color(0xFFFFE27A) : const Color(0xFFFF9A5A);
  px.c.glow(cx + .5, cy + .5, 16, 16,
      day ? const Color(0xFFFFF8D0) : const Color(0xFFFFC890), .35);
  px.ellipse(cx + .5, cy + .5, 5.2, 5.2, sun, glow: true);
  px.ellipse(cx - .3, cy - .3, 3.2, 3.2,
      day ? const Color(0xFFFFF3B8) : const Color(0xFFFFC08A),
      glow: true);
  if (day) {
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      px.lit((cx + .5 + cos(a) * 8).floor(), (cy + .5 + sin(a) * 8).floor(), 1,
          1, sun);
    }
  }
  // Bulutlar (tüm genişliğe yayılır).
  final (cb, cs, ch) = switch (t.phase) {
    GardenPhase.day => t.winter
        ? (const Color(0xFFE6ECF6), const Color(0xFFC3D0E4), _white)
        : (const Color(0xFFF2F8FF), const Color(0xFFC9DCF0), _white),
    _ => (
        const Color(0xFFFFD0D6),
        const Color(0xFFD996B4),
        const Color(0xFFFFE9E0),
      ),
  };
  for (var i = 0; i < l.w ~/ 45; i++) {
    final x = i * 45.0 + rng.nextInt(24), y = l.top + 18.0 + rng.nextInt(16);
    final w = 16 + rng.nextInt(8);
    for (final (col, dy, k) in [
      (cs, 1.0, 1.0),
      (cb, 0.0, 1.0),
      (ch, -.8, .5),
    ]) {
      px.ellipse(x + w * .28, y + 1 + dy, w * .26 * k, 2.8 * k, col,
          glow: true);
      px.ellipse(x + w * .55, y - .5 + dy, w * .3 * k, 3.6 * k, col,
          glow: true);
      px.ellipse(x + w * .8, y + 1.2 + dy, w * .2 * k, 2.4 * k, col,
          glow: true);
    }
    px.lit(x + 2, y + 3, w - 3, 1, cs);
  }
}

void _hills(GPx px, GardenLayout l, GardenTime t) {
  final hz = l.horizon;
  final (far, farDark, cap, near, nearHi, tree) = switch (t.season) {
    GardenSeason.winter => (
        const Color(0xFFCAD8EC),
        const Color(0xFFAEC0DA),
        _white,
        const Color(0xFFE3ECF7),
        _white,
        const Color(0xFF3E6E5A),
      ),
    GardenSeason.spring => (
        const Color(0xFF9CC7D8),
        const Color(0xFF84B0C6),
        const Color(0xFFB6D9E6),
        const Color(0xFF7FC48A),
        const Color(0xFF98D6A0),
        const Color(0xFF3F8F5A),
      ),
    GardenSeason.summer => (
        const Color(0xFF8FBFD0),
        const Color(0xFF78A8BE),
        const Color(0xFFA9D2E0),
        const Color(0xFF6DB872),
        const Color(0xFF86CA88),
        const Color(0xFF2F7D4A),
      ),
    GardenSeason.autumn => (
        const Color(0xFFC4B0A0),
        const Color(0xFFAA9688),
        const Color(0xFFD8C8B8),
        const Color(0xFFC9A25A),
        const Color(0xFFDAB66E),
        const Color(0xFF8A5A2A),
      ),
  };
  double mount(num x) =>
      14 + 5 * sin(x / 11 + .5) + 3 * sin(x / 4.3) + 2 * sin(x / 23 + 2);
  double hill(num x) => 6 + 2.5 * sin(x / 8 + 2) + 1.2 * sin(x / 3.1);
  for (var x = 0; x < l.w; x++) {
    final m = mount(x).round();
    final lit = mount(x + 1) > mount(x);
    px.r(x, hz - m, 1, m, lit ? far : farDark);
    if (m > 17) px.r(x, hz - m, 1, m - 16, lit ? cap : farDark);
    final n = hill(x).round();
    px.r(x, hz - n + 2, 1, n, near);
    px.p(x, hz - n + 2, nearHi);
  }
  // Uzak tepelerde küçük çamlar.
  for (var x = 3; x < l.w - 3; x += 7 + (x * 5) % 4) {
    final base = hz - hill(x).round() + 3;
    const rows = [1, 1, 3, 3, 5, 5];
    for (var i = 0; i < rows.length; i++) {
      px.r(x - rows[i] ~/ 2, base - rows.length + i, rows[i], 1, tree);
      if (t.winter && i.isEven) {
        px.p(x - rows[i] ~/ 2, base - rows.length + i, _white);
      }
    }
  }
}

void _fence(GPx px, GardenLayout l, GardenTime t) {
  final top = l.horizon + 2;
  for (final ry in [top + 3, top + 7]) {
    px.r(0, ry - 1, l.w, 4, _woodDeep);
    px.r(0, ry, l.w, 2, _wood);
    px.r(0, ry, l.w, 1, _woodLight);
    if (t.winter) px.r(0, ry - 1, l.w, 1, _snow);
  }
  for (var x = 1; x < l.w + 2; x += 7) {
    px.r(x - 2, top + 1, 5, 11, _woodDeep);
    px.p(x - 1, top, _woodDeep);
    px.p(x + 1, top, _woodDeep);
    px.p(x, top - 1, _woodDeep);
    px.p(x, top, _wood);
    px.r(x - 1, top + 1, 1, 10, _woodLight);
    px.r(x, top + 1, 1, 10, _wood);
    px.r(x + 1, top + 1, 1, 10, _woodDark);
    px.p(x, top + 4, _woodDeep);
    if (t.winter) {
      px.r(x - 1, top, 3, 1, _snow);
      px.p(x, top - 1, _snow);
      px.p(x, top - 2, _snowShadow);
    }
  }
  if (t.christmas) {
    // Çam dallı çelenk; ampuller ekranda yanıp söner.
    for (final p in _fenceString(l).wire) {
      px.r(p.x, p.y - 1, 1, 2, const Color(0xFF2F7D4A));
      if (p.x.isEven) px.p(p.x, p.y - 1, const Color(0xFF4CA864));
      if (p.x % 7 == 3) px.p(p.x, p.y + 1, const Color(0xFF23603A));
    }
  }
}

/// Başlık tabelası (62×17; sol üst köşesi [GardenLayout.titleOrigin]).
/// Sallanabilsin diye ayrı görüntüdür; yazısı ekranda üstüne çizilir.
PixelCanvas paintTitleBoard(GardenTime t) {
  final px = GPx.size(62, 17, t.shade);
  const x = 1, y = 3;
  const w = 60, h = 12;
  const rope = Color(0xFFC9A26A);
  for (final rx in [x + 8, x + 51]) {
    px.r(rx - 1, y - 3, 3, 3, _k);
    px.r(rx, y - 3, 1, 3, rope);
  }
  px.r(x - 1, y - 1, w + 2, h + 2, _k);
  px.r(x, y, w, h, _wood);
  px.r(x, y, w, 1, _woodLight);
  px.r(x, y + 5, w, 1, _woodDark);
  px.r(x, y + 6, w, 1, _woodLight);
  px.r(x, y + h - 1, w, 1, _woodDark);
  px.r(x, y, 1, h, _woodLight);
  px.r(x + w - 1, y, 1, h, _woodDark);
  for (final (nx, ny) in [
    (x + 2, y + 2),
    (x + w - 3, y + 2),
    (x + 2, y + 8),
    (x + w - 3, y + 8),
  ]) {
    px.p(nx, ny, const Color(0xFFE6DCCB));
    px.p(nx + 1, ny + 1, _woodDeep);
  }
  if (t.winter) {
    px.r(x - 1, y - 2, w + 2, 2, _snow);
    px.r(x + 4, y - 3, 10, 1, _snow);
    px.r(x + 36, y - 3, 14, 1, _snow);
    px.r(x - 1, y - 1, w + 2, 1, _snowShadow);
    for (final dx in [6, 21, 44, 55]) {
      px.p(x + dx, y, _snow);
    }
  }
  if (t.christmas) {
    // Köşelerde çobanpüskülü.
    for (final hx in [x - 1, x + w - 4]) {
      px.r(hx, y - 2, 5, 2, const Color(0xFF2F7D4A));
      px.r(hx + 1, y - 3, 3, 1, const Color(0xFF4CA864));
      px.p(hx + 2, y - 2, const Color(0xFFE23A4A));
      px.p(hx + 3, y - 1, const Color(0xFFE23A4A));
    }
  }
  return px.c;
}

/// Gölet: köyün [GardenVillage.pond] noktasına, [pondRx]/[pondRy] ölçüsünde.
void _pond(GPx px, GardenLayout l, GardenTime t) {
  final c = l.pond;
  final cx = c.x + .5, cy = c.y + .5;
  final rx = l.pondRx.toDouble(), ry = l.pondRy.toDouble();
  final wrx = max(5.0, rx - 2.6), wry = max(3.0, ry - 2.0);
  final sx = wrx / 14.2, sy = wry / 4.8;

  final (stone, stoneLight, stoneDark) = t.winter
      ? (
          const Color(0xFFB9C4D6),
          const Color(0xFFE6EEF9),
          const Color(0xFF8E9BB2),
        )
      : (
          const Color(0xFFA59C8C),
          const Color(0xFFC8C0B0),
          const Color(0xFF7E7668),
        );
  // Alt zemin gölgesi ve taş kıyı halkası.
  px.ellipse(cx, cy + 1.6, rx + 1.4, ry + 1.0, const Color(0x381A0E06),
      glow: true);
  px.ellipse(cx, cy + 1.0, rx + 1.0, ry + .8, _k);
  px.ellipse(cx, cy + .5, rx, ry, stone);
  final dots = (2 * pi * (rx + ry) * .5).round().clamp(34, 96);
  for (var a = 0; a < dots; a++) {
    final ang = a / dots * 2 * pi;
    final pxX = (cx + cos(ang) * (rx - 1.0)).floor();
    final pxY = (cy + .5 + sin(ang) * (ry - .7)).floor();
    if (a % 3 == 0) {
      px.p(pxX, pxY, stoneDark);
    } else if (sin(ang) < -.15 && a % 2 == 0) {
      px.p(pxX, pxY, stoneLight);
    }
  }
  int ox(num d) => c.x + (d * sx).round();
  int oy(num d) => c.y + (d * sy).round();
  if (t.winter) {
    px.ellipse(cx, cy, wrx, wry, const Color(0xFFC2DDF0));
    px.ellipse(cx - .5, cy - .3, wrx * .88, wry * .82, const Color(0xFFCFE6F5));
    px.ellipse(
        cx - 1.5, cy - .8, wrx * .68, wry * .58, const Color(0xFFE2F1FA));
    px.line(ox(-8), oy(-1), ox(-3), oy(2), const Color(0xFF9DB4CC));
    px.line(ox(-3), oy(2), ox(2), oy(0), const Color(0xFF9DB4CC));
    px.line(ox(5), oy(-2), ox(9), oy(1), const Color(0xFF9DB4CC));
    px.r(ox(-9), oy(-3), max(3, (5 * sx).round()), 1, _white);
    px.r(ox(2), oy(2), max(3, (6 * sx).round()), 1, _white);
    px.r(ox(-4), oy(3), max(2, (3 * sx).round()), 1, _white);
    px.r(ox(-13), oy(-3), max(5, (8 * sx).round()), 1, _snow);
    px.r(ox(6), oy(-4), max(5, (9 * sx).round()), 1, _snow);
    px.r(ox(-14), oy(-1), 3, 2, _snow);
    return;
  }
  // Kıyıdan merkeze derinleşen gölet suyu.
  px.ellipse(cx, cy, wrx, wry, const Color(0xFF347AB6));
  px.ellipse(cx, cy + .4, wrx * .93, wry * .86, const Color(0xFF4798D2));
  px.ellipse(cx + .5, cy + .8, wrx * .72, wry * .64, const Color(0xFF3A86C4));
  // Su parıltıları.
  px.r(ox(-8), oy(-2), max(3, (5 * sx).round()), 1, const Color(0xFF8FD0F6));
  px.r(ox(-6), oy(-3), max(2, (3 * sx).round()), 1, const Color(0xFFC4EAFF));
  px.r(ox(2), oy(1), max(4, (6 * sx).round()), 1, const Color(0xFF8FD0F6));
  px.r(ox(-10), oy(2), max(2, (4 * sx).round()), 1, const Color(0xFF8FD0F6));
  px.r(ox(5), oy(3), max(2, (3 * sx).round()), 1, const Color(0xFF78C0EE));
  // Nilüfer yaprakları ve çiçekleri.
  for (final (lx, ly) in [
    (ox(6), oy(-2)),
    (ox(-5), oy(2)),
    (ox(-9), oy(-1)),
  ]) {
    px.ellipse(lx + .5, ly + .5, 2.3, 1.2, const Color(0xFF58B14C));
    px.p(lx, ly, const Color(0xFF7CCB5A));
    px.p(lx + 1, ly + 1, const Color(0xFF3F8F3A));
  }
  px.p(ox(6), oy(-2) - 1, const Color(0xFFFFB3D1));
  px.p(ox(6) + 1, oy(-2) - 1, const Color(0xFFFF8FB3));
  px.p(ox(-5), oy(2) - 1, const Color(0xFFFFF0F6));
}

/// Ev saçağındaki ampul teli (tabela ve çamların teli ekranda çizilir).
void _wires(GPx px, GardenLayout l, GardenTime t) {
  const wire = Color(0xFF243626);
  for (final p in _eaveString(l).wire) {
    px.p(p.x, p.y, wire);
  }
}

/// Akşam ve gece: lamba ışık havuzları, ev pencereleri, hediye yatakları,
/// çardak ışıkları ve Noel ampul haleleri.
void _nightLights(GPx px, GardenLayout l, GardenTime t) {
  final c = px.c;
  final k = t.night ? 1.0 : .7;
  for (final p in l.lamps) {
    c.glow(p.x + .5, p.y - .5, 16, 7, _warm, .45 * k);
    c.glow(p.x + .5, p.y - 21.5, 8, 8, const Color(0xFFFFE6A8), .4 * k);
  }
  for (final gz in l.itemsOfKind('gazebo')) {
    final wy = l.worldY(gz.y);
    c.glow(gz.x + .5, wy - 6.0, 22, 10, _warm, .32 * k);
  }
  for (final shed in l.itemsOfKind('toolShed')) {
    final wy = l.worldY(shed.y);
    c.glow(shed.x + 5.5, wy - 4.0, 10, 5, _warm, .32 * k);
  }
  final g = l.ground, x0 = l.village.cottageX;
  for (final wx in l.houseLookNow.windows) {
    c.glow(l.cottage.left + wx + .5, g + 2.5, 7, 3.5, _warm, .35 * k);
  }
  c.glow(x0 + 19.0, g + 3, 6, 3.5, _warm, .3 * k);
  for (var i = 0; i < l.gifts; i++) {
    final b = l.plantBase(i);
    c.glow(b.x + .5, b.y - 4.0, 14, 12, const Color(0xFFFFB8DC), .18 * k);
  }
  if (t.christmas) {
    final lights = [for (final grp in gardenLightGroups(l)) ...grp.bulbs];
    for (var i = 0; i < lights.length; i++) {
      c.glow(
        lights[i].x + .5,
        lights[i].y + .5,
        3.5,
        3.5,
        kBulbColors[i % kBulbColors.length],
        .3 * k,
        steps: 2,
      );
    }
    for (final pine in l.itemsOfKind('bigPine')) {
      final tl = l.itemTopLeft(pine);
      c.glow(tl.x + kBigTreeCx + .5, tl.y + 2.5, 9, 9, const Color(0xFFFFF0A0),
          .5 * k);
      for (var i = 0; i < kPineLightOffsets.bulbs.length; i++) {
        final b = kPineLightOffsets.bulbs[i];
        c.glow(
          tl.x + b.x + .5,
          tl.y + b.y + .5,
          3.5,
          3.5,
          kBulbColors[i % kBulbColors.length],
          .28 * k,
          steps: 2,
        );
      }
    }
  }
}

// ── Ana sayfa düğmesi ──

const List<String> kGardenIcon = [
  '............',
  '...rr.rr....',
  '..rhrrrrr...',
  '..rrrrrrr...',
  '...rrrrr....',
  '....rrr.....',
  '.....r......',
  '..gg.G.gg...',
  '.ggggGgggg..',
  '....gGg.....',
  '..ssssssss..',
  '.SSSSSSSSSS.',
];

const Map<String, Color> kGardenIconPalette = {
  'r': Color(0xFFFF5D8F),
  'h': Color(0xFFFFC2D6),
  'g': Color(0xFF58B14C),
  'G': Color(0xFF3F8F3A),
  's': Color(0xFF8B5A3C),
  'S': Color(0xFF5A3826),
};

/// Bahçenin bütün görüntüleri; [GardenArt.load] ile işlemcide üretilir.
class GardenArt {
  GardenArt._(
    this.time,
    this.layout,
    this.background,
    this.plants,
    this.cat,
    this.plaque,
    this.props,
  );

  final GardenTime time;
  GardenLayout layout;
  ui.Image background;
  final ui.Image plaque;
  final Map<GardenPlant, List<ui.Image>> plants;
  final Map<CatPose, ui.Image> cat;

  /// Tür/varyant sprite'ları (`'kind#variant'`), başlık (`'title'`), arı
  /// (`'bee0..1'`) ve kuş (`'bird0..4'`).
  final Map<String, ui.Image> props;
  bool _disposed = false;
  int _bgVersion = 0;

  /// [props] haritası için standart sprite anahtarı. Büyüyen bitkinin
  /// ara aşaması [stage] (solgunsa [wilted]) ile ayrı pişirilir.
  static String spriteKey(String kind, int variant,
      {int? stage, bool wilted = false}) {
    final n = gardenKind(kind)?.variants ?? 1;
    final v = ((variant % n) + n) % n;
    if (stage == null) return '$kind#$v';
    return '$kind#$v@$stage${wilted ? 'w' : ''}';
  }

  ui.Image? lookSprite(GardenItem item, int level) =>
      props[lookKey(item.kind, item.variant, item.dir, level)];

  /// Önbellek bu zaman dilimine ait. Aşama değişirken kare atlamamak
  /// için yalnız ekilmiş türlerin dört aşamasını birlikte hazırla.
  Future<bool> ensureFarm(GardenLayout scene, FarmState state) {
    final wanted = <String, PixelCanvas Function(GardenTime)>{};
    for (final job in state.jobs.values) {
      wanted['good:${job.recipe}'] = (_) => paintGoodIcon(job.recipe);
      if (job.spec?.isCrop == true) {
        for (var stage = 0; stage < 4; stage++) {
          wanted['crop:${job.recipe}:$stage'] =
              (t) => paintCrop(job.recipe, stage, t);
        }
        for (final (stage, gust) in kCropSwaySets) {
          wanted[cropSwayKey(job.recipe, stage, gust)] =
              (t) => paintCropSway(job.recipe, stage, t, gust: gust);
        }
      }
    }
    for (final queue in state.queues.values) {
      for (final batch in queue) {
        wanted['good:${batch.recipe}'] = (_) => paintGoodIcon(batch.recipe);
      }
    }
    if (kAnimalBuildings.any((k) => scene.itemsOfKind(k).isNotEmpty)) {
      wanted['good:feed'] = (_) => paintGoodIcon('feed');
    }
    if (scene.itemsOfKind('chickenCoop').isNotEmpty) {
      for (var v = 0; v < 3; v++) {
        for (var f = 0; f < 5; f++) {
          wanted['hen:$v:$f'] =
              (t) => animalOr('hen:$v:$f', t, () => paintChicken(f, v, t));
        }
      }
    }
    if (scene.itemsOfKind(kCropPlot).isNotEmpty) {
      wanted['buff:well'] = (_) => paintFarmUiIcon('water');
      wanted['ui:sickle'] = (_) => paintFarmUiIcon('sickle');
      wanted['ui:wateringCan'] = (_) => paintFarmUiIcon('wateringCan');
      wanted['buff:scarecrow'] = (t) => paintLook('scarecrow', 0, 0, 1, t);
    }
    // Kesilen ağacın odunu ambara uçar.
    wanted['good:wood'] = (_) => paintGoodIcon('wood');
    return ensureExtras(wanted);
  }

  /// Tepsideki tohumlar: imleç resmi ve ekilir ekilmez görünecek ilk aşama.
  Future<bool> ensureSeeds(Iterable<String> crops) => ensureExtras({
        for (final c in crops) ...{
          'good:$c': (_) => paintGoodIcon(c),
          'crop:$c:0': (t) => paintCrop(c, 0, t),
        },
      });

  Future<bool> ensureLooks(Iterable<(GardenItem, int)> wanted) => ensureExtras({
        for (final (it, level) in wanted)
          lookKey(it.kind, it.variant, it.dir, level): (t) =>
              paintLook(it.kind, it.variant, it.dir, level, t),
      });

  ui.Image? itemSprite(GardenItem item, {int? stage, bool wilted = false}) =>
      stage == null
          ? lookSprite(item, 1)
          : props[
              spriteKey(item.kind, item.variant, stage: stage, wilted: wilted)];

  /// Büyüme aşamaları eski resimleri, tam boy eşyalar görünüşleri kullanır.
  Future<bool> ensureSprites(
          Iterable<(String kind, int variant, int? stage, bool wilted)>
              wanted) =>
      ensureExtras({
        for (final (kind, variant, stage, wilted) in wanted)
          if (gardenKind(kind) != null)
            if (stage == null)
              lookKey(kind, variant, 0, 1): (t) =>
                  paintLook(kind, variant, 0, 1, t)
            else
              spriteKey(kind, variant, stage: stage, wilted: wilted): (t) =>
                  paintAnyKind(kind, variant, t, stage: stage, wilted: wilted),
      });

  final _baking = <String>{};

  /// Ek sprite'ları (görünüşler, iskele, toplama baloncuğu, engeller)
  /// [time] ile pişirip [props] içine ekler; anahtar zaten varsa atlanır.
  /// Bir şey eklendiyse true.
  Future<bool> ensureExtras(
      Map<String, PixelCanvas Function(GardenTime t)> wanted) async {
    final jobs = <String, Future<ui.Image>>{
      for (final e in wanted.entries)
        if (!props.containsKey(e.key) && _baking.add(e.key))
          e.key: e.value(time).toImage(),
    };
    if (jobs.isEmpty) return false;
    for (final e in jobs.entries) {
      final img = await e.value;
      _baking.remove(e.key);
      if (_disposed) {
        img.dispose();
        continue;
      }
      props[e.key]?.dispose();
      props[e.key] = img;
    }
    return !_disposed;
  }

  static Future<GardenArt> load(GardenLayout l, GardenTime t) async {
    final bg = _framed(l, t).toImage();
    final plants = {
      for (final p in GardenPlant.values)
        p: Future.wait([
          for (final s in const [-1, 0, 1]) paintPlant(p, s, t).toImage(),
        ]),
    };
    final cat = {
      for (final pose in CatPose.values)
        pose: animalOr('cat:${pose.name}', t, () => paintCat(pose, t.soft))
            .toImage(),
    };
    final plaque = paintPlaque(t).toImage();
    final props = <String, Future<ui.Image>>{
      for (final land in kGardenLands)
        for (final ready in [true, false])
          'land:${land.id}:$ready': () {
            final px = GPx.size(kLandSignW, kLandSignH, t.shade);
            paintLandSign(px, land, t, affordable: ready);
            return px.c.toImage();
          }(),
      'title': paintTitleBoard(t).toImage(),
      for (var f = 0; f < 2; f++)
        'bee$f': animalOr('bee$f', t, () => paintBee(f)).toImage(),
      for (var f = 0; f < 5; f++)
        'bird$f': animalOr('bird$f', t, () => paintBird(f, t)).toImage(),
      for (var f = 0; f < 2; f++) 'water$f': paintWaterIcon(f).toImage(),
      // Yeni canlılar (garden_critters.dart).
      for (var f = 0; f < kDuckFrames; f++) ...{
        'duck1:$f': animalOr('duck1:$f', t, () => paintDuck(f, t, drake: true))
            .toImage(),
        'duck0:$f': animalOr('duck0:$f', t, () => paintDuck(f, t, drake: false))
            .toImage(),
      },
      for (var f = 0; f < kBunnyFrames; f++)
        'bunny$f': animalOr('bunny$f', t, () => paintBunny(f, t)).toImage(),
      for (var f = 0; f < kSquirrelFrames; f++)
        'squirrel$f':
            animalOr('squirrel$f', t, () => paintSquirrel(f, t)).toImage(),
      for (var v = 0; v < kButterflyVariants; v++)
        for (var f = 0; f < kButterflyFrames; f++)
          'bfly$v:$f':
              animalOr('bfly$v:$f', t, () => paintButterfly(f, v)).toImage(),
      for (var f = 0; f < kFireflyFrames; f++)
        'ffly$f': animalOr('ffly$f', t, () => paintFirefly(f)).toImage(),
      for (var f = 0; f < kDucklingFrames; f++)
        'duckling$f':
            animalOr('duckling$f', t, () => paintDuckling(f, t)).toImage(),
      for (var f = 0; f < kHedgehogFrames; f++)
        'hedgehog$f':
            animalOr('hedgehog$f', t, () => paintHedgehog(f, t)).toImage(),
      // Gölet (garden_critters_pond.dart).
      for (var f = 0; f < kFrogFrames; f++)
        'frog$f': animalOr('frog$f', t, () => paintFrog(f, t)).toImage(),
      for (var v = 0; v < kLilyVariants; v++)
        'lily$v': animalOr('lily$v', t, () => paintLilyPad(v, t)).toImage(),
      for (var v = 0; v < kKoiVariants; v++)
        for (var f = 0; f < kKoiFrames; f++)
          'koi$v:$f':
              animalOr('koi$v:$f', t, () => paintKoi(f, v, t)).toImage(),
      // Ustalar (garden_builders.dart).
      for (var w = 0; w < 2; w++)
        for (var f = 0; f < kBuilderFrames; f++)
          'builder$w:$f':
              animalOr('builder$w:$f', t, () => paintBuilder(f, w, t))
                  .toImage(),
      for (var f = 0; f < kSparkFrames; f++)
        'spark$f': paintHammerSpark(f).toImage(),
      for (var f = 0; f < kSleepZFrames; f++) 'zz$f': paintSleepZ(f).toImage(),
      for (var f = 0; f < kUpArrowFrames; f++)
        'uparrow$f': paintUpArrow(f).toImage(),
    };
    for (final it in l.items) {
      if (it.kind == 'snowman' && !t.winter) continue;
      final key = lookKey(it.kind, it.variant, it.dir, 1);
      props.putIfAbsent(
          key, () => paintLook(it.kind, it.variant, it.dir, 1, t).toImage());
    }
    return GardenArt._(
      t,
      l,
      await bg,
      {for (final e in plants.entries) e.key: await e.value},
      {for (final e in cat.entries) e.key: await e.value},
      await plaque,
      {for (final e in props.entries) e.key: await e.value},
    );
  }

  /// Sadece arka planı yeni yerleşime göre yeniden pişirir (sprite'lar kalır).
  /// Eski arka plan görüntüsünü döndürür; çağıran bir kare sonra dispose eder.
  /// Görünüş değişmeyecekse hiç çizmez, null döner.
  Future<ui.Image?> rebakeBackground(GardenLayout next) async {
    final v = ++_bgVersion;
    if (sameGardenBackground(layout, next, time)) {
      layout = next;
      return null;
    }
    final fresh = await _framed(next, time).toImage();
    if (_disposed || v != _bgVersion) {
      fresh.dispose();
      return null;
    }
    final old = background;
    background = fresh;
    layout = next;
    return old;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    background.dispose();
    plaque.dispose();
    for (final i in props.values) {
      i.dispose();
    }
    for (final list in plants.values) {
      for (final i in list) {
        i.dispose();
      }
    }
    for (final i in cat.values) {
      i.dispose();
    }
  }
}
