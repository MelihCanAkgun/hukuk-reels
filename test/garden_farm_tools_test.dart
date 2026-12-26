import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';
import 'package:hukuk_reels/features/farm/farm_state.dart';
import 'package:hukuk_reels/features/garden/garden_cat.dart';
import 'package:hukuk_reels/features/garden/garden_edit.dart';
import 'package:hukuk_reels/features/garden/garden_facing.dart';
import 'package:hukuk_reels/features/garden/garden_farm_life.dart';
import 'package:hukuk_reels/features/garden/garden_farm_tools.dart';
import 'package:hukuk_reels/features/garden/garden_items.dart';
import 'package:hukuk_reels/features/garden/garden_shop_kinds.dart';
import 'package:hukuk_reels/features/garden/garden_wood.dart';
import 'package:hukuk_reels/features/garden/garden_placement_pad.dart';
import 'package:hukuk_reels/features/garden/garden_screen.dart';
import 'package:hukuk_reels/features/garden/garden_select_bar.dart';
import 'package:hukuk_reels/features/garden/garden_growth.dart';
import 'package:hukuk_reels/features/garden/garden_obstacles.dart';
import 'package:hukuk_reels/features/garden/garden_sync.dart';
import 'package:hukuk_reels/features/garden/garden_world.dart';
import 'package:hukuk_reels/features/shop/wallet_store.dart';

class _Sync extends ChangeNotifier implements GardenSyncApi {
  _Sync(this.moves);
  @override
  final Map<String, GardenMove> moves;
  final saved = <GardenMove>[];
  @override
  Listenable get changes => this;
  @override
  Future<bool> refresh() async => false;
  @override
  Future<void> save(GardenMove move) async => saved.add(move);
  @override
  void startPolling() {}
  @override
  void stopPolling() {}
  @override
  Future<void> resetAll() async {}
}

/// Kesme isteğini de karşılayan eşitleme.
class _CutSync extends _Sync implements GardenSync {
  _CutSync(super.moves);
  final cuts = <String>[];
  Map<String, dynamic> reply = const {'connected': false};
  Completer<void>? hold;
  @override
  Map<String, PlantState> get plants => const {};
  @override
  Map<String, GardenShopPiece> get shopPieces => const {};
  @override
  List<GardenObstacle> get obstacles => const [];
  @override
  Set<String> get adopted => const {};
  @override
  Future<Map<String, dynamic>> cut(String uid) async {
    cuts.add(uid);
    await hold?.future;
    if (reply['error'] == null) {
      moves[uid] = GardenMove(uid, 0, 0, 2, kind: kGoneKind);
      notifyListeners();
    }
    return reply;
  }

  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// Sunucunun küçük taklidi: işler ve istek kayıtları.
class _Server implements FarmTransport {
  final jobs = <String, Map<String, dynamic>>{};
  final queues = <Map<String, dynamic>>[];
  final calls = <(String, Map<String, dynamic>)>[];
  Map<String, int> goods = {};
  int capacity = 90;
  String? fail;
  Completer<void>? hold;
  Map<String, dynamic> extra = {};

  static int get now => DateTime.now().millisecondsSinceEpoch;

  void crop(String uid, String recipe,
          {bool ready = false, bool wet = false}) =>
      jobs[uid] = {
        'uid': uid,
        'recipe': recipe,
        'started_at': now - 600000,
        'ready_at': ready ? now - 1000 : now + 600000,
        'watered': wet,
        'yield': 3,
      };

  Map<String, dynamic> get body => {
        'now': now,
        'goods': goods,
        'capacity': capacity,
        'jobs': jobs.values.toList(),
        'queues': queues,
        ...extra,
      };

  @override
  Future<Map<String, dynamic>> call(String action,
      [Map<String, dynamic>? data]) async {
    if (action == 'farmGet') return body;
    calls.add((action, data!));
    await hold?.future;
    if (fail != null) return {'error': fail};
    final gained = <String, int>{};
    final done = <String, dynamic>{};
    switch (action) {
      case 'farmPlant':
        for (final p in data['plots'] as List) {
          crop(p['uid'] as String, data['recipe'] as String);
        }
      case 'farmWater':
        for (final u in data['uids'] as List) {
          jobs[u]!['watered'] = true;
        }
      case 'farmHarvest':
        for (final u in data['uids'] as List) {
          void take(Map<String, dynamic> j) {
            final g = j['recipe'] as String, n = j['yield'] as int;
            gained[g] = (gained[g] ?? 0) + n;
            done[u as String] = {'good': g, 'qty': n};
          }

          if (jobs.remove(u) case final j?) take(j);
          queues.removeWhere((q) {
            if (q['uid'] != u || (q['ready_at'] as int) > now) return false;
            take(q);
            return true;
          });
        }
        for (final e in gained.entries) {
          goods[e.key] = (goods[e.key] ?? 0) + e.value;
        }
      case 'farmStart':
        final r = kFarmRecipeById[data['recipe']]!;
        for (final e in r.inputs.entries) {
          goods[e.key] = goods[e.key]! - e.value;
        }
        if (r.isMachine) {
          queues.add({
            'id': 100 + queues.length,
            'uid': data['uid'],
            'recipe': r.id,
            'started_at': now + queues.length * 600000,
            'ready_at': now + (queues.length + 1) * 600000,
            'yield': 1,
          });
        } else {
          crop(data['uid'] as String, r.id);
        }
    }
    return {...body, 'gained': gained, 'done': done};
  }
}

const _plots = ['shop-1', 'shop-2', 'shop-3', 'shop-4', 'shop-5', 'shop-6'];

class _Rig {
  _Rig(this.tester, this.server, this.sync, this.farm, this.layout);
  final WidgetTester tester;
  final _Server server;
  final _Sync sync;
  final FarmStore farm;
  final GardenLayout layout;

  Offset at(num x, num y) => tester
      .renderObject<RenderBox>(find.byKey(const ValueKey('garden-world')))
      .localToGlobal(Offset(x.toDouble(), layout.ground + y.toDouble()));

  /// i. tarlanın toprağının ortası.
  Offset plot(int i) => at(200 + (i % 3) * 28, 100 + (i ~/ 3) * 12 - 5);

  Future<void> settle([int n = 3]) async {
    for (var i = 0; i < n; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Matrix4 get camera => tester
      .widget<Transform>(find
          .ancestor(
              of: find.byType(OverflowBox), matching: find.byType(Transform))
          .first)
      .transform
      .clone();
}

Map<String, GardenMove> _moves(
    [Map<String, (String, int, int)> more = const {}]) {
  final base = GardenLayout(0);
  return {
    for (final it in base.items)
      if (it.x > 100 && it.x < 380 && it.y > 20 && it.y < 260)
        it.uid: GardenMove(it.uid, 0, 0, 1, kind: kGoneKind),
    for (final (i, u) in _plots.indexed)
      u: GardenMove(u, 200 + (i % 3) * 28, 100 + (i ~/ 3) * 12, 1,
          kind: 'cropPlot'),
    for (final e in more.entries)
      e.key: GardenMove(e.key, e.value.$2, e.value.$3, 1, kind: e.value.$1),
  };
}

GardenLayout _plotLayout() => GardenLayout(0).withMoves(_moves());

Future<_Rig> _pump(WidgetTester tester, _Server server,
    {Map<String, (String, int, int)> more = const {},
    Size size = const Size(375, 760),
    DateTime? clock,
    double scale = 1,
    _Sync Function(Map<String, GardenMove> moves)? makeSync,
    Offset look = const Offset(230, 106),
    EdgeInsets padding = EdgeInsets.zero}) async {
  // Kamera ayarlanırken tarlalar boş dursun, sürükleme hasat etmesin.
  final jobs = Map.of(server.jobs);
  server.jobs.clear();
  final moves = _moves(more);
  final sync = makeSync?.call(moves) ?? _Sync(moves);
  final farm = FarmStore.forTesting(transport: server);
  final wallet = WalletStore.instance;
  final gold = wallet.gold.value;
  wallet.noteServerGold({'gold': 100});
  addTearDown(() => wallet.noteServerGold({'gold': gold}));
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: TextScaler.linear(scale), padding: padding),
          child: child!),
      home: RepaintBoundary(
        child: GardenScreen(
            gifts: const [],
            random: Random(5),
            clock: () => clock ?? DateTime(2027, 7, 3, 11),
            sync: sync,
            farm: farm),
      )));
  final rig =
      _Rig(tester, server, sync, farm, GardenLayout(0).withMoves(moves));
  await rig.settle(5);
  // Tarlaları ekranın ortasına getir.
  for (var i = 0; i < 12; i++) {
    final d =
        tester.getCenter(find.byType(GardenScreen)) - rig.at(look.dx, look.dy);
    if (d.distance < 12) break;
    final step = d.distance > 150 ? d / d.distance * 150 : d;
    final g = await tester
        .startGesture(Offset(size.width / 2, size.height / 2) - step / 2);
    // Fırlatma olmasın diye son hareketten sonra beklenir.
    await g.moveBy(step / 2, timeStamp: const Duration(milliseconds: 100));
    await g.moveBy(step / 2, timeStamp: const Duration(milliseconds: 200));
    for (var k = 1; k < 5; k++) {
      await g.moveBy(Offset(k.isOdd ? .1 : -.1, 0),
          timeStamp: Duration(milliseconds: 200 + k * 100));
    }
    await g.up(timeStamp: const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 100));
  }
  server.jobs.addAll(jobs);
  await farm.refresh();
  await rig.settle(2);
  return rig;
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final rb = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first);
    final img = await rb.toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    await Directory('build/previews/ciftlik').create(recursive: true);
    await File('build/previews/ciftlik/$name.png')
        .writeAsBytes(png!.buffer.asUint8List());
    img.dispose();
  });
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 4));
}

