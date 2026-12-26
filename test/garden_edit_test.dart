import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_icon.dart';
import 'package:hukuk_reels/features/garden/garden_edit.dart';
import 'package:hukuk_reels/features/garden/garden_gifts.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_look.dart';
import 'package:hukuk_reels/features/garden/garden_level_chip.dart';
import 'package:hukuk_reels/features/garden/garden_level_sheet.dart';
import 'package:hukuk_reels/features/garden/garden_upgrades_panel.dart';
import 'package:hukuk_reels/features/garden/garden_upgrade_preview.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

class _FakeGardenSync implements GardenSyncApi {
  final _moves = <String, GardenMove>{};
  final _changes = ChangeNotifier();
  final saved = <GardenMove>[];
  int refreshCalls = 0;
  int startPollingCalls = 0;
  int stopPollingCalls = 0;
  int resetCalls = 0;

  @override
  Map<String, GardenMove> get moves => Map.unmodifiable(_moves);

  @override
  Listenable get changes => _changes;

  @override
  Future<bool> refresh() async {
    refreshCalls++;
    return false;
  }

  @override
  Future<void> save(GardenMove move) async {
    saved.add(move);
    _moves[move.uid] = move;
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    _changes.notifyListeners();
  }

  void pushRemote(GardenMove move) {
    _moves[move.uid] = move;
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    _changes.notifyListeners();
  }

  @override
  void startPolling() => startPollingCalls++;

  @override
  void stopPolling() => stopPollingCalls++;

  @override
  Future<void> resetAll() async {
    resetCalls++;
    _moves.clear();
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    _changes.notifyListeners();
  }
}

GardenVillage _testVillage() => const GardenVillage(
      w: 200,
      h: 200,
      cottageX: 20,
      titleX: 70,
      pond: Point(150, 150),
      pondRx: 18,
      pondRy: 10,
      paths: [
        GardenPath(
            [Point(100, 0), Point(100, 200)], 12, GardenPathStyle.cobble),
        GardenPath(
            [Point(20, 100), Point(80, 160)], 10, GardenPathStyle.gravel),
      ],
      zones: [],
      items: [
        GardenItem('bench-1', 'bench', 60, 60),
        GardenItem('lamp-1', 'lamp', 100, 60),
        GardenItem('rock-1', 'rock', 140, 60),
        GardenItem('snowman-1', 'snowman', 40, 180),
      ],
    );

Offset _worldToScreen(WidgetTester tester, Offset world) {
  final t = tester.widget<Transform>(find.ancestor(
    of: find.byType(OverflowBox),
    matching: find.byType(Transform),
  ));
  final m = t.transform.storage;
  final u = m[0];
  return Offset(world.dx * u + m[12], world.dy * u + m[13]);
}

