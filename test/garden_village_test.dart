import 'dart:collection';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/garden/garden_decor.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_px.dart';
import 'package:hukuk_reels/features/garden/garden_terrain.dart';
import 'package:hukuk_reels/features/garden/garden_time.dart';
import 'package:hukuk_reels/features/garden/garden_village.dart';

const _previewFlag = String.fromEnvironment('PREVIEW');
const _previewDir =
    '/private/tmp/claude-501/s/303793203869/scratchpad/agents/v2/preview/planner';

bool get _wantPreview => _previewFlag == '1' || _previewFlag == 'true';

/// İki dikdörtgen gerçekten (yarı-açık piksel alanı olarak) örtüşüyor mu?
bool _rectsOverlap(Rectangle<int> a, Rectangle<int> b) =>
    a.left < b.left + b.width &&
    b.left < a.left + a.width &&
    a.top < b.top + b.height &&
    b.top < a.top + a.height;

/// Nokta [p] ile [a]-[b] doğru parçası arasındaki en kısa Öklid uzaklığı.
double _pointToSegmentDist(double px, double py, Point<int> a, Point<int> b) {
  final vx = (b.x - a.x).toDouble();
  final vy = (b.y - a.y).toDouble();
  final len2 = vx * vx + vy * vy;
  if (len2 == 0) {
    final dx = px - a.x;
    final dy = py - a.y;
    return sqrt(dx * dx + dy * dy);
  }
  final t = (((px - a.x) * vx + (py - a.y) * vy) / len2).clamp(0.0, 1.0);
  final projX = a.x + t * vx;
  final projY = a.y + t * vy;
  final dx = px - projX;
  final dy = py - projY;
  return sqrt(dx * dx + dy * dy);
}

/// [rect] dikdörtgeni ile [a]-[b] doğru parçası arasındaki en kısa uzaklık.
double _rectToSegmentDist(Rectangle<int> rect, Point<int> a, Point<int> b) {
  final left = rect.left.toDouble();
  final right = (rect.left + rect.width).toDouble();
  final top = rect.top.toDouble();
  final bottom = (rect.top + rect.height).toDouble();

  // Parça uçları dikdörtgen içindeyse uzaklık 0.
  bool contains(double x, double y) =>
      x >= left && x <= right && y >= top && y <= bottom;
  if (contains(a.x.toDouble(), a.y.toDouble()) ||
      contains(b.x.toDouble(), b.y.toDouble())) {
    return 0;
  }

  // Parça dikdörtgenin herhangi bir kenarıyla kesişiyorsa uzaklık 0.
  final corners = [
    (left, top),
    (right, top),
    (right, bottom),
    (left, bottom),
  ];
  for (var i = 0; i < 4; i++) {
    final (x1, y1) = corners[i];
    final (x2, y2) = corners[(i + 1) % 4];
    if (_segmentsIntersect(
      a.x.toDouble(),
      a.y.toDouble(),
      b.x.toDouble(),
      b.y.toDouble(),
      x1,
      y1,
      x2,
      y2,
    )) {
      return 0;
    }
  }

  // En kısa uzaklık: köşe → parça ya da uç → dikdörtgen kenarı.
  var best = double.infinity;
  for (final (cx, cy) in corners) {
    best = min(best, _pointToSegmentDist(cx, cy, a, b));
  }
  for (final pt in [a, b]) {
    final cx = pt.x.toDouble().clamp(left, right);
    final cy = pt.y.toDouble().clamp(top, bottom);
    final dx = pt.x - cx;
    final dy = pt.y - cy;
    best = min(best, sqrt(dx * dx + dy * dy));
  }
  return best;
}

bool _segmentsIntersect(
  double x1,
  double y1,
  double x2,
  double y2,
  double x3,
  double y3,
  double x4,
  double y4,
) {
  double cross(
          double ax, double ay, double bx, double by, double cx, double cy) =>
      (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
  final d1 = cross(x3, y3, x4, y4, x1, y1);
  final d2 = cross(x3, y3, x4, y4, x2, y2);
  final d3 = cross(x1, y1, x2, y2, x3, y3);
  final d4 = cross(x1, y1, x2, y2, x4, y4);
  if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) &&
      ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
    return true;
  }
  return false;
}

