// Sipariş panosu: iki sütunlu kartlar, hazır olanlar yeşil.
import 'dart:async';

import 'package:flutter/material.dart';

import '../garden/garden_shop_kinds.dart';
import '../guide/guide_overlay.dart';
import '../shop/wallet_store.dart';
import 'farm_icon.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'orders'));
    });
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
          farmNeeds(o.items, s),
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