void main() {
  test('Görünüş önbelleği yönü ve seviyeyi ayırır, ayak noktası sabit kalır',
      () async {
    final layout = GardenLayout(0);
    final art =
        await GardenArt.load(layout, GardenTime.at(DateTime(2027, 7, 3, 11)));
    addTearDown(art.dispose);
    final bench = layout.itemsOfKind('bench').first;
    final side = bench.turned(3);
    expect(art.lookSprite(bench, 1), isNotNull);
    expect(await art.ensureLooks([(side, 1), (side, 5)]), isTrue);
    expect(await art.ensureLooks([(side, 5)]), isFalse);
    final img = art.lookSprite(side, 5)!;
    expect(img, isNot(same(art.lookSprite(side, 1))));
    final box = lookBox(side.kind, side.dir);
    expect((img.width, img.height), (box.w, box.h));
    final r = layout.itemRect(side);
    expect(Offset(r.left + box.ax, r.top + box.ay),
        Offset(bench.x.toDouble(), layout.worldY(bench.y).toDouble()));
  });

  test('Yön döngüsü ve engelli yönün atlanması', () {
    expect([for (var i = 0; i < 4; i++) nextFacing('bench', i)], [1, 2, 3, 0]);
    for (final kind in const ['lamp', 'oak', 'flowers', 'cropPlot']) {
      expect([for (var i = 0; i < 4; i++) nextFacing(kind, i)], [1, 2, 3, 0],
          reason: kind);
    }
    final v = _testVillage();
    const it = GardenItem('bench-1', 'bench', 140, 80);
    expect(nextFittingFacing(it, v, [it], winter: true)?.dir, 1);
    expect(
        nextFittingFacing(
                it, v, [it, const GardenItem('lamp-2', 'lamp', 140, 65)],
                winter: true)
            ?.dir,
        2);
    expect(
        nextFittingFacing(
            it, v, [it, const GardenItem('lamp-2', 'lamp', 140, 80)],
            winter: true),
        isNull);
  });
  test('Dönünce komşusuna hafifçe değen çit en az kayarak dikey durur', () {
    final v = _testVillage();
    const it = GardenItem('f', 'picketFence', 140, 80);
    // Yan çit 24 px yukarı uzanır; üstteki lamba 2 px'ine değer.
    const lamp = GardenItem('l', 'lamp', 140, 58);
    final turned = nextFittingFacing(it, v, [it, lamp], winter: true)!;
    expect(turned.dir, 1);
    final moved = (turned.x - it.x).abs() + (turned.y - it.y).abs();
    expect(moved, inInclusiveRange(1, 6));
    expect(rectsOverlap(turned.footprint, lamp.footprint), isFalse);
    // Yer varsa hiç kaymaz.
    final free = nextFittingFacing(it, v, [it], winter: true)!;
    expect((free.x, free.y, free.dir), (it.x, it.y, 1));
  });
  test('Çit sırası ve iki uç yönü korur', () {
    for (final kind in ['picketFence', 'hedge']) {
      final a = GardenItem('a', kind, 50, 60, dir: 3);
      final b = GardenItem('b', kind, 50, 84, dir: 1);
      final items = [b, a, GardenItem('c', kind, 50, 108)];
      expect(gardenRow(a, items), [a, b]);
      expect(gardenChainEnds(a, items).map((o) => (o.x, o.y, o.dir)),
          [(50, 108, 3), (50, 36, 3)]);
      final h = a.turned(2);
      final n = b.turned(0).moved(50 + h.spec.fw + 1, 60);
      expect(gardenRow(h, [h, n]), [h, n]);
    }
  });

  setUpAll(() async {
    for (final (family, asset) in [
      ('Alagard', 'assets/fonts/Alagard.ttf'),
      ('Inter', 'assets/fonts/Inter.ttf'),
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    }
  });

  group('GardenEditController ve geçerlilik kuralları', () {
    test('2 birimlik ızgaraya yuvarlar', () {
      expect(snapToGardenGrid(10.0), 10);
      expect(snapToGardenGrid(10.8), 10);
      expect(snapToGardenGrid(11.1), 12);
      expect(snapToGardenGrid(13.0), 14);
    });

    test('sınır, ev, gölet, diğer eşyalar ve yol kurallarını uygular', () {
      final v = _testVillage();
      final items = v.items;
      final bench = items[0]; // fw: 24, fh: 5, onPath: false
      final lamp = items[1]; // fw: 5, fh: 3, onPath: true
      final rock = items[2]; // fw: 12, fh: 5, onPath: false

      // Boş çimen alanı geçerlidir.
      expect(canPlaceGardenItem(bench, 50, 40, v, items), isTrue);

      // Kendi eski konumunun üstüne ufak kayma serbesttir (kendisiyle çakışmaz).
      expect(canPlaceGardenItem(bench, 62, 60, v, items), isTrue);

      // Kenar marjı (2 birim) dışına taşarsa geçersizdir.
      expect(canPlaceGardenItem(bench, 10, 40, v, items), isFalse);
      expect(canPlaceGardenItem(bench, 194, 40, v, items), isFalse);
      expect(canPlaceGardenItem(bench, 50, 4, v, items), isFalse);
      expect(canPlaceGardenItem(bench, 50, 199, v, items), isFalse);

      // Ev ayak izi (20..58, 0..4) ile çakışırsa geçersizdir.
      expect(canPlaceGardenItem(rock, 36, 6, v, items), isFalse);

      // Gölet (pondRect) ile çakışırsa geçersizdir.
      expect(canPlaceGardenItem(rock, 150, 150, v, items), isFalse);

      // Başka eşya ile çakışırsa geçersiz, kenardan değerse geçerlidir.
      // rock-1: x=140, fw=12 → [134, 146), y=60, fh=5 → [56, 61).
      // bench: fw=18 → x=125 → [116, 134) (rock ile değiyor ama çakışmıyor).
      expect(canPlaceGardenItem(bench, 125, 60, v, items), isTrue);
      // x=127 → [118, 136) (rock ile çakışır).
      expect(canPlaceGardenItem(bench, 127, 60, v, items), isFalse);

      // Kış değilken kardan adam görünmez ve engellemez.
      expect(
          canPlaceGardenItem(rock, 40, 180, v, items, winter: true), isFalse);
      expect(
          canPlaceGardenItem(rock, 40, 180, v, items, winter: false), isTrue);

      // Yol kuralı: dikey yol x=100, width=12 (x ∈ (94, 106)).
      // onPath == false olan bank yola konamaz.
      expect(canPlaceGardenItem(bench, 100, 40, v, items), isFalse);
      // Eğik yol (20,100)-(80,160), width=10: orta nokta (50,130) yasak.
      expect(canPlaceGardenItem(rock, 50, 130, v, items), isFalse);
      // onPath == true olan lamba yolun üstüne konabilir.
      expect(canPlaceGardenItem(lamp, 100, 120, v, items), isTrue);
    });

    test('çit sırası birlikte taşınır; bir parça çakışırsa hepsi geri döner',
        () {
      final v = _testVillage();
      final f1 = GardenItem('f1', 'picketFence', 30, 40);
      final f2 = GardenItem('f2', 'picketFence', 54, 40);
      final f3 = GardenItem('f3', 'picketFence', 78, 40);
      final items = [...v.items, f1, f2, f3];
      final edit = GardenEditController();
      expect(
          edit.startDrag(f2, const Offset(54, 38), v, items,
              followers: [f1, f3]),
          isTrue);
      expect(edit.isLifted('f1') && edit.isLifted('f3'), isTrue);
      // 10 birim yukarı: üç parça da boş çimende.
      edit.updateDrag(const Offset(54, 28), v, items);
      expect(edit.ghostValid, isTrue);
      expect(edit.ghostFootprints, hasLength(3));
      // Sağdaki parça yola (x=100) değecek kadar sağa: bütün sıra geçersiz.
      edit.updateDrag(const Offset(66, 38), v, items);
      expect(edit.ghostValid, isFalse);
      edit.updateDrag(const Offset(54, 28), v, items);
      final res = edit.endDrag()!;
      expect(res.valid && res.moved, isTrue);
      expect(res.followers.map((f) => f.uid), ['f1', 'f3']);
      expect((res.x - f2.x, res.y - f2.y), (0, -10));
      expect(edit.isLifted('f1'), isFalse);
    });

    test('sürükleme, geçerli bırakma ve geçersiz bırakmada geri kayma', () {
      final v = _testVillage();
      final items = v.items;
      final rock = items[2]; // (140, 60)
      final ctrl = GardenEditController();

      // Tutma farkı korunur: parmak (137, 56) → grabDx=+3, grabDy=+4.
      expect(
        ctrl.startDrag(rock, const Offset(137, 56), v, items),
        isTrue,
      );
      expect(ctrl.isDragging, isTrue);

      // Parmak (147.6, 76.2) → ham (150.6, 80.2) → 2'lik ızgarada (150, 80).
      ctrl.updateDrag(const Offset(147.6, 76.2), v, items);
      expect(ctrl.ghostX, 150);
      expect(ctrl.ghostY, 80);
      expect(ctrl.ghostValid, isTrue);

      final okRes = ctrl.endDrag()!;
      expect(okRes.valid, isTrue);
      expect(okRes.moved, isTrue);
      expect(okRes.x, 150);
      expect(okRes.y, 80);
      expect(ctrl.isDragging, isFalse);

      // Geçersiz bırakma: göletin üstü → 0.25 sn geri kayma.
      ctrl.startDrag(rock, const Offset(140, 60), v, items);
      ctrl.updateDrag(const Offset(150, 150), v, items);
      expect(ctrl.ghostValid, isFalse);
      final badRes = ctrl.endDrag()!;
      expect(badRes.valid, isFalse);
      expect(badRes.moved, isFalse);

      // Geri kayma ortasında eski ile yeni arasında olmalı.
      ctrl.update(0.12);
      final mid = ctrl.visualVillageFoot(rock);
      expect(mid.dx, inExclusiveRange(140.0, 150.0));
      expect(mid.dy, inExclusiveRange(60.0, 150.0));
      // 0.25 sn dolunca tam eski konuma döner.
      ctrl.update(0.20);
      expect(ctrl.visualVillageFoot(rock), const Offset(140, 60));
    });

    test('ekran kenarı otomatik kaydırma hızı 40 px içinde devreye girer', () {
      const size = Size(400, 800);
      expect(computeEdgeAutoScroll(const Offset(200, 400), size), Offset.zero);
      expect(computeEdgeAutoScroll(const Offset(10, 400), size).dx,
          greaterThan(0));
      expect(
          computeEdgeAutoScroll(const Offset(390, 400), size).dx, lessThan(0));
      expect(computeEdgeAutoScroll(const Offset(200, 10), size).dy,
          greaterThan(0));
      expect(
          computeEdgeAutoScroll(const Offset(200, 790), size).dy, lessThan(0));
    });
  });

  group('GardenScreen düzenleme modu widget testleri', () {
    Future<(GardenLayout, _FakeGardenSync)> pumpFullVillage(
        WidgetTester tester) async {
      final gifts = [
        for (final g in kGardenGifts)
          GardenGift(
            id: g.id,
            title: g.title,
            date: g.date,
            plant: g.plant,
            open: (_) async {},
          ),
      ];
      final layout = GardenLayout(gifts.length);
      tester.view.physicalSize = Size(layout.w * 2.0, layout.h * 2.0);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = FakeViewPadding.zero;
      addTearDown(tester.view.reset);

      final sync = _FakeGardenSync();
      await tester.pumpWidget(MaterialApp(
        home: GardenScreen(
          clock: () => DateTime(2027, 7, 3, 11),
          gifts: gifts,
          random: Random(5),
          sync: sync,
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 100));

      // Tüm köyü ekrana sığdır (uzaklaştır).
      final c = tester.getCenter(find.byType(GardenScreen));
      final a = await tester.startGesture(c - const Offset(200, 0), pointer: 1);
      final b = await tester.startGesture(c + const Offset(200, 0), pointer: 2);
      await tester.pump();
      for (var k = 1; k <= 12; k++) {
        await a.moveTo(c - Offset(200 - k * 15.0, 0));
        await b.moveTo(c + Offset(200 - k * 15.0, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      for (var k = 0; k < 20; k++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      return (layout, sync);
    }

    (GardenItem, Point<int>) findMovableAndValidTarget(GardenLayout layout) {
      // Kış değil (Temmuz); üstüne başka sprite binmeyen taşınabilir bir eşya seç.
      for (final it in layout.items.reversed) {
        if (!it.spec.movable || it.kind == 'snowman') continue;
        // Bu eşyanın merkezini örten daha önde bir eşya olmasın.
        final center = layout.itemRect(it).center;
        var covered = false;
        for (final other in layout.items) {
          if (other.uid == it.uid || other.kind == 'snowman') continue;
          if (other.y >= it.y && layout.itemRect(other).contains(center)) {
            covered = true;
            break;
          }
        }
        if (covered) continue;
        // Yakında geçerli, 2 birimlik ızgaraya oturan farklı bir nokta bul.
        for (var dy = -40; dy <= 40; dy += 4) {
          for (var dx = -40; dx <= 40; dx += 4) {
            if (dx == 0 && dy == 0) continue;
            final nx = snapToGardenGrid((it.x + dx).toDouble());
            final ny = snapToGardenGrid((it.y + dy).toDouble());
            if (nx == it.x && ny == it.y) continue;
            if (canPlaceGardenItem(it, nx, ny, layout.village, layout.items,
                winter: false)) {
              return (it, Point(nx, ny));
            }
          }
        }
      }
      throw StateError('Test için uygun taşınabilir eşya bulunamadı');
    }

    testWidgets('Yatay ekranda seviye ve yükseltme panelleri, grup önizlemesi',
        (tester) async {
      await pumpFullVillage(tester);
      tester.view.physicalSize = const Size(740, 360);
      await tester.pump();
      final hammer =
          find.byWidgetPredicate((w) => w is FarmUiIcon && w.id == 'hammer');
      final chip = find.byType(GardenLevelChip);
      final panel = find.byType(GardenUpgradesPanel);
      final sheet = find.byType(GardenLevelSheet);
      await tester.tap(hammer);
      await tester.pump();
      expect(panel, findsOneWidget);
      await tester.tap(chip);
      await tester.pump();
      expect(panel, findsNothing);
      expect(sheet, findsOneWidget);
      await tester.tap(hammer.first);
      await tester.pump();
      expect(sheet, findsNothing);
      final view = tester.widget<GardenUpgradesPanel>(panel);
      final fences = view.groups.firstWhere((g) => g.kind == 'picketFence');
      expect(fences.count, greaterThan(1));
      expect(view.thumbFor!(fences.first.uid), isNotNull);
      view.onUpgradeGroup!(fences.uids.take(2).toList());
      await tester.pump();
      expect(panel, findsNothing);
      final preview = tester
          .widget<GardenUpgradePreview>(find.byType(GardenUpgradePreview));
      expect((preview.kind, preview.count, preview.cost),
          ('picketFence', 2, 2 * fences.unitCost));
      expect(find.text('Onayla'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Alttaki kutucukların örttüğü eşya seçilince yukarı kayar',
        (tester) async {
      final (layout, _) = await pumpFullVillage(tester);
      const w = 390.0, h = 844.0;
      tester.view.physicalSize = const Size(w, h);
      await tester.pump();
      final it = layout.items
          .where((it) => it.spec.movable && it.y < layout.village.h - 60)
          .reduce((a, b) => a.y > b.y ? a : b);
      Offset at() => _worldToScreen(tester, layout.itemRect(it).center);
      // Bankı ekranın altına, düğmelerin arasına getir.
      await tester.dragFrom(
          Offset(w / 2, h / 2), Offset(w * .55, h - 70) - at());
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      final before = at();
      expect(before.dy, greaterThan(h - 104));
      await tester.tapAt(before);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(at().dy, lessThan(h - 104));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Bankın yönü aynı konumda yeni taşıma olarak kaydedilir',
        (tester) async {
      final (layout, sync) = await pumpFullVillage(tester);
      final it = layout.itemsOfKind('bench').firstWhere((it) =>
          nextFittingFacing(it, layout.village, layout.items, winter: false) !=
          null);
      final expected =
          nextFittingFacing(it, layout.village, layout.items, winter: false)!;
      await tester.tapAt(_worldToScreen(tester, layout.itemRect(it).center));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Döndür'));
      await tester.pump(const Duration(milliseconds: 200));
      final move = sync.saved.single;
      expect((move.uid, move.x, move.y, move.dir),
          (it.uid, it.x, it.y, expected.dir));
      await tester.tap(find.text('Döndür'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(sync.saved.last.at, greaterThan(move.at));
      expect(sync.saved.last.dir, isNot(move.dir));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'uzun basıp geçerli noktaya sürükleyip bırakınca save hizalanmış koordinatla çağrılır',
      (tester) async {
        final (layout, sync) = await pumpFullVillage(tester);
        expect(sync.startPollingCalls, 1);
        expect(sync.refreshCalls, 1);

        final (item, target) = findMovableAndValidTarget(layout);
        final grabWorld = layout.itemRect(item).center;
        final dxWorld = target.x - item.x;
        final dyWorld = target.y - item.y;
        final startScreen = _worldToScreen(tester, grabWorld);
        final endScreen = _worldToScreen(
          tester,
          grabWorld + Offset(dxWorld + 0.4, dyWorld - 0.3),
        );

        final g = await tester.startGesture(startScreen, pointer: 10);
        // 380 ms eşiğinin üstüne çık: eşya havalanır.
        await tester.pump(const Duration(milliseconds: 420));
        await g.moveTo(endScreen);
        await tester.pump(const Duration(milliseconds: 50));
        await g.up();
        await tester.pump(const Duration(milliseconds: 100));

        expect(sync.saved, hasLength(1));
        final saved = sync.saved.single;
        expect(saved.uid, item.uid);
        // Parmağın götürdüğü yere, varsa yakındaki komşunun hizasına oturur.
        expect(saved.x, closeTo(target.x, 8));
        expect(saved.y, closeTo(target.y, 8));
        expect(
            canPlaceGardenItem(
                item, saved.x, saved.y, layout.village, layout.items,
                winter: false),
            isTrue);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        expect(sync.stopPollingCalls, 1);
      },
    );

    testWidgets('geçersiz noktaya (gölet) bırakınca save çağrılmaz',
        (tester) async {
      final (layout, sync) = await pumpFullVillage(tester);
      final (item, _) = findMovableAndValidTarget(layout);

      final grabWorld = layout.itemRect(item).center;
      final pondWorld =
          Offset(layout.pond.x.toDouble(), layout.pond.y.toDouble());
      final delta = pondWorld -
          Offset(item.x.toDouble(), layout.worldY(item.y).toDouble());
      final startScreen = _worldToScreen(tester, grabWorld);
      final badScreen = _worldToScreen(tester, grabWorld + delta);

      final g = await tester.startGesture(startScreen, pointer: 11);
      await tester.pump(const Duration(milliseconds: 420));
      await g.moveTo(badScreen);
      await tester.pump(const Duration(milliseconds: 50));
      await g.up();
      await tester.pump(const Duration(milliseconds: 300));

      expect(sync.saved, isEmpty);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('başlık tabelasına uzun basınca sıfırlama onayı açılır',
        (tester) async {
      final (layout, sync) = await pumpFullVillage(tester);
      final titleScreen = _worldToScreen(tester, layout.title.center);

      final g = await tester.startGesture(titleScreen, pointer: 12);
      await tester.pump(const Duration(milliseconds: 420));
      await g.up();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Bahçe düzeni varsayılana dönsün mü? (İkiniz için de)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Sıfırla'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(sync.resetCalls, 1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('uzak oyuncudan gelen taşıma kayarak uygulanır',
        (tester) async {
      final (layout, sync) = await pumpFullVillage(tester);
      final (item, target) = findMovableAndValidTarget(layout);

      sync.pushRemote(GardenMove(item.uid, target.x, target.y, 99999));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  });
}