/// [rect] dikdörtgeni [path] yolunun (width/2 tamponlu) alanıyla çakışıyor mu?
bool _rectOverlapsPath(Rectangle<int> rect, GardenPath path) {
  final half = path.width / 2.0;
  for (var i = 0; i + 1 < path.points.length; i++) {
    if (_rectToSegmentDist(rect, path.points[i], path.points[i + 1]) < half) {
      return true;
    }
  }
  return false;
}

/// Kedinin (14×4 ayak izi) köy içinde [start]'tan hedef noktalara yürüyüp
/// yürüyemediğini 2 br'lik ızgarada BFS ile doğrular.
Set<Point<int>> _catReachable(GardenVillage v, Point<int> start) {
  const step = 2;
  final gw = v.w ~/ step;
  final gh = v.h ~/ step;

  final obstacles = <Rectangle<int>>[
    v.cottageRect,
    v.pondRect,
    for (final it in v.items) it.footprint,
  ];

  bool freeAt(int x, int y) {
    // Kedinin ayak izi: 14×4, x merkezli.
    final cat = Rectangle(x - 7, y - 3, 14, 4);
    if (cat.left < 2 ||
        cat.top < 2 ||
        cat.left + cat.width > v.w - 2 ||
        cat.top + cat.height > v.h - 2) {
      return false;
    }
    for (final ob in obstacles) {
      if (_rectsOverlap(cat, ob)) return false;
    }
    return true;
  }

  final sx = (start.x ~/ step) * step;
  final sy = (start.y ~/ step) * step;
  final visited = <Point<int>>{};
  if (!freeAt(sx, sy)) return visited;

  final queue = Queue<Point<int>>()..add(Point(sx, sy));
  visited.add(Point(sx, sy));
  const dirs = [
    Point(step, 0),
    Point(-step, 0),
    Point(0, step),
    Point(0, -step)
  ];
  while (queue.isNotEmpty) {
    final cur = queue.removeFirst();
    for (final d in dirs) {
      final nx = cur.x + d.x;
      final ny = cur.y + d.y;
      if (nx < 0 || ny < 0 || nx >= gw * step || ny >= gh * step) continue;
      final np = Point(nx, ny);
      if (visited.contains(np)) continue;
      if (freeAt(nx, ny)) {
        visited.add(np);
        queue.add(np);
      }
    }
  }
  return visited;
}

