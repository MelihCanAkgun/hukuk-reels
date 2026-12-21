import 'dart:async';
import 'package:flutter/material.dart';
import '../guide/guide_overlay.dart';
import '../shop/wallet_store.dart';
import 'farm_building_sheet.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_state.dart';

Future<void> showFarmOrdersSheet(BuildContext context) => farmSheet(
    context,
    'orders',
    'Sipariş panosu',
    (_) => _Board(
        state: FarmStore.instance.state.value,
        busy: FarmStore.instance.busy.value != null));

String? _hint(FarmOrder order, FarmState state, Set<String> placed) {
  const names = {
    kCropPlot: 'Tarla',
    'chickenCoop': 'Kümes',
    'windmill': 'Yel değirmeni',
    'firePit': 'Ateş çukuru',
    'stoneOven': 'Taş fırın',
  };
  String? missing(String good, int qty) {
    final r = kFarmRecipeById[good];
    if (r == null || state.have(good) >= qty) return null;
    if (!placed.contains(r.building)) return names[r.building];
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
  const _Board({required this.state, required this.busy});
  final FarmState state;
  final bool busy;
  @override
  State<_Board> createState() => _BoardState();
}

class _BoardState extends State<_Board> {
  final store = FarmStore.instance;
  late final Timer timer;
  int retryAt = 0;
  late int lastTick;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'orders'));
    });
    lastTick = store.now();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = store.now();
      if (widget.state.orders.any((o) => !o.openAt(lastTick))) {
        setState(() {});
        if (!widget.busy &&
            now >= retryAt &&
            widget.state.orders
                .any((o) => o.items.isEmpty && now >= o.readyAt)) {
          retryAt = now + 10000;
          unawaited(store.refresh());
        }
      }
      lastTick = now;
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> skip(FarmOrder o) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Siparişten vazgeçelim mi?'),
                content: const Text(
                    'Yeni sipariş ${kOrderSkipMs ~/ 60000} dk sonra gelir.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Kalsın')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Vazgeç'))
                ]));
    if (!mounted || yes != true) return;
    final result = await store.skipOrder(o.slot);
    if (mounted) farmToast(context, result.error ?? 'Sipariş kaldırıldı');
  }

  Future<void> fill(FarmOrder o) async {
    final result = await store.fillOrder(o.slot);
    if (mounted) {
      farmToast(
          context,
          result.error ??
              '${result.paid > 0 ? '+${result.paid} altın, ' : ''}+${result.charm} aşk puanı!');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: WalletStore.instance.inventory,
      builder: (_, inventory, child) => _orders({
        for (final it in inventory)
          if (it.placed) it.kind,
      }),
    );
  }

  Widget _orders(Set<String> placed) {
    final s = widget.state;
    final now = store.now();
    final left = s.goldCap - s.goldToday;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (left <= 0)
        const Text('Bugünlük altın sınırı doldu, aşk puanı yine gelir'),
      if (s.orders.isEmpty) const Text('Siparişler bekleniyor…'),
      for (final o in s.orders)
        if (!o.openAt(now))
          farmCard(Row(children: [
            const FarmUiIcon('clock'),
            const SizedBox(width: 6),
            Text(o.readyAt > now
                ? 'Yeni sipariş ${((o.readyAt - now) / 60000).ceil()} dk'
                : 'Yeni sipariş bekleniyor…')
          ]))
        else
          farmCard(
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            farmNeeds(o.items, s),
            if (_hint(o, s, placed) case final hint?)
              Text(hint,
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF825229))),
            Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  if (o.gold >= kOrderStarGold)
                    const Icon(Icons.star_rounded,
                        size: 16,
                        color: Color(0xFFBF7400),
                        semanticLabel: 'Büyük sipariş'),
                  const FarmUiIcon('coin'),
                  Text('+${left <= 0 ? 0 : o.gold.clamp(0, left)}'),
                  const FarmUiIcon('heart'),
                  Text('+${o.charm}'),
                  TextButton(
                      onPressed: widget.busy ? null : () => skip(o),
                      child: const Text('Vazgeç')),
                  FilledButton(
                      onPressed: widget.busy || !s.hasAll(o.items)
                          ? null
                          : () => fill(o),
                      child: const Text('Teslim et'))
                ])
          ]))
    ]);
  }
}
