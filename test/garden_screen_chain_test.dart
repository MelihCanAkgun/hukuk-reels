import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/garden/garden_edit.dart';
import 'package:hukuk_reels/features/garden/garden_farm_tools.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_select_bar.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';

class _Sync extends ChangeNotifier implements GardenSyncApi {
  _Sync(this.moves);
  @override
  final Map<String, GardenMove> moves;
  @override
  Listenable get changes => this;
  @override
  Future<bool> refresh() async => false;
  @override
  Future<void> save(GardenMove move) async => fail('Beklenmeyen taşıma');
  @override
  void startPolling() {}
  @override
  void stopPolling() {}
  @override
  Future<void> resetAll() async {}
}

const village = GardenVillage(
    w: 400,
    h: 400,
    cottageX: 20,
    titleX: 20,
    pond: Point(350, 350),
    pondRx: 10,
    pondRy: 10,
    paths: [],
    zones: [],
    items: []);

void main() {
  test('Koy ve sürükleme kayıt göndermez, yalnız geçerli onay bir kez gönderir',
      () async {
    final edit = GardenEditController();
    final saved = <GardenItem>[];
    final placement = GardenPlacement(edit, (it) async {
      saved.add(it);
      return true;
    });
    const plot = GardenItem('shop-probe', 'cropPlot', 100, 100);
    edit.startDrag(plot, const Offset(100, 100), village, []);
    edit.updateDrag(Offset.zero, village, []);
    expect(await placement.confirm(), isFalse);
    edit.updateDrag(const Offset(140, 130), village, []);
    expect(saved, isEmpty);
    final result = placement.confirm();
    expect(await placement.confirm(), isFalse);
    expect(await result, isTrue);
    expect((saved.single.x, saved.single.y), (140, 130));
    expect(edit.isDragging, isFalse);
  });

  test('Tarlalar dört yönde aralıksız birleşir', () {
    const plot = GardenItem('a', 'cropPlot', 100, 100, variant: 1);
    final ghosts = gardenChainCandidates(plot, [plot]);
    expect(ghosts.map((g) => (g.x, g.y)),
        [(128, 100), (72, 100), (100, 112), (100, 88)]);
    expect(ghosts.every((g) => g.variant == 1), isTrue);
  });

  test('Sürüklenen tarla komşusunun sırasına oturur', () {
    const a = GardenItem('a', 'cropPlot', 100, 100);
    const b = GardenItem('b', 'cropPlot', 200, 200);
    expect(snapToPlots(b, 132, 98, [a, b]), (128, 100));
    expect(snapToPlots(b, 102, 110, [a, b]), (100, 112));
    expect(snapToPlots(b, 140, 130, [a, b]), (140, 130));
    expect(snapToPlots(b, 100, 102, [a, b]), (100, 102));
  });

  test('Önizleme çantadaki seviyeyi taşır (etki halkası ve görünüş)', () {
    final placement =
        GardenPlacement(GardenEditController(), (_) async => true, level: 3);
    expect(placement.level, 3);
    expect(GardenPlacement(GardenEditController(), (_) async => true).level, 1);
  });

  test('Büyük yapılarda hayaletler ızgarada ve çarpışmasız', () {
    for (final kind in ['barn', 'chickenCoop', 'cropPlot', 'stoneOven']) {
      final anchor = GardenItem('a', kind, 200, 200);
      final ghosts = gardenChainCandidates(anchor, [anchor]);
      expect(ghosts, hasLength(4));
      for (final g in ghosts) {
        expect(g.x.isEven && g.y.isEven, isTrue, reason: '$kind $g');
        expect(canPlaceGardenItem(g, g.x, g.y, village, [anchor]), isTrue,
            reason: '$kind $g');
      }
      // Karşılıklı hayaletler de birbirine binmez (ızgara gibi dizilir).
      for (var i = 0; i < ghosts.length; i++) {
        for (var j = i + 1; j < ghosts.length; j++) {
          expect(
              rectsOverlap(ghosts[i].footprint, ghosts[j].footprint), isFalse);
        }
      }
    }
  });

  test('Zincir etiketleri yapıyı ve birbirini kapatmaz', () {
    final layout = GardenLayout(0);
    for (final MapEntry(key: kind, value: spec)
        in {...kGardenKinds, ...kWoodKinds}.entries) {
      if (!spec.movable || kind == 'picketFence' || kind == 'hedge') continue;
      final anchor = GardenItem('a', kind, 200, 200);
      final badges = [
        for (final g in gardenChainCandidates(anchor, [anchor]))
          layout.chainBadge(g, anchor)
      ];
      for (var i = 0; i < badges.length; i++) {
        expect(badges[i].overlaps(layout.itemRect(anchor)), isFalse,
            reason: '$kind etiket $i yapıyı kapatıyor');
        for (var j = i + 1; j < badges.length; j++) {
          expect(badges[i].overlaps(badges[j]), isFalse,
              reason: '$kind etiket $i ile $j');
        }
      }
    }
  });

  test('Arkası dönük çit sırası arkası dönük uzar', () {
    const back = GardenItem('b', 'picketFence', 160, 160, dir: 2);
    final ghosts = gardenChainCandidates(back, [back]);
    expect(ghosts.where((g) => g.dir.isEven).map((g) => g.dir), [2, 2]);
  });

  test('Üç yatay çitten her iki uçta yukarı ve aşağı üç bitişik çit', () {
    for (final kind in ['picketFence', 'hedge']) {
      for (final dx in [-1, 1]) {
        for (final dy in [-1, 1]) {
          final pieces = [GardenItem('0', kind, 160, 160)];
          for (var i = 1; i <= 5; i++) {
            final a = pieces.last;
            final candidates = gardenChainCandidates(a, pieces);
            expect(candidates, hasLength(4));
            final g = candidates.firstWhere((it) => i < 3
                ? it.dir == 0 && (it.x - a.x) * dx > 0
                : it.dir == 1 && (it.y - a.y) * dy > 0);
            expect(canPlaceGardenItem(g, g.x, g.y, village, pieces), isTrue);
            final r = a.footprint, b = g.footprint;
            if (i < 3) {
              expect(dx > 0 ? r.right : r.left, dx > 0 ? b.left : b.right);
            } else {
              expect(dy > 0 ? r.bottom : r.top, dy > 0 ? b.top : b.bottom);
              expect(dx > 0 ? r.right : r.left, dx > 0 ? b.right : b.left);
            }
            pieces.add(GardenItem('$i', kind, g.x, g.y, dir: g.dir));
          }
        }
      }
    }
  });

  testWidgets('Boş tarlaya ilk dokunuş tohum tepsisini açar, ikinci kapatır',
      (tester) async {
    // Geniş ekran: tarla yan düğmelerin altında kalmasın.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 600);
    addTearDown(tester.view.reset);
    final layout = GardenLayout(0);
    final x = layout.title.center.dx.round() - 73;
    final sync =
        _Sync({'shop-8': GardenMove('shop-8', x, 20, 1, kind: 'cropPlot')});
    await tester.pumpWidget(MaterialApp(
        home: GardenScreen(
            gifts: const [],
            random: Random(5),
            clock: () => DateTime(2027, 7, 3, 11),
            sync: sync)));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 100));
    final transform = tester.widget<Transform>(find.ancestor(
        of: find.byType(OverflowBox), matching: find.byType(Transform)));
    final pos = MatrixUtils.transformPoint(
        transform.transform, Offset(x.toDouble(), layout.ground + 17.0));
    await tester.tapAt(pos);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(GardenSelectBar), findsOneWidget);
    expect(find.byType(FarmTray), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    await tester.tapAt(pos);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(FarmTray), findsNothing);
    expect(find.byType(GardenSelectBar), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