void main() {
  const requiredUids = [
    'big-pine',
    'cat-house',
    'snowman',
    'hive-tree',
    'well',
    'barrow',
  ];

  group('buildVillage sert kurallar ve tutarlılık', () {
    for (final beds in [2, 6, 9, 12, 15]) {
      test('beds = $beds için tüm yerleşim kuralları sağlanır', () {
        final v = buildVillage(beds: beds);

        // Boyut sınırları.
        expect(v.w, inInclusiveRange(400, 480));
        expect(v.h, inInclusiveRange(420, 520));
        expect(v.cottageX, greaterThanOrEqualTo(0));
        expect(v.cottageX + 38, lessThanOrEqualTo(v.w));
        expect(v.titleX, greaterThanOrEqualTo(0));
        expect(v.titleX + 62, lessThanOrEqualTo(v.w));

        // Eşya sayısı ve lamba sayısı.
        expect(v.items.length, inInclusiveRange(140, 200));
        final lamps = v.items.where((it) => it.kind == 'lamp').toList();
        expect(lamps.length, inInclusiveRange(12, 16));

        // Benzersiz ve geçerli uid'ler, türler, çeşitler.
        final uids = <String>{};
        final usedKinds = <String>{};
        for (final it in v.items) {
          expect(uids.add(it.uid), isTrue,
              reason: 'Tekrarlanan uid: ${it.uid}');
          expect(kGardenKinds.containsKey(it.kind), isTrue,
              reason: 'Bilinmeyen tür: ${it.kind}');
          final spec = it.spec;
          expect(it.variant, inInclusiveRange(0, spec.variants - 1),
              reason: '${it.uid} için çeşit aralık dışı: ${it.variant}');
          usedKinds.add(it.kind);
        }

        // Eski dekor kayıtları okunabilir, yeni köyde balkabağı yok.
        expect(usedKinds, isNot(contains('pumpkins')));
        final missingKinds = kGardenKinds.keys.toSet().difference(usedKinds)
          ..remove('pumpkins');
        expect(missingKinds, isEmpty,
            reason: 'Kullanılmayan türler: $missingKinds');

        // Zorunlu uid'ler.
        for (final req in requiredUids) {
          expect(uids.contains(req), isTrue, reason: 'Eksik zorunlu uid: $req');
        }

        // Ekim yatakları: max(6, 3'e yuvarlanmış beds) adet ve okuma sırasında.
        final expectedBeds = max(6, ((beds + 2) ~/ 3) * 3);
        final bedItems = [
          for (var i = 0; i < expectedBeds; i++)
            v.items.firstWhere(
              (it) => it.uid == 'bed-$i',
              orElse: () => fail('bed-$i eksik'),
            ),
        ];
        expect(v.items.where((it) => it.kind == 'bed').length, expectedBeds);
        for (var i = 0; i < bedItems.length; i++) {
          final b = bedItems[i];
          expect(b.kind, 'bed');
          if (i % 3 > 0) {
            final prev = bedItems[i - 1];
            expect(b.y, prev.y, reason: 'Aynı sıradaki yataklar hizalı olmalı');
            expect(b.x - prev.x, inInclusiveRange(34, 38));
          }
          if (i >= 3) {
            final above = bedItems[i - 3];
            expect(b.x, above.x, reason: 'Sütunlar hizalı olmalı');
            expect(b.y - above.y, inInclusiveRange(33, 38));
          }
        }

        // Yatak tabela (altta 16 br) ve bitki (üstte 26 br) boşluğu.
        for (final bed in bedItems) {
          final plaqueStrip = Rectangle(bed.x - 15, bed.y + 1, 30, 16);
          final plantStrip = Rectangle(bed.x - 14, bed.y - 11 - 26, 28, 26);
          for (final other in v.items) {
            if (other.uid == bed.uid) continue;
            expect(_rectsOverlap(plaqueStrip, other.footprint), isFalse,
                reason: '${other.uid}, ${bed.uid} tabela alanına giriyor');
            if (other.kind != 'bed') {
              expect(_rectsOverlap(plantStrip, other.footprint), isFalse,
                  reason: '${other.uid}, ${bed.uid} bitki alanına giriyor');
            }
          }
        }

        // Ayak izi sınırları, sprite üst sınırı, ev ve gölet çakışmasızlığı.
        for (final it in v.items) {
          final fp = it.footprint;
          expect(fp.left, greaterThanOrEqualTo(2),
              reason: '${it.uid} sol sınır dışı: $fp');
          expect(fp.top, greaterThanOrEqualTo(2),
              reason: '${it.uid} üst sınır dışı: $fp');
          expect(fp.left + fp.width, lessThanOrEqualTo(v.w - 2),
              reason: '${it.uid} sağ sınır dışı: $fp');
          expect(fp.top + fp.height, lessThanOrEqualTo(v.h - 2),
              reason: '${it.uid} alt sınır dışı: $fp');
          expect(it.spriteTopLeft.y, greaterThanOrEqualTo(-40),
              reason:
                  '${it.uid} sprite tepesi -40 üstünde: ${it.spriteTopLeft}');
          expect(fp.intersects(v.cottageRect), isFalse,
              reason: '${it.uid} evle çakışıyor: $fp vs ${v.cottageRect}');
          expect(fp.intersects(v.pondRect), isFalse,
              reason: '${it.uid} göletle çakışıyor: $fp vs ${v.pondRect}');
        }

        // İki eşyanın ayak izi örtüşmez (kenardan dahi temas etmez).
        for (var i = 0; i < v.items.length; i++) {
          for (var j = i + 1; j < v.items.length; j++) {
            final a = v.items[i], b = v.items[j];
            expect(
              a.footprint.intersects(b.footprint),
              isFalse,
              reason:
                  'Çakışan ayak izi: ${a.uid} (${a.footprint}) <-> ${b.uid} (${b.footprint})',
            );
          }
        }

        // Yollar sınır içinde; ana cadde evin kapısından başlar.
        expect(v.paths, isNotEmpty);
        final mainStreet = v.paths.first;
        expect(mainStreet.style, GardenPathStyle.cobble);
        expect(mainStreet.width, inInclusiveRange(10, 12));
        expect(mainStreet.points.first, Point(v.cottageX + 18, 0));

        for (final p in v.paths) {
          expect(p.points.length, greaterThanOrEqualTo(2));
          for (final pt in p.points) {
            expect(pt.x, inInclusiveRange(0, v.w));
            expect(pt.y, inInclusiveRange(0, v.h));
          }
        }

        // onPath == false olan eşyalar yolla örtüşmez.
        for (final it in v.items) {
          if (it.spec.onPath) continue;
          for (var pi = 0; pi < v.paths.length; pi++) {
            expect(
              _rectOverlapsPath(it.footprint, v.paths[pi]),
              isFalse,
              reason:
                  '${it.uid} (${it.footprint}) #$pi numaralı yolla örtüşüyor',
            );
          }
        }

        // Aynı sırada yan yana duran çok-çeşitli eşyalar aynı çeşidi tekrarlamaz.
        final byKindRow = <(String, int), List<GardenItem>>{};
        for (final it in v.items) {
          if (it.spec.variants <= 1) continue;
          byKindRow.putIfAbsent((it.kind, it.y), () => []).add(it);
        }
        for (final entry in byKindRow.entries) {
          final row = entry.value..sort((a, b) => a.x.compareTo(b.x));
          for (var i = 0; i + 1 < row.length; i++) {
            final gap = row[i + 1].x - row[i].x;
            if (gap <= max(row[i].spec.w + 16, 48)) {
              expect(
                row[i].variant,
                isNot(row[i + 1].variant),
                reason:
                    'Yan yana aynı çeşit: ${row[i].uid} ve ${row[i + 1].uid}',
              );
            }
          }
        }

        // Kedi tüm ana bölgeler arasında yürüyebilir (en az 14 br geçit).
        final extraY = max(0, (expectedBeds ~/ 3) - 4) * 36;
        final reach = _catReachable(v, Point(v.cottageX + 18, 12));
        expect(reach, isNotEmpty, reason: 'Kedi başlangıç noktası tıkalı');
        final checkpoints = <String, Point<int>>{
          'ön bahçe kapısı': Point(v.cottageX + 18, 106),
          'odunluk önü': const Point(84, 82),
          'meyve bahçesi yolu': const Point(366, 106),
          'köy meydanı kuzey': Point(v.cottageX + 18, 198),
          'sebze tarlası girişi': const Point(162, 216),
          'çiçek bahçesi yürüyüş yolu': const Point(368, 256),
          'gölet kıyısı yaklaşımı': Point(162, 368 + extraY),
          'piknik çimi girişi': Point(286, 358 + extraY),
        };
        for (final cp in checkpoints.entries) {
          final target = Point((cp.value.x ~/ 2) * 2, (cp.value.y ~/ 2) * 2);
          expect(reach.contains(target), isTrue,
              reason: 'Kedi "${cp.key}" ($target) noktasına ulaşamıyor');
        }
      });
    }

    test('belirlenimlidir: iki çağrı birebir aynı köyü üretir', () {
      final a = buildVillage(beds: 9);
      final b = buildVillage(beds: 9);
      expect(a.w, b.w);
      expect(a.h, b.h);
      expect(a.cottageX, b.cottageX);
      expect(a.titleX, b.titleX);
      expect(a.pond, b.pond);
      expect(a.items.length, b.items.length);
      for (var i = 0; i < a.items.length; i++) {
        expect(a.items[i].toString(), b.items[i].toString());
      }
    });
  });

  test('PREVIEW=1 için şematik ve gerçek önizleme PNG çıktıları', () async {
    if (!_wantPreview) return;

    final v = buildVillage(beds: 9);
    await Directory(_previewDir).create(recursive: true);

    await _writeSchematic(v, '$_previewDir/schematic.png', scale: 3);

    // Gerçek render: diğer ajanlar çizicileri tamamlarken hata olursa
    // testi asla başarısız kılma.
    try {
      await _writeRealRender(v, '$_previewDir/render.png', scale: 3);
    } catch (e) {
      // ignore: avoid_print
      print('render.png önizlemesi atlandı/kısmi hata: $e');
    }
  });
}

