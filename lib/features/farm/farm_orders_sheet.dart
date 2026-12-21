// Sipariş panosu: iki sütunlu kartlar, hazır olanlar yeşil, özel siparişler
// kurdeleli. Ürüne dokununca nasıl yapıldığı açılır.
import 'dart:async';

import 'package:flutter/material.dart';

import '../garden/garden_shop_kinds.dart';
import '../guide/guide_overlay.dart';
import '../shop/wallet_store.dart';
import 'farm_icon.dart';
import 'farm_recipe_chain.dart';
import 'farm_rules.dart';
import 'farm_sheet_kit.dart';
import 'farm_state.dart';

Future<void> showFarmOrdersSheet(BuildContext context) =>
    farmSheet(context, 'orders', 'Sipariş panosu', (_) => const _Board());

/// Siparişi tamamlamak için bahçede eksik olan ilk yapı.
String? _hint(FarmOrder order, FarmState state, Set<String> placed) {
  String? missing(String good, int qty) {
    final r = kFarmRecipeById[good];
    if (r == null || state.have(good) >= qty) return null;
    if (!placed.contains(r.building)) return gardenKind(r.building)?.label;
    final runs = (qty - state.have(good) + r.out - 1) ~/ r.out;
    for (final e in r.inputs.entries) {
      final name = missing(e.key, runs * e.value);
      if (name != null) return name;
    }
    return null;
  }

  for (final e in order.items.entries) {
    final name = missing(e.key, e.value);
    if (name != null) return '$name gerekiyor';
  }
  return null;
}