void main() {
  test('Baloncuk eşyayı örtmez: üstte, altta, dar ekranda yanda', () {
    Offset at(Rect item, Size view) =>
        FarmTrayLayout(item, const EdgeInsets.fromLTRB(60, 50, 60, 66))
            .getPositionForChild(view, const Size(80, 80));
    const phone = Size(402, 700), low = Size(750, 292);
    expect(at(const Rect.fromLTWH(160, 300, 60, 60), phone),
        const Offset(150, 212));
    // Üstte yer yok, altta var.
    expect(at(const Rect.fromLTWH(160, 60, 60, 60), phone),
        const Offset(150, 128));
    // Yatay telefon: ne üstte ne altta yer var, sağına açılır…
    const tree = Rect.fromLTWH(300, 60, 60, 120);
    final side = at(tree, low);
    expect(side.dx, tree.right + 8);
    // …sağı yan sütuna dayanıyorsa soluna.
    const edge = Rect.fromLTWH(600, 60, 60, 120);
    expect(at(edge, low).dx, edge.left - 8 - 80);
  });

  test('Baloncuk harita küçüldükçe eşyadan yavaş küçülür', () {
    expect(trayScale(3, 3), 1);
    expect(trayScale(6, 3), 1); // yakınlaşınca büyümez
    final far = trayScale(1.2, 3);
    expect(far, inExclusiveRange(1.2 / 3, .8));
    expect(trayScale(.1, 3), .66); // parmakla dokunulabilir kalır
    // Küçülen baloncuk yine eşyanın ortasına, hemen üstüne oturur.
    const item = Rect.fromLTWH(160, 300, 60, 60);
    final at =
        const FarmTrayLayout(item, EdgeInsets.fromLTRB(60, 50, 60, 66), .5)
            .getPositionForChild(const Size(402, 700), const Size(80, 80));
    expect(at, const Offset(170, 252));
  });

  setUpAll(() async {
    for (final (family, asset) in [
      ('Alagard', 'assets/fonts/Alagard.ttf'),
      ('Inter', 'assets/fonts/Inter.ttf'),
      ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    ]) {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    }
  });

  group('FarmStroke', () {
    List<FarmTarget> row({int need = 1, int cost = 1}) => [
          for (var i = 0; i < 6; i++)
            FarmTarget('p$i', Rect.fromLTWH(i * 30.0, 0, 30, 14),
                need: need, cost: cost),
        ];

    test('Hızlı harekette aradaki tarlaları atlamaz, birini iki kez almaz', () {
      final k = FarmStroke(FarmTool.water, row());
      expect(k.moveTo(const Offset(5, 5)).map((t) => t.uid), ['p0']);
      expect(k.moveTo(const Offset(170, 5)), hasLength(5));
      expect(k.moveTo(const Offset(5, 5)), isEmpty);
      expect(k.picked, hasLength(6));
    });
    test('Bütçe bitince durur', () {
      final k = FarmStroke(FarmTool.seed, row(need: 3, cost: 3), budget: 7);
      k.moveTo(const Offset(5, 5));
      k.moveTo(const Offset(170, 5));
      expect(k.picked, ['p0', 'p1']);
      expect(k.short, isTrue);
    });
    test('Dokunuş tek yapı alır', () {
      final k = FarmStroke(FarmTool.sickle, row(), budget: 1);
      expect(k.take('p3')?.uid, 'p3');
      expect(k.take('p3'), isNull);
      expect(k.short, isFalse);
      expect(k.take('p4'), isNull);
      expect(k.short, isTrue);
    });
    test('En çok 40 yapı', () {
      final k = FarmStroke(FarmTool.water, [
        for (var i = 0; i < 50; i++)
          FarmTarget('p$i', Rect.fromLTWH(i * 4.0, 0, 4, 4)),
      ]);
      k.moveTo(const Offset(1, 1));
      k.moveTo(const Offset(199, 1));
      expect(k.picked, hasLength(kFarmBatchMax));
    });
  });

  test('Taşınabilen her tür dört yöne döner', () {
    final kinds = {
      ...kGardenKinds,
      ...kShopOnlyKinds,
      ...kWoodKinds,
      ...kObstacleGardenKinds,
    };
    for (final k in kinds.values.where((k) => k.movable)) {
      expect(facingCycle(k.id), [0, 1, 2, 3], reason: k.id);
    }
  });

  test('İşaretler: hazır adet, süren iş, boş atölye, aç hayvan', () {
    final l = GardenLayout(0, moves: {
      for (final (i, k) in ['stoneOven', 'dairy', 'cowShed', 'loom'].indexed)
        'shop-$i': GardenMove('shop-$i', 100 + i * 70, 200, 1, kind: k),
    });
    FarmBatch b(int id, String uid, String r, int from, int to) => FarmBatch(
        id: id,
        uid: uid,
        recipe: r,
        startedAt: from,
        readyAt: to,
        yieldCount: 1);
    final st = FarmState(loaded: true, queues: {
      'shop-0': [
        b(1, 'shop-0', 'bread', 0, 10),
        b(2, 'shop-0', 'carrotCake', 10, 20),
        b(3, 'shop-0', 'bread', 20, 200)
      ],
      'shop-1': [b(4, 'shop-1', 'butter', 0, 100)],
    });
    final marks = {
      for (final m in farmMarks(l, st, 50))
        if (m.item.uid.startsWith('shop-')) m.item.uid: m
    };
    expect((marks['shop-0']!.ready, marks['shop-0']!.count), ('bread', 2));
    expect(marks['shop-1']!.work, (0, 100));
    expect(marks['shop-2']!.idle, 'feed');
    expect(marks['shop-3']!.idle, 'zz');
  });

  testWidgets('Tohum tepsisinden sürükleyince tek istekle ekilir',
      (tester) async {
    final rig = await _pump(tester, _Server());
    await tester.tapAt(rig.plot(0));
    await rig.settle();
    expect(find.byType(FarmTray), findsOneWidget);
    expect(find.text('Sv 2'), findsOneWidget);
    expect(find.text('Sv 3'), findsNothing);
    await _shot(tester, 'tohum_tepsisi');
    final cam = rig.camera;
    final seed = find.bySemanticsLabel(RegExp('^Buğday ek'));
    final g = await tester.startGesture(tester.getCenter(seed));
    await g.moveTo(rig.plot(0));
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveTo(rig.plot(2));
    await tester.pump(const Duration(milliseconds: 16));
    await _shot(tester, 'ekim_surukleme');
    expect(rig.server.calls, isEmpty);
    await g.up();
    await tester.pump();
    expect(rig.camera, cam);
    await rig.settle();
    expect(rig.server.calls, hasLength(1));
    final (action, data) = rig.server.calls.single;
    expect(action, 'farmPlant');
    expect(data['recipe'], 'wheat');
    expect([for (final p in data['plots'] as List) p['uid']],
        ['shop-1', 'shop-2', 'shop-3']);
    expect(find.byType(FarmTray), findsNothing);
    expect(rig.farm.state.value.jobs, hasLength(3));
    await _close(tester);
  });

  testWidgets('Tohuma dokunmak yalnız seçili tarlayı eker, hata geri alır',
      (tester) async {
    final rig = await _pump(tester, _Server()..fail = 'Altın yetmiyor');
    await tester.tapAt(rig.plot(4));
    await rig.settle(2);
    await tester.tap(find.bySemanticsLabel(RegExp('^Havuç ek')));
    await rig.settle(2);
    expect(
        (rig.server.calls.single.$2['plots'] as List).single['uid'], 'shop-5');
    expect(find.text('Altın yetmiyor'), findsOneWidget);
    // Hayalet kalktı: tarla yeniden seçilip ekilebilir.
    rig.server.fail = null;
    await tester.tapAt(rig.plot(4));
    await rig.settle(2);
    expect(find.byType(FarmTray), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Olgun tarlada dokunuş tek, sürükleme hepsini hasat eder',
      (tester) async {
    final server = _Server();
    for (final u in _plots) {
      server.crop(u, 'wheat', ready: true);
    }
    final rig = await _pump(tester, server);
    await _shot(tester, 'olgun_tarla');
    await tester.tapAt(rig.plot(0));
    await rig.settle();
    expect(server.calls.single.$2['uids'], ['shop-1']);
    expect(find.byType(GardenSelectBar), findsNothing);
    final cam = rig.camera;
    server.hold = Completer();
    final g = await tester.startGesture(rig.plot(1));
    await g.moveTo(rig.plot(2));
    await g.moveTo(rig.plot(5));
    await tester.pump(const Duration(milliseconds: 100));
    await _shot(tester, 'hasat_surukleme');
    await g.moveTo(rig.plot(3));
    await g.up();
    await tester.pump(const Duration(milliseconds: 100));
    expect(rig.camera, cam);
    expect(server.calls, hasLength(2));
    expect(server.calls.last.$2['uids'],
        ['shop-2', 'shop-3', 'shop-6', 'shop-5', 'shop-4']);
    server.hold!.complete();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('+15 Buğday'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Ambar dolunca kalanlar tarlada kalır', (tester) async {
    final server = _Server()
      ..capacity = 10
      ..goods = {'egg': 3};
    for (final u in _plots) {
      server.crop(u, 'wheat', ready: true);
    }
    final rig = await _pump(tester, server);
    final g = await tester.startGesture(rig.plot(0));
    await g.moveTo(rig.plot(2));
    await g.up();
    await rig.settle(2);
    expect(server.calls.single.$2['uids'], ['shop-1', 'shop-2']);
    expect(find.text('+6 Buğday · Ambar dolu'), findsOneWidget);
    expect(rig.farm.state.value.jobs, hasLength(4));
    await _close(tester);
  });

  testWidgets('Susuz tarlalar sürükleyince sulanır, boş zemin kaydırır',
      (tester) async {
    final server = _Server();
    for (final (i, u) in _plots.indexed) {
      server.crop(u, 'carrot', wet: i == 1);
    }
    final rig = await _pump(tester, server);
    await tester.tapAt(rig.plot(0));
    await rig.settle(2);
    expect(find.bySemanticsLabel('Sula'), findsOneWidget);
    await _shot(tester, 'sulama_tepsisi');
    final g = await tester.startGesture(rig.plot(0));
    await g.moveTo(rig.plot(2));
    await g.up();
    await rig.settle(2);
    expect(server.calls.single.$1, 'farmWater');
    expect(server.calls.single.$2['uids'], ['shop-1', 'shop-3']);
    // Sulanmış tarladan ya da çimenden başlayan sürükleme kamerayı kaydırır.
    final cam = rig.camera;
    await tester.dragFrom(rig.plot(0), const Offset(-60, 0));
    await tester.pump();
    expect(rig.camera, isNot(cam));
    expect(server.calls, hasLength(1));
    await _close(tester);
  });

  testWidgets('İstek sürerken art arda dokunuşlar sıraya girer',
      (tester) async {
    final server = _Server();
    for (final u in _plots) {
      server.crop(u, 'wheat', ready: true);
    }
    final rig = await _pump(tester, server);
    server.hold = Completer<void>();
    for (final i in [0, 1, 2]) {
      await tester.tapAt(rig.plot(i));
      await tester.pump(const Duration(milliseconds: 320));
    }
    expect(server.calls, hasLength(1));
    server.hold!.complete();
    server.hold = null;
    await rig.settle(3);
    expect(server.calls, hasLength(3));
    expect(server.jobs.keys, unorderedEquals(['shop-4', 'shop-5', 'shop-6']));
    await _close(tester);
  });

  testWidgets('Ahırın saydam köşesi arkasındaki tarlayı kapatmaz',
      (tester) async {
    final server = _Server();
    final rig = await _pump(tester, server, more: const {
      'shop-40': ('cropPlot', 262, 146),
      'shop-41': ('cowShed', 250, 190),
    });
    // Çatının sağındaki boşluk: kutu ahırın, görünen tarla.
    await tester.tapAt(rig.at(262, 143));
    await rig.settle(2);
    expect(find.byType(FarmTray), findsOneWidget);
    // Çatının kendisi yine ahırdır: baloncukta tohum değil yem durur.
    await tester.tapAt(rig.at(238, 158));
    await rig.settle(2);
    expect(find.bySemanticsLabel(RegExp('^Buğday ek')), findsNothing);
    expect(find.text('Yem ver'), findsOneWidget);
    expect(find.text('Ahır'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Tohum tutulurken ikinci parmak başka tarla ekmez',
      (tester) async {
    final server = _Server();
    final rig = await _pump(tester, server);
    await tester.tapAt(rig.plot(0));
    await rig.settle(2);
    final seed = find.bySemanticsLabel(RegExp('^Buğday ek'));
    final a = await tester.startGesture(tester.getCenter(seed), pointer: 7);
    final b = await tester.startGesture(rig.plot(5), pointer: 8);
    await a.moveTo(rig.plot(0));
    await tester.pump();
    await b.moveBy(const Offset(1, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await rig.settle(3);
    final (_, data) = server.calls.single;
    expect([for (final p in data['plots'] as List) p['uid']], ['shop-1']);
    await _close(tester);
  });

  testWidgets('Basılı tutmak olgun tarlayı da taşır', (tester) async {
    final server = _Server()..crop('shop-5', 'wheat', ready: true);
    final rig = await _pump(tester, server);
    final g = await tester.startGesture(rig.plot(4));
    await tester.pump(const Duration(milliseconds: 450));
    await g.moveBy(rig.at(268, 141) - rig.at(228, 112));
    await tester.pump(const Duration(milliseconds: 50));
    await g.up();
    await tester.pump(const Duration(milliseconds: 100));
    expect(server.calls, isEmpty);
    expect(rig.sync.saved.map((m) => m.uid), contains('shop-5'));
    await _close(tester);
  });

  testWidgets('İki parmak araçla başlamaz', (tester) async {
    final server = _Server()..crop('shop-5', 'wheat', ready: true);
    final rig = await _pump(tester, server);
    final a = await tester.startGesture(rig.plot(4));
    final b = await tester.startGesture(rig.plot(4) + const Offset(60, 60),
        pointer: 9);
    await a.moveBy(const Offset(-50, -50));
    await b.moveBy(const Offset(50, 50));
    await tester.pump();
    await a.up();
    await b.up();
    await rig.settle(2);
    expect(server.calls, isEmpty);
    await _close(tester);
  });

  testWidgets('Atölye, hayvan ve meyve', (tester) async {
    final server = _Server()..goods = {'feed': 1};
    server.queues.addAll([
      for (final (i, r) in ['bread', 'carrotCake', 'bread'].indexed)
        {
          'id': i,
          'uid': 'shop-20',
          'recipe': r,
          'started_at': _Server.now - 1000 * (30 - i),
          'ready_at': i < 2 ? _Server.now - 500 : _Server.now + 600000,
          'yield': 1,
        }
    ]);
    final rig = await _pump(tester, server, more: const {
      'shop-20': ('stoneOven', 170, 170),
      'shop-21': ('chickenCoop', 225, 170),
      'shop-22': ('appleTree', 275, 170),
      'shop-23': ('dairy', 200, 70),
      'shop-24': ('cowShed', 260, 75),
      'shop-25': ('berryBush', 160, 80),
    });
    // Meyve ağaçları kendiliğinden başladı.
    expect(
        [for (final c in server.calls) c.$2['recipe']], ['apple', 'raspberry']);
    await _shot(tester, 'atolyeler');
    server.calls.clear();
    // Hazır atölyeye dokunuş hazırları toplar.
    await tester.tapAt(rig.at(170, 160));
    await rig.settle(2);
    expect(server.calls.single.$2['uids'], ['shop-20']);
    // Baloncuk açık kalır; büyük sayfa yalnız "Ayrıntı"dan açılır.
    expect(find.byType(FarmTray), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    await _shot(tester, 'baloncuk_firin');
    await tester.tap(find.text('Ayrıntı'));
    await rig.settle(2);
    expect(find.textContaining('Taş fırın · Sv'), findsOneWidget);
    Navigator.of(tester.element(find.textContaining('Taş fırın · Sv'))).pop();
    await rig.settle(2);
    expect(find.byType(FarmTray), findsOneWidget);
    // İkinci dokunuş baloncuğu kapatır.
    await tester.tapAt(rig.at(170, 160));
    await rig.settle(2);
    expect(find.byType(FarmTray), findsNothing);
    // Tek tarifli hayvan: kart açılmadan yem.
    server.calls.clear();
    await tester.tapAt(rig.at(225, 160));
    await rig.settle(2);
    expect(find.byType(BottomSheet), findsNothing);
    await _shot(tester, 'baloncuk_kumes');
    await tester.tap(find.text('Yem ver'));
    await rig.settle(2);
    expect(server.calls.single.$2['recipe'], 'egg');
    // Ahır iki yem ister.
    await tester.tapAt(rig.at(260, 45));
    await rig.settle(2);
    await tester.tap(find.text('Yem ver'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Yem yetmiyor: '), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Baloncukta art arda üretim, kuyruk dolunca durur',
      (tester) async {
    final server = _Server()..goods = {'wheat': 20};
    final rig = await _pump(tester, server, more: const {
      'shop-20': ('windmill', 230, 175),
    });
    await tester.tapAt(rig.at(230, 165));
    await rig.settle(2);
    final flour = find.bySemanticsLabel(RegExp('^Un yap'));
    server.hold = Completer();
    await tester.tap(flour);
    await tester.pump();
    await tester.tap(flour);
    await tester.pump();
    // Yanıt gelmeden kuyruk dolu görünür; üçüncü dokunuş istek göndermez.
    await tester.tap(flour);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Kuyruk dolu'), findsOneWidget);
    server.hold!.complete();
    server.hold = null;
    await rig.settle(3);
    expect([for (final c in server.calls) c.$1], ['farmStart', 'farmStart']);
    expect(server.goods['wheat'], 14);
    expect(find.text('Bitir'), findsOneWidget);
    await _shot(tester, 'baloncuk_degirmen');
    await _close(tester);
  });

  testWidgets('Bir kutucukla bütün hayvanlara yem', (tester) async {
    final server = _Server()..goods = {'feed': 6};
    final rig = await _pump(tester, server, more: const {
      'shop-21': ('chickenCoop', 225, 170),
      'shop-24': ('cowShed', 260, 75),
    });
    await tester.tapAt(rig.at(225, 160));
    await rig.settle(2);
    await _shot(tester, 'baloncuk_hepsine');
    await tester.tap(find.text('Hepsine'));
    await rig.settle(3);
    expect({for (final c in server.calls) c.$2['uid']}, {'shop-21', 'shop-24'});
    expect(server.goods['feed'], 3);
    expect(find.byType(FarmTray), findsNothing);
    await _close(tester);
  });

  testWidgets('Bitir iki dokunuş ister', (tester) async {
    final server = _Server()..crop('shop-30', 'milk');
    final rig = await _pump(tester, server,
        more: const {'shop-30': ('cowShed', 228, 180)});
    await tester.tapAt(rig.at(228, 170));
    await rig.settle(2);
    await tester.tap(find.text('Bitir'));
    await tester.pump();
    expect(server.calls, isEmpty);
    await tester.tap(find.text('Onayla'));
    await rig.settle(2);
    expect(server.calls.single.$1, 'farmRush');
    await _close(tester);
  });

  testWidgets('Taş temizlenir, ağaç kesilir; hata eşyayı geri getirir',
      (tester) async {
    final server = _Server();
    late final _CutSync sync;
    final rig = await _pump(tester, server,
        makeSync: (m) => sync = _CutSync(m),
        more: const {
          'plaza-rock': ('rock', 200, 170),
          'yard-oak': ('oak', 262, 175),
        });
    sync.reply = {'error': 'Yeterli altın yok.'};
    await tester.tapAt(rig.at(200, 167));
    await rig.settle(4);
    await _shot(tester, 'baloncuk_tas');
    await tester.tap(find.text('Temizle'));
    await rig.settle(2);
    expect(find.text('Yeterli altın yok.'), findsOneWidget);
    expect(find.byType(FarmTray), findsNothing);
    sync.reply = {
      'gold': 100,
      'spent': 0,
      'xp': 3,
      'wood': 9,
      'kind': 'oak',
      'sapling': null
    };
    await tester.tapAt(rig.at(262, 150));
    await rig.settle(4);
    await _shot(tester, 'baloncuk_mese');
    await tester.tap(find.text('Kes'));
    await rig.settle(2);
    expect(sync.cuts, ['plaza-rock', 'yard-oak']);
    expect(find.textContaining('+9 Odun · +3 aşk puanı'), findsOneWidget);
    await _shot(tester, 'agac_kesildi');
    await rig.settle(8);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('Kesilirken eşya yeniden seçilmez ve taşınmaz', (tester) async {
    late final _CutSync sync;
    final rig = await _pump(tester, _Server(),
        makeSync: (m) => sync = _CutSync(m),
        more: const {'yard-oak': ('oak', 262, 175)});
    sync.hold = Completer<void>();
    sync.reply = {'error': 'Yeterli altın yok.'};
    await tester.tapAt(rig.at(262, 150));
    await rig.settle(4);
    await tester.tap(find.text('Kes'));
    // Ağaç devrildi, sunucu hâlâ yanıtlamadı: bahçede görünmüyor.
    await rig.settle(12);
    await tester.tapAt(rig.at(262, 150));
    await rig.settle(1);
    expect(find.byType(GardenSelectBar), findsNothing);
    final g = await tester.startGesture(rig.at(262, 150));
    await tester.pump(const Duration(milliseconds: 450));
    await g.moveBy(const Offset(0, 60));
    await tester.pump(const Duration(milliseconds: 50));
    await g.up();
    await rig.settle(1);
    expect(sync.saved, isEmpty);
    // Sunucu geri çevirince eşya döner ve yeniden seçilebilir.
    sync.hold!.complete();
    await rig.settle(2);
    await tester.tapAt(rig.at(262, 150));
    await rig.settle(1);
    expect(find.byType(GardenSelectBar), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Seçili eşyaya yeniden dokununca arayüz kapanır, çarpı yoktur',
      (tester) async {
    final rig = await _pump(tester, _Server(), more: const {
      'shop-60': ('barrow', 230, 170),
    });
    final at = rig.at(230, 166);
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(at);
      await rig.settle(3);
      expect(find.byType(GardenSelectBar), findsOneWidget);
      expect(find.bySemanticsLabel('Seçimi kapat'), findsNothing);
      await tester.tapAt(at);
      await rig.settle(3);
      expect(find.byType(GardenSelectBar), findsNothing);
    }
    // Boş yere dokunmak da kapatır.
    await tester.tapAt(at);
    await rig.settle(3);
    await tester.tapAt(rig.at(200, 130));
    await rig.settle(3);
    expect(find.byType(GardenSelectBar), findsNothing);
    await _close(tester);
  });

  testWidgets('Uzun basıp taşıdıktan sonra kamera kendiliğinden kaymaz',
      (tester) async {
    final rig = await _pump(tester, _Server(), more: const {
      'shop-60': ('well', 230, 200),
    });
    final from = rig.at(230, 195);
    expect(from.dy, inInclusiveRange(600, 700));
    final g = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 450));
    await g.moveTo(rig.at(290, 170));
    await tester.pump(const Duration(milliseconds: 50));
    final before = rig.camera;
    await g.up();
    await rig.settle(3);
    expect(rig.sync.saved, hasLength(1));
    expect(rig.camera, before);
    await _close(tester);
  });

  testWidgets('Ortağın kaldırdığı eşya elden düşünce geri gelmez',
      (tester) async {
    final rig = await _pump(tester, _Server(), more: const {
      'shop-60': ('well', 230, 160),
    });
    final g = await tester.startGesture(rig.at(230, 155));
    await tester.pump(const Duration(milliseconds: 450));
    await g.moveTo(rig.at(290, 175));
    await tester.pump(const Duration(milliseconds: 50));
    rig.sync.moves.remove('shop-60');
    rig.sync.notifyListeners();
    await tester.pump(const Duration(milliseconds: 50));
    await g.moveTo(rig.at(292, 175));
    await tester.pump(const Duration(milliseconds: 50));
    await g.up();
    await rig.settle(1);
    expect(rig.sync.saved, isEmpty);
    expect(find.byType(GardenSelectBar), findsNothing);
    await _close(tester);
  });

  testWidgets('Sürüklerken ortağın doldurduğu yere bırakılmaz', (tester) async {
    final rig = await _pump(tester, _Server(), more: const {
      'shop-60': ('well', 230, 160),
    });
    final g = await tester.startGesture(rig.at(230, 155));
    await tester.pump(const Duration(milliseconds: 450));
    await g.moveTo(rig.at(260, 175));
    await tester.pump(const Duration(milliseconds: 50));
    rig.sync.moves['shop-61'] =
        const GardenMove('shop-61', 260, 176, 1, kind: 'well');
    rig.sync.notifyListeners();
    await tester.pump(const Duration(milliseconds: 50));
    await g.up();
    await rig.settle(1);
    expect(rig.sync.saved, isEmpty);
    await _close(tester);
  });

  testWidgets('Görünmeyen çit zinciri tarlada sürüklemeyi engellemez',
      (tester) async {
    final server = _Server();
    for (final u in _plots) {
      server.crop(u, 'wheat');
    }
    final wallet = WalletStore.instance;
    await wallet.noteCut('yok', {
      'sapling': {
        'id': 990,
        'kind': 'picketFence',
        'variant': 0,
        'price': 5,
        'bought_by': 1,
        'at': 1,
      }
    });
    expect(wallet.inventory.value.where((i) => i.id == 990), hasLength(1));
    addTearDown(() => wallet.noteCut('yok', const {}));
    final rig = await _pump(tester, server, more: const {
      'shop-60': ('picketFence', 230, 170),
    });
    // Döndürünce çantadaki çitlerle zincir başlar; ortak çiti kaldırır.
    await tester.tapAt(rig.at(230, 165));
    await rig.settle(4);
    await tester.tap(find.text('Döndür'));
    await rig.settle(1);
    expect(rig.sync.saved, hasLength(1));
    rig.sync.moves.remove('shop-60');
    rig.sync.notifyListeners();
    await rig.settle(1);
    final g = await tester.startGesture(rig.plot(0));
    await g.moveTo(rig.plot(1));
    await tester.pump(const Duration(milliseconds: 30));
    await g.moveTo(rig.plot(2));
    await g.up();
    await rig.settle(2);
    expect(server.calls.map((c) => c.$1), contains('farmWater'));
    await _close(tester);
  });

  testWidgets('Seçili sıradan ortağın kaldırdığı parça sayılmaz',
      (tester) async {
    final rig = await _pump(tester, _Server(), more: const {
      'shop-60': ('picketFence', 200, 170),
      'shop-61': ('picketFence', 224, 170),
      'shop-62': ('picketFence', 248, 170),
    });
    await tester.tapAt(rig.at(200, 165));
    await rig.settle(1);
    await tester.tap(find.textContaining('parça'));
    await rig.settle(1);
    expect(find.text('3 parça'), findsOneWidget);
    rig.sync.moves.remove('shop-62');
    rig.sync.notifyListeners();
    await rig.settle(1);
    expect(find.text('2 parça'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Köy eşyası çantaya alınıp yenilenince seçili kalır',
      (tester) async {
    final rig = await _pump(tester, _Server(), more: const {
      'plaza-bench': ('bench', 230, 160),
    });
    await tester.tapAt(rig.at(230, 155));
    await rig.settle(1);
    expect(find.byType(GardenSelectBar), findsOneWidget);
    // Yükseltmenin ilk adımı: aynı yerde yeni kimlikli kopya.
    rig.sync.moves
      ..['plaza-bench'] =
          const GardenMove('plaza-bench', 0, 0, 2, kind: kGoneKind)
      ..['shop-60'] = const GardenMove('shop-60', 230, 160, 2, kind: 'bench');
    rig.sync.notifyListeners();
    await rig.settle(1);
    expect(find.byType(GardenSelectBar), findsOneWidget);
    await _close(tester);
  });

  testWidgets('Yakınlaşma otururken ekran dönerse bahçe ekranı doldurur',
      (tester) async {
    final rig = await _pump(tester, _Server());
    final a = await tester.startGesture(const Offset(60, 380), pointer: 11);
    final b = await tester.startGesture(const Offset(320, 380), pointer: 12);
    for (var i = 0; i < 12; i++) {
      await a.moveBy(const Offset(10, 0));
      await b.moveBy(const Offset(-10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await tester.pump(const Duration(milliseconds: 16));
    tester.view.physicalSize = const Size(1700, 700);
    await rig.settle(2);
    final u = rig.camera.storage[0];
    expect(u * rig.layout.w, greaterThanOrEqualTo(1700 - .01));
    await _close(tester);
  });

  testWidgets('Kedinin üstüne konan eşya kediyi kenara zıplatır',
      (tester) async {
    final rig = await _pump(tester, _Server());
    final cat = (tester.state(find.byType(GardenScreen)) as dynamic).debugCat
        as GardenCat;
    final x = cat.x.round(), y = cat.y.round() - rig.layout.ground;
    rig.sync.moves['shop-60'] = GardenMove('shop-60', x, y, 1, kind: 'well');
    rig.sync.notifyListeners();
    await rig.settle(3);
    final fp = GardenItem('shop-60', 'well', x, y).footprint;
    expect(
        fp.containsPoint(
            Point(cat.x.round(), cat.y.round() - rig.layout.ground)),
        isFalse);
    await _close(tester);
  });

  testWidgets('Ziyaretçiye dokununca kartı açılır, teslimat hata vermez',
      (tester) async {
    final server = _Server();
    // Ziyaretçinin bekleyeceği yeri canlılar katmanının kendisi söyler.
    final probe = GardenFarmLife(Random(1), (_, __, ___, ____) {})
      ..update(.016, _plotLayout(), const FarmState(), _Server.now);
    final spot =
        probe.visitorSpots.first - Offset(0, GardenLayout(0).ground.toDouble());
    probe.dispose();
    server.extra = {
      'visitors': [
        {
          'slot': 0,
          'who': 'hakim',
          'good': 'egg',
          'qty': 2,
          'gold': 9,
          'charm': 1,
          'at': _Server.now - 60000,
          'until': _Server.now + 9000000,
        }
      ],
      'balloon': {
        'trip': 1,
        'here': true,
        'at': _Server.now - 60000,
        'until': _Server.now + 9000000,
        'crates': [],
      },
      'stats': {'order': 1},
    };
    final rig = await _pump(tester, server, look: spot);
    server.extra = {
      ...server.extra,
      'stats': {'order': 2},
    };
    await rig.farm.refresh();
    await rig.settle(6);
    await _shot(tester, 'ziyaretci');
    // Kart uygulamanın ortak deposunu okur.
    final shared = FarmStore.instance.state.value;
    addTearDown(() => FarmStore.instance.debugSet(shared));
    FarmStore.instance.debugSet(rig.farm.state.value);
    await tester.tapAt(rig.at(spot.dx, spot.dy - 8));
    await rig.settle(3);
    expect(find.textContaining('Hâkim Selma'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('Ağıldaki hayvana dokunuş yapının işini yapar', (tester) async {
    final server = _Server()..crop('shop-30', 'milk', ready: true);
    final rig = await _pump(tester, server,
        more: const {'shop-30': ('cowShed', 228, 180)});
    await tester.tapAt(rig.at(228, 170));
    await rig.settle(2);
    expect(server.calls.single.$1, 'farmHarvest');
    expect(server.calls.single.$2['uids'], ['shop-30']);
    // Süt toplanınca baloncuk yeni yem için açık kalır.
    expect(find.text('Yem ver'), findsOneWidget);
    await _close(tester);
  });

  // 36 tarla, hayvanlar, atölyeler, ziyaretçi ve balon tek karede.
  for (final (name, at) in [
    ('ilkbahar', DateTime(2027, 4, 12, 11)),
    ('yaz', DateTime(2027, 7, 3, 11)),
    ('sonbahar', DateTime(2027, 10, 20, 11)),
    ('kis_gece', DateTime(2027, 1, 20, 22)),
  ]) {
    testWidgets('Dolu çiftlik $name', (tester) async {
      debugGardenCull = false;
      addTearDown(() => debugGardenCull = true);
      final server = _Server()
        ..extra = {
          'visitors': [
            for (var i = 0; i < 3; i++)
              {
                'slot': i,
                'who': kVisitors[i].id,
                'good': 'egg',
                'qty': 2,
                'gold': 9,
                'charm': 1,
                'at': _Server.now - 6000000,
                'until': _Server.now + 9000000,
              }
          ],
          'balloon': {
            'trip': 1,
            'here': true,
            'at': _Server.now - 6000000,
            'until': _Server.now + 9000000,
            'crates': [],
          },
        };
      final crops = recipesOf(kCropPlot);
      final more = <String, (String, int, int)>{
        for (var i = 0; i < 30; i++)
          'shop-${100 + i}': (
            'cropPlot',
            200 + (i % 6) * 28,
            124 + (i ~/ 6) * 12
          ),
        'shop-50': ('cowShed', 150, 110),
        'shop-51': ('sheepPen', 150, 160),
        'shop-52': ('chickenCoop', 330, 90),
        'shop-53': ('stoneOven', 300, 100),
        'shop-54': ('windmill', 370, 110),
        'shop-55': ('feedMill', 140, 215),
        'shop-56': ('dairy', 185, 215),
        'shop-57': ('jamPot', 225, 215),
        'shop-58': ('loom', 262, 215),
        'shop-59': ('appleTree', 300, 215),
        'shop-60': ('berryBush', 335, 215),
        'shop-61': ('barn', 385, 170),
      };
      for (var i = 0; i < 30; i++) {
        server.crop('shop-${100 + i}', crops[i ~/ 6].id, ready: i % 6 > 1);
      }
      for (final (i, r) in [
        'bread',
        'flour',
        'feed',
        'cheese',
        'appleJam',
        'scarf'
      ].indexed) {
        server.queues.add({
          'id': i,
          'uid': 'shop-${[53, 54, 55, 56, 57, 58][i]}',
          'recipe': r,
          'started_at': _Server.now - 100000,
          'ready_at': _Server.now + (i == 2 ? -10 : 100000),
          'yield': 2,
        });
      }
      for (final (u, r) in [
        ('shop-50', 'milk'),
        ('shop-51', 'wool'),
        ('shop-59', 'apple'),
        ('shop-60', 'raspberry')
      ]) {
        server.crop(u, r, ready: u != 'shop-51');
      }
      await _pump(tester, server, more: more, clock: at);
      // Canlıların kareleri tek tek pişer; hepsi hazır olsun.
      for (var i = 0; i < 70; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 4)));
        await tester.pump(const Duration(milliseconds: 60));
      }
      final scene = find.byKey(const ValueKey('garden-world'));
      final painter = tester.widget<CustomPaint>(scene).painter!;
      Future<void> draw(bool save) async {
        final rec = ui.PictureRecorder();
        final canvas = Canvas(rec);
        if (save) {
          canvas
            ..scale(4)
            ..translate(-100, -40);
        }
        painter.paint(canvas, tester.getSize(scene));
        final picture = rec.endRecording();
        if (save) {
          await tester.runAsync(() async {
            final img = await picture.toImage(1280, 1120);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            await Directory('build/previews/ciftlik').create(recursive: true);
            await File('build/previews/ciftlik/dolu_$name.png')
                .writeAsBytes(bytes!.buffer.asUint8List());
            img.dispose();
          });
        }
        picture.dispose();
      }

      await draw(true);
      for (final cull in [false, true]) {
        debugGardenCull = cull;
        final sw = Stopwatch()..start();
        for (var i = 0; i < 200; i++) {
          await draw(false);
        }
        debugPrint('kare ($name, kırpma $cull): '
            '${sw.elapsedMicroseconds / 200} us');
      }
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }

  for (final (size, scale) in [
    (const Size(375, 667), 1.3),
    (const Size(320, 568), 1.3),
    (const Size(740, 360), 1.0),
  ]) {
    testWidgets('Alt düğmeler $size', (tester) async {
      final shared = FarmStore.instance.state.value;
      addTearDown(() => FarmStore.instance.debugSet(shared));
      FarmStore.instance.debugSet(const FarmState(loaded: true));
      final rig = await _pump(tester, _Server(),
          size: size,
          scale: scale,
          padding: const EdgeInsets.only(top: 40, bottom: 30));
      for (final label in [
        'Ambar',
        'Siparişler',
        'Pazar',
        'Çanta',
      ]) {
        final r = tester.getRect(find.bySemanticsLabel(label).first);
        expect(r.bottom, lessThanOrEqualTo(size.height - 30), reason: label);
        expect(r.left >= 0 && r.right <= size.width, isTrue, reason: label);
        expect(r.width, inInclusiveRange(34, 48));
      }
      expect(find.byType(GardenHudButton), findsNWidgets(7));
      await _shot(tester, 'hud0_${size.width.round()}');
      await tester.tapAt(rig.plot(0));
      await rig.settle(3);
      expect(find.byType(FarmTray), findsOneWidget);
      final opacity = tester.widget<AnimatedOpacity>(find
          .ancestor(
              of: find.byWidgetPredicate(
                  (w) => w is GardenHudButton && w.label == 'Siparişler'),
              matching: find.byType(AnimatedOpacity))
          .first);
      // Yatayda yan sütunlar seçim çubuğuyla çakışmaz, yerinde kalır.
      expect(opacity.opacity, size.width > size.height ? 1 : 0);
      await _shot(tester, 'hud_${size.width.round()}');
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }

  for (final (name, size, pad) in [
    ('telefon', const Size(844, 390), const EdgeInsets.fromLTRB(47, 0, 47, 21)),
    ('ipad', const Size(1180, 820), const EdgeInsets.only(top: 24, bottom: 20)),
    ('ipad_dik', const Size(820, 1180), const EdgeInsets.only(top: 24)),
  ]) {
    testWidgets('Yatay ve tablet düzeni: $name', (tester) async {
      final shared = FarmStore.instance.state.value;
      addTearDown(() => FarmStore.instance.debugSet(shared));
      FarmStore.instance.debugSet(const FarmState(loaded: true));
      final rig = await _pump(tester, _Server(), size: size, padding: pad);
      Rect hud(String label) => tester.getRect(find
          .byWidgetPredicate((w) => w is GardenHudButton && w.label == label));
      final barn = hud('Ambar'), bag = hud('Çanta');
      if (size.width > size.height) {
        // Sol ve sağ baş parmak: yan yana değil, iki kenarda sütun.
        expect(barn.left, lessThan(pad.left + 20));
        expect(bag.right, greaterThan(size.width - pad.right - 20));
        expect(hud('Siparişler').left, barn.left);
        expect(hud('Pazar').left, bag.left);
        expect(barn.top, greaterThan(pad.top + 50));
      }
      expect(barn.bottom, lessThanOrEqualTo(size.height - pad.bottom));
      await _shot(tester, 'duzen_$name');
      await tester.tapAt(rig.plot(0));
      await rig.settle(3);
      final bar = tester.getRect(find.byType(GardenSelectBar));
      if (size.width > size.height) {
        expect(bar.overlaps(hud('Görevler')), isFalse);
        expect(bar.overlaps(bag), isFalse);
      }
      await _shot(tester, 'duzen_${name}_secim');

      // "Taşı": oklar kaydırır, dokunuş taşır, onay kaydeder.
      await tester.tap(find.text('Taşı'));
      await rig.settle(2);
      final pads = tester.getRect(find.byType(GardenPlacementPad));
      expect(
          pads.overlaps(tester.getRect(find.byType(GardenSelectBar))), isFalse);
      expect(pads.right, lessThanOrEqualTo(size.width));
      await tester.tap(find.bySemanticsLabel('Aşağı kaydır'));
      await rig.settle(1);
      await _shot(tester, 'duzen_${name}_tasi');
      final before = rig.sync.saved.length;
      await tester.tap(find.text('Yerleştir'));
      await rig.settle(2);
      expect(rig.sync.saved.length, before + 1);
      expect(find.byType(GardenPlacementPad), findsNothing);
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }

  for (final (name, size) in [
    ('dikey', const Size(375, 760)),
    ('yatay', const Size(844, 390)),
  ]) {
    testWidgets('Haritanın altında düz renk şerit kalmaz: $name',
        (tester) async {
      final rig = await _pump(tester, _Server(), size: size);
      for (var i = 0; i < 8; i++) {
        await tester.dragFrom(
            size.center(Offset.zero), const Offset(-60, -180));
        await rig.settle(1);
      }
      final end = rig.at(0, rig.layout.h - rig.layout.ground).dy;
      // Kamera yine haritanın altına iner: en alttaki eşyaya dokunulabilir.
      expect(end, closeTo(size.height - 64, 2));
      await _shot(tester, 'alt_kenar_$name');
      await tester.runAsync(() async {
        final rb = tester.renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first);
        final img = await rb.toImage();
        final px = (await img.toByteData())!;
        for (final y in [end.ceil() + 3, size.height.toInt() - 2]) {
          final seen = {
            for (var x = 0; x < size.width; x++)
              px.getUint32((y * img.width + x) * 4)
          };
          expect(seen.length, greaterThan(2), reason: 'satır $y düz renk');
        }
        img.dispose();
      });
      await _close(tester);
    });
  }

  group('Yerleştirirken eşya ve harita ayrı sürüklenir', () {
    GardenEditController edit(WidgetTester tester) =>
        (tester.state(find.byType(GardenScreen)) as dynamic).debugEdit
            as GardenEditController;
    (int, int) ghost(WidgetTester tester) =>
        (edit(tester).ghostX, edit(tester).ghostY);

    /// Hayaletin gövdesinde, ayağından biraz yukarıda bir nokta.
    Offset body(_Rig rig) =>
        rig.at(edit(rig.tester).ghostX, edit(rig.tester).ghostY - 5);
    Offset pan(_Rig rig) => MatrixUtils.transformPoint(rig.camera, Offset.zero);

    /// Eşyadan uzak, düğmesiz bir yer.
    const empty = Offset(70, 330);

    Future<void> confirm(_Rig rig) async {
      await rig.tester.tap(find.text('Yerleştir'));
      await rig.settle(2);
    }

    /// Kuyuyu seçip "Taşı" der.
    Future<_Rig> moving(WidgetTester tester, {String kind = 'well'}) async {
      final rig = await _pump(tester, _Server(),
          more: {'shop-60': (kind, 230, 160)}, look: const Offset(230, 150));
      await tester.tapAt(rig.at(230, 156));
      await rig.settle(3);
      await tester.tap(find.text('Taşı'));
      await rig.settle(2);
      expect(ghost(tester), (230, 160));
      expect(find.byType(GardenPlacementPad), findsOneWidget);
      return rig;
    }

    /// Kümesi çantadan "Koy" ile eline alır.
    Future<_Rig> fromBag(WidgetTester tester) async {
      final wallet = WalletStore.instance;
      await wallet.noteCut('yok', {
        'sapling': {
          'id': 991,
          'kind': 'chickenCoop',
          'variant': 0,
          'price': 5,
          'bought_by': 1,
          'at': 1,
        }
      });
      final rig = await _pump(tester, _Server(), look: const Offset(230, 160));
      await tester.tap(find.byWidgetPredicate(
          (w) => w is GardenHudButton && w.label == 'Çanta'));
      await rig.settle(3);
      await tester.tap(find.text('Koy').first);
      await rig.settle(4);
      expect(find.byType(GardenPlacementPad), findsOneWidget);
      return rig;
    }

    for (final bag in [false, true]) {
      testWidgets('${bag ? 'Çantadan' : 'Taşı'}: dışarısı haritayı kaydırır',
          (tester) async {
        final rig = bag ? await fromBag(tester) : await moving(tester);
        final spot = ghost(tester), at = body(rig), cam = pan(rig);
        final g = await tester.startGesture(empty);
        for (var i = 1; i <= 6; i++) {
          await g.moveBy(const Offset(10, 8),
              timeStamp: Duration(milliseconds: i * 100));
          await tester.pump(const Duration(milliseconds: 16));
        }
        final moved = pan(rig) - cam;
        expect(moved.dx, greaterThan(30));
        expect(moved.dy, greaterThan(20));
        expect(ghost(tester), spot);
        // Ekranda haritayla birlikte kayar.
        expect((body(rig) - at - moved).distance, lessThan(1));
        await g.up(timeStamp: const Duration(milliseconds: 1200));
        await rig.settle(2);
        expect(ghost(tester), spot, reason: 'parmak kalkınca sıçramaz');
        await _close(tester);
      });

      testWidgets('${bag ? 'Çantadan' : 'Taşı'}: üstünden tutunca eşya gider',
          (tester) async {
        final rig = bag ? await fromBag(tester) : await moving(tester);
        final spot = ghost(tester), cam = pan(rig);
        final u = rig.camera.storage[0];
        // Gövdenin kenarından tutulur: tutulan nokta korunur.
        final grab = body(rig) + const Offset(12, -6);
        final g = await tester.startGesture(grab);
        await g.moveBy(const Offset(7, 0));
        await tester.pump(const Duration(milliseconds: 16));
        expect((ghost(tester).$1 - spot.$1).abs() * u, lessThan(35));
        await g.moveTo(grab + Offset(-30 * u, 0));
        await tester.pump(const Duration(milliseconds: 16));
        expect(ghost(tester).$1, closeTo(spot.$1 - 30, 9));
        expect(ghost(tester).$2, closeTo(spot.$2, 9));
        final left = ghost(tester);
        await g.up();
        await rig.settle(2);
        expect(ghost(tester), left);
        expect(pan(rig), cam, reason: 'bırakınca harita fırlamaz');
        await _close(tester);
      });
    }

    testWidgets('Fırlatılan harita kayar, dokununca durur; eşya yerinde',
        (tester) async {
      final rig = await moving(tester);
      final cam = pan(rig);
      await tester.flingFrom(empty, const Offset(80, 0), 900);
      final released = pan(rig);
      expect(released, isNot(cam));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 60));
      final rolling = pan(rig);
      expect(rolling.dx, greaterThan(released.dx));
      await tester.tapAt(empty);
      await tester.pump(const Duration(milliseconds: 16));
      final stopped = pan(rig);
      await rig.settle(2);
      expect(pan(rig), stopped);
      expect(ghost(tester), (230, 160));
      await _close(tester);
    });

    testWidgets('Boş yere dokunuş eşyayı getirir, kendine dokunuş oynatmaz',
        (tester) async {
      final rig = await moving(tester);
      final cam = pan(rig);
      await tester.tapAt(body(rig) + const Offset(8, -8));
      await rig.settle(1);
      expect(ghost(tester), (230, 160));
      await tester.tapAt(rig.at(200, 190));
      await rig.settle(1);
      final (x, y) = ghost(tester);
      expect(x, closeTo(200, 10));
      expect(y, closeTo(194, 14));
      expect(pan(rig), cam);
      await confirm(rig);
      expect((rig.sync.saved.single.x, rig.sync.saved.single.y), (x, y));
      await _close(tester);
    });

    testWidgets('Küçük eşya 44 piksellik kutudan tutulur', (tester) async {
      expect(gardenTouchBox(const Rect.fromLTWH(10, 10, 10, 60)),
          const Rect.fromLTWH(-7, 10, 44, 60));
      final rig = await moving(tester, kind: 'barrow');
      final u = rig.camera.storage[0];
      final it = edit(tester).ghostItems.single;
      final mid = rig.at(
          it.x - it.spec.ax + it.spec.w / 2, it.y - it.spec.ay + it.spec.h / 2);
      final half = max(22.0, it.spec.w * u / 2);
      final cam = pan(rig);
      var g = await tester.startGesture(mid + Offset(half - 2, 0));
      await g.moveBy(Offset(20 * u, 0));
      await g.up();
      await rig.settle(1);
      expect(ghost(tester).$1, greaterThan(240));
      expect(pan(rig), cam);
      // Kutunun hemen dışı haritanındır.
      final now = ghost(tester);
      final out = mid + Offset((now.$1 - 230) * u + half + 4, 0);
      g = await tester.startGesture(out);
      await g.moveBy(const Offset(-40, 0));
      await g.moveBy(const Offset(-20, 0));
      await g.up();
      await rig.settle(1);
      expect(ghost(tester), now);
      expect(pan(rig), isNot(cam));
      await _close(tester);
    });

    testWidgets('İki parmak yakınlaştırır, eşya yerinde kalır', (tester) async {
      final rig = await moving(tester);
      // İlk parmak eşyanın üstünde olsa bile.
      for (final first in [body(rig), empty]) {
        final u = rig.camera.storage[0];
        final a = await tester.startGesture(first, pointer: 21);
        final b = await tester.startGesture(first + const Offset(60, 60),
            pointer: 22);
        for (var i = 0; i < 6; i++) {
          await a.moveBy(const Offset(-4, -4));
          await b.moveBy(const Offset(8, 8));
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(rig.camera.storage[0], greaterThan(u));
        expect(ghost(tester), (230, 160));
        await a.up();
        await b.moveBy(const Offset(3, 0));
        await b.up();
        await rig.settle(2);
        expect(ghost(tester), (230, 160));
      }
      await _close(tester);
    });

    testWidgets('Eşya sürüklenirken inen ikinci parmak onu durdurmaz',
        (tester) async {
      final rig = await moving(tester);
      final u = rig.camera.storage[0], cam = pan(rig);
      final from = body(rig);
      final a = await tester.startGesture(from, pointer: 21);
      await a.moveTo(from + Offset(-10 * u, 0));
      await tester.pump(const Duration(milliseconds: 16));
      final before = ghost(tester);
      final b = await tester.startGesture(empty, pointer: 22);
      await b.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 16));
      expect(ghost(tester), before);
      await a.moveTo(from + Offset(-30 * u, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(ghost(tester).$1, closeTo(200, 9));
      expect(rig.camera.storage[0], u);
      expect(pan(rig), cam);
      // İlk parmak kalkar; kalan parmak haritayı sıçramadan sürer.
      final dropped = ghost(tester);
      await a.up();
      await b.moveBy(const Offset(0, 5));
      await b.moveBy(const Offset(0, 5));
      await tester.pump(const Duration(milliseconds: 16));
      expect((pan(rig) - cam).distance, lessThan(12));
      await b.up();
      await rig.settle(2);
      expect(ghost(tester), dropped);
      await _close(tester);
    });

    testWidgets('Kenar yalnız sürüklenen eşyayla kayar', (tester) async {
      final rig = await moving(tester);
      final cam = pan(rig);
      // Haritayı tutan parmak kenarda bekler.
      var g = await tester.startGesture(const Offset(6, 330));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(pan(rig), cam);
      await g.up();
      await rig.settle(1);
      await tester.tapAt(rig.at(230, 156));
      await rig.settle(1);
      final start = pan(rig);
      final from = body(rig);
      g = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 300));
      expect(pan(rig), start);
      await g.moveTo(Offset(4, from.dy));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(pan(rig).dx, greaterThan(start.dx + 10));
      await g.up();
      final end = pan(rig);
      await rig.settle(2);
      expect(pan(rig), end);
      await _close(tester);
    });

    testWidgets('Ekran dışındaki eşya yerine konur, okla görünür olur',
        (tester) async {
      final rig = await moving(tester);
      Future<void> away() async {
        for (var i = 0; i < 4; i++) {
          final g = await tester.startGesture(const Offset(300, 330));
          for (var k = 0; k < 5; k++) {
            await g.moveBy(const Offset(-50, 0),
                timeStamp: Duration(milliseconds: 100 * (k + 1)));
          }
          await g.up(timeStamp: const Duration(milliseconds: 1200));
          await rig.settle(1);
        }
      }

      await away();
      expect(body(rig).dx, lessThan(0));
      expect(ghost(tester), (230, 160));
      await tester.tap(find.bySemanticsLabel('Aşağı kaydır'));
      await rig.settle(5);
      final next = ghost(tester);
      expect(next.$1, 230);
      // Hemen altı doluysa ok engelin ardına atlar.
      expect(next.$2, greaterThan(160));
      expect(body(rig).dx, greaterThan(12));
      expect(body(rig).dy, inInclusiveRange(60, 650));
      await away();
      expect(body(rig).dx, lessThan(0));
      await confirm(rig);
      expect((rig.sync.saved.single.x, rig.sync.saved.single.y), next);
      await _close(tester);
    });

    testWidgets('Harita kaydıktan sonra döndürmek eşyayı zıplatmaz',
        (tester) async {
      final rig = await fromBag(tester);
      final spot = ghost(tester), dir = edit(tester).dragging!.dir;
      final g = await tester.startGesture(empty);
      await g.moveBy(const Offset(40, 30));
      await g.moveBy(const Offset(40, 30));
      await g.up();
      await rig.settle(2);
      await tester.tap(find.text('Döndür'));
      await rig.settle(1);
      expect(ghost(tester), spot);
      expect(edit(tester).dragging!.dir, isNot(dir));
      // Sonraki sürükleme de yerinden başlar.
      final d = await tester.startGesture(body(rig));
      await d.moveBy(const Offset(7, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(ghost(tester).$1, closeTo(spot.$1, 9));
      expect(ghost(tester).$2, closeTo(spot.$2, 9));
      await d.up();
      await _close(tester);
    });
  });

  test('Görünür kılma en kısa yolu seçer', () {
    const area = Rect.fromLTRB(10, 10, 110, 110);
    expect(gardenRevealShift(const Rect.fromLTWH(20, 20, 30, 30), area),
        Offset.zero);
    expect(gardenRevealShift(const Rect.fromLTWH(-40, 100, 30, 30), area),
        const Offset(50, -20));
    // Alana sığmayan kutu alanı dolduruyorsa oynamaz.
    expect(gardenRevealShift(const Rect.fromLTWH(-20, 40, 200, 200), area),
        const Offset(0, -30));
  });

  test('Bütün tariflerin yapısı bir araçla karşılanır', () {
    for (final r in kFarmRecipes) {
      expect(kFarmBuildings, contains(r.building));
    }
  });
}