// ── Önizleme yardımcıları ──

ui.Color _zoneColor(GardenZoneStyle s) => switch (s) {
      GardenZoneStyle.lawn => const ui.Color(0xFFD6F0C8),
      GardenZoneStyle.meadow => const ui.Color(0xFFE3ECD2),
      GardenZoneStyle.plaza => const ui.Color(0xFFEAE3D2),
      GardenZoneStyle.field => const ui.Color(0xFFEAD9C4),
      GardenZoneStyle.orchard => const ui.Color(0xFFCDE2BE),
    };

ui.Color _pathColor(GardenPathStyle s) => switch (s) {
      GardenPathStyle.cobble => const ui.Color(0xFF454B54),
      GardenPathStyle.gravel => const ui.Color(0xFF666A70),
      GardenPathStyle.dirt => const ui.Color(0xFF6B4C35),
      GardenPathStyle.stepping => const ui.Color(0xFF535D68),
    };

ui.Color _familyColor(String kind) => switch (kind) {
      'bed' => const ui.Color(0xFFA0522D),
      'lamp' => const ui.Color(0xFFE6B800),
      'bigPine' ||
      'fruitTree' ||
      'hiveTree' ||
      'oak' ||
      'birch' ||
      'cherry' ||
      'smallPine' =>
        const ui.Color(0xFF1F7A3E),
      'catHouse' ||
      'gazebo' ||
      'toolShed' ||
      'fountain' ||
      'well' ||
      'gardenArch' ||
      'swing' =>
        const ui.Color(0xFF2B59C3),
      'picketFence' || 'hedge' => const ui.Color(0xFF8C7A26),
      'flowers' ||
      'flowerBed' ||
      'roseBush' ||
      'sunflowers' ||
      'lavender' ||
      'bush' ||
      'tallGrass' ||
      'reeds' ||
      'pumpkins' ||
      'mushrooms' =>
        const ui.Color(0xFFC73E82),
      _ => const ui.Color(0xFFD97224),
    };

