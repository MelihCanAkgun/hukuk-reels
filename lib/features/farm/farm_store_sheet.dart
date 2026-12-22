// Ambar: doluluk, ürünler ve satış.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../garden/garden_wood.dart' show kWood;
import '../shop/gold_pill.dart' show formatGold;
import '../shop/gold_amount.dart';
import '../guide/guide_overlay.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_sheet_kit.dart';
import 'farm_state.dart';

/// [onUpgrade] verilirse "Yükselt" sayfayı kapatıp onu çağırır (bahçedeki
/// ambarı seçmek ya da pazarı açmak için); yoksa nereden yapılacağı yazılır.
/// [onCarpenter] odunun yanındaki "Marangoz" düğmesidir, aynı biçimde çalışır.
Future<void> showFarmStoreSheet(BuildContext context,
        {VoidCallback? onUpgrade, VoidCallback? onCarpenter}) =>
    farmSheet(context, 'barn', 'Ambar',
        (_) => _Stock(onUpgrade: onUpgrade, onCarpenter: onCarpenter),
        infoKind: 'barn');

class _Stock extends StatefulWidget {
  const _Stock({this.onUpgrade, this.onCarpenter});
  final VoidCallback? onUpgrade, onCarpenter;
  @override
  State<_Stock> createState() => _StockState();
}

class _StockState extends State<_Stock> {
  final store = FarmStore.instance;
  String? selected;
  int quantity = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'barn'));
    });
  }

  Future<void> _sell(String good, int n) async {
    final result = await store.sell(good, n);
    if (!mounted) return;
    farmToast(context, result.error ?? '+${result.paid} altın');
    // Yanıt beklenirken başka ürün seçildiyse o seçim kalır.
    if (result.error == null && selected == good) {
      setState(() => selected = null);
    }
  }

  void _upgrade(int barnLevel) {
    final go = widget.onUpgrade;
    if (go == null) {
      farmToast(
          context,
          barnLevel == 0
              ? 'Ambarı pazardan alıp bahçeye koy'
              : 'Bahçede ambara dokun, oradan yükselt');
      return;
    }
    Navigator.pop(context);
    go();
  }

  @override
  Widget build(BuildContext context) {
    final s = store.state.value;
    final good = selected;
    final fill = s.stored / math.max(1, s.capacity);
    final barn = farmBarnLevel(s.capacity);
    final groups = {
      'Ekinler': [for (final r in recipesOf(kCropPlot)) r.id],
      'Hayvan ve meyve': [
        for (final r in kFarmRecipes)
          if (!r.isCrop && !r.isMachine) r.id
      ],
      'Atölye': [
        for (final r in kFarmRecipes)
          if (r.isMachine) r.id
      ],
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text('Dolu: ${s.stored}/${s.capacity}',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: fill >= .9 ? kFarmRed : kFarmInk))),
        Expanded(
            child: GoldText(
                'Bugün ${formatGold(s.goldToday)}/${formatGold(s.goldCap)} altın',
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 13, color: kFarmSoft))),
      ]),
      const SizedBox(height: 4),
      farmBar(fill,
          height: 10,
          color:
              fill >= .9 ? const Color(0xffc8553d) : const Color(0xff62843a)),
      if (s.loaded && barn < kBarnCapacity.length)
        Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => _upgrade(barn),
                child: Text(
                    '${barn == 0 ? 'Ambar kur' : 'Ambarı yükselt'}: '
                    '${s.capacity} → ${kBarnCapacity[barn]}',
                    style: const TextStyle(color: kFarmLeaf))))
      else
        const SizedBox(height: 6),
      if (s.stored == 0)
        const Padding(
            padding: EdgeInsets.all(20),
            child: Column(children: [
              FarmUiIcon('seed', size: 48),
              Text('Ambar boş. İlk hasadınız burada görünecek!',
                  textAlign: TextAlign.center)
            ])),
      if (good != null && s.have(good) > 0) _seller(s, good),
      LayoutBuilder(builder: (_, box) {
        final columns = (box.maxWidth / 66).floor().clamp(3, 8);
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final g in groups.entries)
                if (g.value.any((id) => s.have(id) > 0)) ...[
                  Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(g.key,
                          style:
                              const TextStyle(fontSize: 13, color: kFarmSoft))),
                  farmGrid(columns, [
                    for (final id in g.value)
                      if (s.have(id) > 0)
                        farmCard(
                            Column(children: [
                              FarmIcon(id, size: 34),
                              const SizedBox(height: 2),
                              FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('${s.have(id)}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)))
                            ]),
                            selected: good == id,
                            margin: EdgeInsets.zero,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            tap: () => _pick(id))
                  ])
                ]
            ]);
      }),
      if (s.have(kWood) > 0 || widget.onCarpenter != null) _wood(s),
    ]);
  }

  void _pick(String id) => setState(() {
        selected = selected == id ? null : id;
        quantity = 1;
      });

  /// Odun kapasiteye girmez; ötekilerden ayrı durur.
  Widget _wood(FarmState s) {
    final have = s.have(kWood);
    return farmCard(
        Row(children: [
          const FarmIcon(kWood, size: 34),
          const SizedBox(width: 8),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('$have odun',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Yer kaplamaz',
                        style: TextStyle(fontSize: 13, color: kFarmSoft))),
              ])),
          if (widget.onCarpenter case final go?) ...[
            const SizedBox(width: 8),
            OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  go();
                },
                icon: const FarmUiIcon('carpenter', size: 22),
                label: const Text('Marangoz')),
          ],
        ]),
        selected: selected == kWood,
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
        tap: have > 0 ? () => _pick(kWood) : null);
  }

  Widget _seller(FarmState s, String good) {
    // Sunucu tek satışta en çok 999 kabul eder (odun sınırsız birikir).
    final have = math.min(s.have(good), 999);
    final n = quantity.clamp(1, have);
    final now = store.now();
    final wanted = s.orders
        .where((o) => o.openAt(now))
        .fold(0, (sum, o) => sum + (o.items[good] ?? 0));
    final full = s.goldToday >= s.goldCap;
    Widget step(IconData icon, String tip, int to) => IconButton(
        tooltip: tip,
        visualDensity: VisualDensity.compact,
        onPressed: to >= 1 && to <= have && to != n
            ? () => setState(() => quantity = to)
            : null,
        icon: Icon(icon, color: to >= 1 && to <= have ? kFarmInk : kFarmLine));
    return farmCard(
        Column(children: [
          Row(children: [
            FarmIcon(good, size: 32),
            const SizedBox(width: 8),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(kFarmGoodById[good]!.label,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  GoldText(
                      wanted > 0
                          ? 'Siparişlerde $wanted tane isteniyor'
                          : 'Tanesi ${sellPrice(good)} altın',
                      style: TextStyle(
                          fontSize: 12,
                          color: wanted > 0 ? kFarmRed : kFarmSoft)),
                ])),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            step(Icons.remove, 'Azalt', n - 1),
            SizedBox(
                width: 34,
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('$n',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)))),
            step(Icons.add, 'Artır', n + 1),
            TextButton(
                onPressed:
                    n == have ? null : () => setState(() => quantity = have),
                child: const Text('Hepsi')),
            const SizedBox(width: 4),
            Expanded(
                child: FilledButton(
                    onPressed: store.busy.value != null || full
                        ? null
                        : () => _sell(good, n),
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: GoldText(full
                            ? 'Bugünlük sınır doldu'
                            : 'Sat: ${farmPayable(s, sellPrice(good) * n)} altın')))),
          ])
        ]),
        selected: true);
  }
}