class _Board extends StatefulWidget {
  const _Board();
  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> {
  final store = FarmStore.instance;

  /// Geri çevirme sorusu açık olan sipariş (yuva, zamanı).
  (int, int)? _asking;

  @override
  void initState() {
    super.initState();
    store.state.addListener(_guides);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _guide('orders');
      _guides();
    });
  }

  @override
  void dispose() {
    store.state.removeListener(_guides);
    super.dispose();
  }

  final _asked = <String>{};
  void _guide(String id) {
    if (mounted && _asked.add(id)) unawaited(showGuide(context, id));
  }

  /// Panoda ilk kez görülen özel ve çok aşamalı siparişleri anlat.
  void _guides() {
    final s = store.state.value, now = store.now();
    final open = s.orders.where((o) => o.openAt(now));
    if (open.any((o) => o.theme != null)) _guide('special_orders');
    if (open.any((o) => o.items.entries
        .any((e) => goodDepth(e.key) >= 2 && s.have(e.key) < e.value))) {
      _guide('chains');
    }
  }

  Future<void> _skip(FarmOrder o) async {
    setState(() => _asking = null);
    final result = await store.skipOrder(o.slot);
    if (mounted) farmToast(context, result.error ?? 'Sipariş kaldırıldı');
  }

  Future<void> _fill(FarmOrder o) async {
    final result = await store.fillOrder(o.slot);
    if (!mounted) return;
    if (result.error case final error?) return farmToast(context, error);
    farmCelebrate(
        context, 'Teslim edildi!\n${farmGainText(result.paid, result.charm)}');
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: WalletStore.instance.inventory,
      builder: (_, inventory, __) {
        final placed = {
          for (final it in inventory)
            if (it.placed) it.kind,
        };
        return FarmTick(
            stale: (s, now) =>
                s.orders.any((o) => o.items.isEmpty && now >= o.readyAt),
            builder: (_, now) => _orders(store.state.value, placed, now));
      });

  Widget _orders(FarmState s, Set<String> placed, int now) {
    final open = s.orders.where((o) => o.openAt(now)).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (s.goldToday >= s.goldCap)
        const Text('Bugünlük altın sınırı doldu, aşk puanı yine gelir',
            style: TextStyle(color: kFarmSoft)),
      if (s.orders.isEmpty)
        const Padding(
            padding: EdgeInsets.all(20),
            child: Text('Siparişler bekleniyor…', textAlign: TextAlign.center))
      else if (open == 0)
        const Text('Hepsi teslim! Yenileri yolda.',
            style: TextStyle(color: kFarmSoft)),
      LayoutBuilder(
          builder: (_, box) => farmGrid(box.maxWidth >= 520 ? 3 : 2, [
                for (final o in s.orders)
                  o.openAt(now) ? _card(o, s, placed) : _empty(o, now)
              ])),
    ]);
  }

  Widget _need(String good, int qty, FarmState s) => Semantics(
      button: true,
      hint: 'Nasıl yapılır',
      child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => unawaited(showRecipeChain(context, good, qty)),
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                FarmIcon(good, size: 26),
                const SizedBox(width: 3),
                Text('${s.have(good)}/$qty',
                    style: TextStyle(
                        color: s.have(good) < qty ? kFarmRed : kFarmLeaf,
                        fontWeight: FontWeight.bold)),
              ]))));

  Widget _empty(FarmOrder o, int now) => Container(
      constraints: const BoxConstraints(minHeight: 120),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: const Color(0xfff6e6c8),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: kFarmLine, width: 2)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const FarmUiIcon('clock', size: 30),
        const SizedBox(height: 4),
        const Text('Yeni sipariş',
            textAlign: TextAlign.center, style: TextStyle(color: kFarmSoft)),
        Text(o.readyAt > now ? farmClock(o.readyAt - now) : 'geliyor…',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ]));

  Widget _card(FarmOrder o, FarmState s, Set<String> placed) {
    final busy = store.busy.value != null;
    final ready = s.hasAll(o.items);
    if (_asking == (o.slot, o.readyAt)) {
      return farmCard(
          Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Geri çevirelim mi?',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text('Yenisi ${farmTime(kOrderSkipMs)} sonra gelir.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: kFarmSoft)),
                const SizedBox(height: 6),
                FilledButton(
                    onPressed: () => setState(() => _asking = null),
                    child: const Text('Kalsın')),
                TextButton(
                    onPressed: busy ? null : () => _skip(o),
                    child: const Text('Geri çevir'))
              ]),
          margin: EdgeInsets.zero);
    }
    final hint = _hint(o, s, placed);
    return farmCard(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (o.theme case final theme?) ...[
            OrderRibbon(theme),
            const SizedBox(height: 4),
          ],
          Wrap(spacing: 4, children: [
            for (final e in o.items.entries) _need(e.key, e.value, s),
          ]),
          if (hint != null)
            Text(hint, style: const TextStyle(fontSize: 12, color: kFarmSoft)),
          const Spacer(),
          const SizedBox(height: 6),
          farmReward(farmPayable(s, o.gold), o.charm,
              star: o.gold >= kOrderStarGold),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
                child: FilledButton(
                    onPressed: busy || !ready ? null : () => _fill(o),
                    child: const FittedBox(
                        fit: BoxFit.scaleDown, child: Text('Teslim et')))),
            IconButton(
                tooltip: 'Geri çevir',
                visualDensity: VisualDensity.compact,
                constraints:
                    const BoxConstraints.tightFor(width: 34, height: 40),
                padding: EdgeInsets.zero,
                onPressed: busy
                    ? null
                    : () => setState(() => _asking = (o.slot, o.readyAt)),
                icon: const Icon(Icons.close,
                    size: 18, color: Color(0xffa07b55))),
          ]),
        ]),
        selected: ready,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.fromLTRB(9, 9, 5, 7));
  }
}

/// Özel siparişin kırlangıç kuyruklu kurdelesi: "Özel sipariş" ve sofranın adı.
class OrderRibbon extends StatelessWidget {
  const OrderRibbon(this.theme, {super.key});
  final FarmOrderTheme theme;

  static const _colors = {
    'breakfast': Color(0xffb4571c),
    'wedding': Color(0xffb8285a),
    'canteen': Color(0xff2f4a7c),
    'winter': Color(0xff2d6a80),
    'tea': Color(0xff7a4a8c),
  };

  @override
  Widget build(BuildContext context) => ClipPath(
      clipper: const _RibbonClip(),
      child: Container(
          color: _colors[theme.id] ?? kFarmLeaf,
          padding: const EdgeInsets.fromLTRB(8, 3, 16, 4),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Özel sipariş',
                style: TextStyle(fontSize: 11.5, color: Color(0xffffe9b8))),
            Text(theme.label,
                style: const TextStyle(
                    fontSize: 15,
                    height: 1.1,
                    color: Colors.white,
                    fontWeight: FontWeight.bold)),
          ])));
}

class _RibbonClip extends CustomClipper<Path> {
  const _RibbonClip();
  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width - 9, size.height / 2)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();
  @override
  bool shouldReclip(_RibbonClip old) => false;
}