Future<void> _saveScaled(PixelCanvas src, String outPath, int scale) async {
  final outW = src.width * scale;
  final outH = src.height * scale;
  final img = await src.toImage();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()
    ..filterQuality = ui.FilterQuality.none
    ..isAntiAlias = false;
  canvas.drawImageRect(
    img,
    ui.Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
    paint,
  );
  img.dispose();
  final pic = recorder.endRecording();
  final outImg = await pic.toImage(outW, outH);
  final bytes = await outImg.toByteData(format: ui.ImageByteFormat.png);
  pic.dispose();
  outImg.dispose();
  final file = File(outPath);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

void _drawRectOutline(GPx px, int x, int y, int w, int h, ui.Color col) {
  px.r(x, y, w, 1, col);
  px.r(x, y + h - 1, w, 1, col);
  px.r(x, y, 1, h, col);
  px.r(x + w - 1, y, 1, h, col);
}

void _drawDashedRect(GPx px, int x, int y, int w, int h, ui.Color col) {
  for (var dx = 0; dx < w; dx++) {
    if ((dx ~/ 3).isEven) {
      px.p(x + dx, y, col);
      px.p(x + dx, y + h - 1, col);
    }
  }
  for (var dy = 0; dy < h; dy++) {
    if ((dy ~/ 3).isEven) {
      px.p(x, y + dy, col);
      px.p(x + w - 1, y + dy, col);
    }
  }
}

void _drawPathSchematic(GPx px, GardenPath p, int oy) {
  final col = _pathColor(p.style);
  final half = p.width / 2.0;
  if (p.style == GardenPathStyle.stepping) {
    for (var i = 0; i + 1 < p.points.length; i++) {
      final a = p.points[i], b = p.points[i + 1];
      final dist = a.distanceTo(b);
      final steps = max(1, (dist / 8).round());
      for (var k = 0; k <= steps; k++) {
        final f = k / steps;
        final cx = a.x + (b.x - a.x) * f;
        final cy = oy + a.y + (b.y - a.y) * f;
        px.ellipse(cx, cy, half, half * 0.7, col);
      }
    }
    return;
  }
  for (var i = 0; i + 1 < p.points.length; i++) {
    final a = p.points[i], b = p.points[i + 1];
    final minX = max(0, min(a.x, b.x) - half.ceil());
    final maxX = min(px.c.width - 1, max(a.x, b.x) + half.ceil());
    final minY = max(oy, oy + min(a.y, b.y) - half.ceil());
    final maxY = min(px.c.height - 1, oy + max(a.y, b.y) + half.ceil());
    for (var y = minY; y <= maxY; y++) {
      for (var x = minX; x <= maxX; x++) {
        if (_pointToSegmentDist(x + 0.5, (y - oy) + 0.5, a, b) <= half) {
          px.p(x, y, col);
        }
      }
    }
  }
}

Future<void> _writeSchematic(
  GardenVillage v,
  String outPath, {
  int scale = 3,
}) async {
  const oy = 46;
  final px = GPx.size(v.w, oy + v.h);

  // Gökyüzü bandı ve taban zemin.
  px.r(0, 0, v.w, oy, const ui.Color(0xFFEAF4FB));
  px.r(0, oy - 1, v.w, 1, const ui.Color(0xFF9EA8A0));
  px.r(0, oy, v.w, v.h, const ui.Color(0xFFF3F5EE));

  // Bölgeler (soluk dolgular).
  for (final z in v.zones) {
    px.r(z.rect.left, oy + z.rect.top, z.rect.width, z.rect.height,
        _zoneColor(z.style));
    _drawRectOutline(px, z.rect.left, oy + z.rect.top, z.rect.width,
        z.rect.height, const ui.Color(0x443B2416));
  }

  // Yollar (koyu).
  for (final p in v.paths) {
    _drawPathSchematic(px, p, oy);
  }

  // Gökyüzü tabelası, ev ve gölet.
  px.r(v.titleX, 8, 62, 17, const ui.Color(0x88C89B5A));
  _drawRectOutline(px, v.titleX, 8, 62, 17, const ui.Color(0xFF5A3420));

  px.r(v.cottageX, oy - 33, 38, 34, const ui.Color(0x66C9505C));
  _drawRectOutline(px, v.cottageX, oy - 33, 38, 34, const ui.Color(0xFF7E2A36));
  px.r(v.cottageRect.left, oy + v.cottageRect.top, v.cottageRect.width,
      v.cottageRect.height, const ui.Color(0xFF7E2A36));

  px.ellipse(v.pond.x, oy + v.pond.y, v.pondRx + 3, v.pondRy + 3,
      const ui.Color(0xFF7D8B99));
  px.ellipse(
      v.pond.x, oy + v.pond.y, v.pondRx, v.pondRy, const ui.Color(0xFF4A9AD4));

  // Eşyalar: önce sprite çerçeveleri, sonra ayak izi dolguları.
  for (final it in v.items) {
    final col = _familyColor(it.kind);
    final tl = it.spriteTopLeft;
    _drawRectOutline(
        px, tl.x, oy + tl.y, it.spec.w, it.spec.h, col.withAlpha(0xA0));
  }
  for (final it in v.items) {
    final col = _familyColor(it.kind);
    final fp = it.footprint;
    px.r(fp.left, oy + fp.top, fp.width, fp.height, col);
    if (it.kind == 'lamp') {
      _drawRectOutline(
          px, it.x - 4, oy + it.y - 4, 9, 9, const ui.Color(0xAAFFD24A));
    }
  }

  // İlk telefon kamera görünümü (~124×110, üst orta).
  final camX = (v.w - 124) ~/ 2;
  _drawDashedRect(px, camX, 2, 124, 110, const ui.Color(0xFF0099CC));

  await _saveScaled(px.c, outPath, scale);
}

Future<void> _writeRealRender(
  GardenVillage v,
  String outPath, {
  int scale = 3,
}) async {
  const oy = 60;
  const t = GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5);
  final px = GPx.size(v.w, oy + v.h, t.soft);

  // Yaz gökyüzü ve ufuk arka çiti.
  const skyBands = [
    ui.Color(0xFF5FB7F0),
    ui.Color(0xFF74C3F3),
    ui.Color(0xFF8FD0F6),
    ui.Color(0xFFA9DCF8),
    ui.Color(0xFFC6E9FA),
    ui.Color(0xFFE2F4FB),
  ];
  final bandH = (oy / skyBands.length).ceil();
  for (var i = 0; i < skyBands.length; i++) {
    px.r(0, i * bandH, v.w, bandH, skyBands[i]);
  }
  // Ufuk çiti.
  px.r(0, oy - 7, v.w, 1, const ui.Color(0xFF5A3420));
  px.r(0, oy - 6, v.w, 6, const ui.Color(0xFFB07A4C));
  for (var x = 0; x < v.w; x += 6) {
    px.r(x, oy - 8, 2, 8, const ui.Color(0xFFD19A68));
    px.r(x + 2, oy - 8, 1, 8, const ui.Color(0xFF5A3420));
  }

  // Zemin (paintTerrain).
  try {
    paintTerrain(px, v, t, oy: oy);
  } catch (_) {
    px.r(0, oy, v.w, v.h, const ui.Color(0xFF6FAE4F));
  }

  // Gölet.
  px.ellipse(v.pond.x, oy + v.pond.y, v.pondRx + 3, v.pondRy + 3,
      const ui.Color(0xFF7E7668));
  px.ellipse(v.pond.x, oy + v.pond.y, v.pondRx + 2, v.pondRy + 2,
      const ui.Color(0xFFB0A898));
  px.ellipse(
      v.pond.x, oy + v.pond.y, v.pondRx, v.pondRy, const ui.Color(0xFF3E8DC4));
  px.ellipse(v.pond.x - 2, oy + v.pond.y - 2, v.pondRx - 4, v.pondRy - 3,
      const ui.Color(0xFF5EB4E6));

  // Başlık tabelası (62×17) ve ana kır evi (38×34) yer tutucu silüeti.
  px.r(v.titleX, 10, 62, 14, const ui.Color(0xFFB07A4C));
  _drawRectOutline(px, v.titleX, 10, 62, 14, const ui.Color(0xFF3B2416));
  px.r(v.cottageX + 3, oy - 16, 32, 16, const ui.Color(0xFFF2E3C4));
  px.r(v.cottageX, oy - 28, 38, 12, const ui.Color(0xFFC9505C));
  px.r(v.cottageX + 5, oy - 33, 28, 5, const ui.Color(0xFFA53D4A));
  px.r(v.cottageX + 16, oy - 12, 6, 12, const ui.Color(0xFF7A4A2E));
  _drawRectOutline(
      px, v.cottageX + 3, oy - 16, 32, 16, const ui.Color(0xFF3B2416));

  // Eşyaları ayak y değerine göre derinlik sıralı çiz.
  final sorted = [...v.items]..sort((a, b) {
      final dy = a.y.compareTo(b.y);
      return dy != 0 ? dy : a.x.compareTo(b.x);
    });

  final cache = <String, PixelCanvas>{};
  for (final it in sorted) {
    final key = '${it.kind}#${it.variant}';
    final sprite = cache.putIfAbsent(key, () {
      try {
        return paintGardenKind(it.kind, it.variant, t);
      } catch (_) {
        final fb = GPx.size(it.spec.w, it.spec.h);
        fb.r(1, 1, it.spec.w - 2, it.spec.h - 2, _familyColor(it.kind));
        fb.outline(const ui.Color(0xFF2E2018));
        return fb.c;
      }
    });
    final tl = it.spriteTopLeft;
    px.c.blit(sprite, tl.x, oy + tl.y);
  }

  await _saveScaled(px.c, outPath, scale);
}
