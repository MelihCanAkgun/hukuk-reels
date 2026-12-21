import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../guide/guide_overlay.dart';
import 'farm_building_sheet.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_state.dart';

Future<void> showFarmStoreSheet(BuildContext context) => farmSheet(
    context,
    'barn',
    'Ambar',
    (_) => _Stock(
        state: FarmStore.instance.state.value,
        busy: FarmStore.instance.busy.value != null),
    infoKind: 'barn');

class _Stock extends StatefulWidget {
  const _Stock({required this.state, required this.busy});
  final FarmState state;
  final bool busy;
  @override
  State<_Stock> createState() => _StockState();
}

class _StockState extends State<_Stock> {
  String? selected;
  int quantity = 1;
  bool hint = false;
  @override
  void initState() {
    super.initState();
    _hint();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'barn'));
    });
  }

  Future<void> _hint() async {
    const key = 'farm_barn_hint_v1';
    final prefs = await SharedPreferences.getInstance();
    // Durum yüklenmeden varsayılan sınır (kStoreBase) görünür; ipucu ambarı
    // olan oyuncuda yanlışlıkla gösterilip bir daha çıkmayacak biçimde
    // harcanmasın.
    if (!mounted ||
        !widget.state.loaded ||
        widget.state.capacity != kStoreBase ||
        prefs.getBool(key) == true) {
      return;
    }
    setState(() => hint = true);
    await prefs.setBool(key, true);
  }

  Future<void> sell(String good, int n) async {
    final result = await FarmStore.instance.sell(good, n);
    if (!mounted) return;
    farmToast(context, result.error ?? '+${result.paid} altın');
    if (result.error == null) setState(() => selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final good = selected;
    final have = good == null ? 0 : s.have(good);
    final n = have > 0 ? quantity.clamp(1, have) : 1;
    final left = s.goldCap - s.goldToday;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Ambar ${s.stored}/${s.capacity}',
          style: const TextStyle(fontWeight: FontWeight.bold)),
      LinearProgressIndicator(
          value: (s.stored / s.capacity).clamp(0, 1),
          minHeight: 9,
          color: const Color(0xff62843a),
          backgroundColor: const Color(0xffefd9ae)),
      const SizedBox(height: 6),
      Text('Bugün çiftlikten: ${s.goldToday}/${s.goldCap}'),
      if (hint && s.capacity == kStoreBase)
        const Text('Ambar alırsan depo büyür'),
      if (s.goods.isEmpty)
        const Padding(
            padding: EdgeInsets.all(20),
            child: Column(children: [
              FarmUiIcon('seed', size: 48),
              Text('Ambarın boş. İlk hasadını burada göreceksin!',
                  textAlign: TextAlign.center)
            ])),
      if (good != null && have > 0)
        farmCard(Column(children: [
          Text(kFarmGoodById[good]!.label),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            IconButton(
                tooltip: 'Azalt',
                onPressed:
                    n > 1 ? () => setState(() => quantity = n - 1) : null,
                icon: const Icon(Icons.remove)),
            Text('$n'),
            IconButton(
                tooltip: 'Artır',
                onPressed:
                    n < have ? () => setState(() => quantity = n + 1) : null,
                icon: const Icon(Icons.add)),
            FilledButton(
                onPressed:
                    widget.busy || left <= 0 ? null : () => sell(good, n),
                child: Text(left <= 0
                    ? 'Sınır doldu'
                    : 'Sat: ${(sellPrice(good) * n).clamp(0, left)} altın'))
          ])
        ])),
      LayoutBuilder(builder: (_, box) {
        final columns = (box.maxWidth / 82).floor().clamp(2, 6);
        return Wrap(spacing: 6, children: [
          for (final g in kFarmGoods)
            if (s.have(g.id) > 0)
              SizedBox(
                  width: (box.maxWidth + 6) / columns - 6,
                  child: farmCard(
                      Column(children: [
                        FarmIcon(g.id, size: 36),
                        Text('×${s.have(g.id)}')
                      ]),
                      selected: good == g.id,
                      tap: () => setState(() {
                            selected = g.id;
                            quantity = 1;
                          })))
        ]);
      })
    ]);
  }
}
