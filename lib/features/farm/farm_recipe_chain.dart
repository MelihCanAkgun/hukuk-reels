// "Nasıl yapılır": bir ürünün malzemeden son hâline adımları. Zincir tarif
// verisinden özyinelemeli çıkar; elde olan ara ürünün adımları gösterilmez.
import 'package:flutter/material.dart';

import '../garden/garden_shop_kinds.dart';
import '../shop/kind_sprite.dart';
import '../shop/wallet_store.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_sheet_kit.dart';
import 'farm_state.dart';

/// Zincirin bir adımı: [recipe] ürününden [need] adet gerekiyor, [have] var.
@immutable
class ChainStep {
  const ChainStep(this.recipe, this.need, this.have);
  final FarmRecipe recipe;
  final int need, have;

  int get missing => need > have ? need - have : 0;

  /// Eksiği kapatacak iş sayısı (hiç eksik yoksa istenen adet için).
  int get runs =>
      ((missing > 0 ? missing : need) + recipe.out - 1) ~/ recipe.out;
}

/// [good] ürününden [qty] adet için yapılacaklar, ilk işten son ürüne. Son
/// adım hep [good]; öncekiler yalnız ambarda eksik kalanlar. Tarifi olmayan
/// üründe (odun) boştur.
List<ChainStep> recipeChain(String good, int qty, int Function(String) have) {
  if (kFarmRecipeById[good] == null) return const [];
  final order = <String>[];
  void visit(String id) {
    if (order.contains(id)) return;
    kFarmRecipeById[id]!.inputs.keys.forEach(visit);
    order.add(id); // malzemeler ürünün önünde
  }

  visit(good);
  final need = {good: qty};
  final steps = <ChainStep>[];
  // Ürünü malzemelerinden önce işle: aynı malzemenin ihtiyacı toplansın.
  for (final id in order.reversed) {
    final n = need[id];
    if (n == null) continue;
    final step = ChainStep(kFarmRecipeById[id]!, n, have(id));
    if (step.missing == 0 && id != good) continue;
    steps.add(step);
    if (step.missing == 0) break;
    for (final e in step.recipe.inputs.entries) {
      need[e.key] = (need[e.key] ?? 0) + e.value * step.runs;
    }
  }
  return steps.reversed.toList();
}

/// Ürüne dokununca açılan küçük kart.
Future<void> showRecipeChain(BuildContext context, String good, int qty) {
  if (kFarmRecipeById[good] == null) return Future.value();
  return showDialog<void>(
      context: context,
      barrierColor: const Color(0x66000000),
      builder: (ctx) => Dialog(
          backgroundColor: kFarmCream,
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xffb07a4c), width: 3)),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: farmTheme(
                      ctx,
                      ListenableBuilder(
                          listenable: Listenable.merge([
                            FarmStore.instance.state,
                            WalletStore.instance.inventory
                          ]),
                          builder: (_, __) => _Chain(good, qty)))))));
}

class _Chain extends StatelessWidget {
  const _Chain(this.good, this.qty);
  final String good;
  final int qty;

  @override
  Widget build(BuildContext context) {
    final s = FarmStore.instance.state.value;
    final placed = {
      for (final i in WalletStore.instance.inventory.value)
        if (i.placed) i.kind,
    };
    final steps = recipeChain(good, qty, s.have);
    final enough = s.have(good) >= qty;
    // Ekin ve meyveler tek kartta; ürünün kendisi hamsa kendi kartında.
    final raw = [
      for (final st in steps)
        if (st.recipe.inputs.isEmpty && st.recipe.output != good) st
    ];
    final made = [
      for (final st in steps)
        if (!raw.contains(st)) st
    ];
    final first = raw.isEmpty ? 1 : 2;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            FarmIcon(good, size: 36),
            const SizedBox(width: 8),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(kFarmGoodById[good]!.label,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(
                      enough
                          ? 'Ambarda hazır: ${s.have(good)}/$qty'
                          : 'Ambarda ${s.have(good)}/$qty',
                      style: TextStyle(
                          fontSize: 13, color: enough ? kFarmLeaf : kFarmRed)),
                ])),
            IconButton(
                tooltip: 'Kapat',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: kFarmInk)),
          ]),
          if (raw.isNotEmpty) _RawCard(raw, placed),
          for (final (i, step) in made.indexed)
            _StepCard(
                number: steps.length > 1 ? i + first : null,
                step: step,
                state: s,
                built: placed.contains(step.recipe.building)),
        ]);
  }
}

const _missing = TextStyle(fontSize: 12.5, color: kFarmRed);

/// Bahçeden toplanacak ekin ve meyveler.
class _RawCard extends StatelessWidget {
  const _RawCard(this.steps, this.placed);
  final List<ChainStep> steps;
  final Set<String> placed;

  @override
  Widget build(BuildContext context) {
    final absent = {
      for (final s in steps)
        if (!placed.contains(s.recipe.building))
          gardenKind(s.recipe.building)?.label ?? 'Yapı',
    };
    return farmCard(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text.rich(TextSpan(children: [
            TextSpan(text: '1. ', style: TextStyle(color: kFarmSoft)),
            TextSpan(
                text: 'Yetiştir ve topla',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ])),
          const SizedBox(height: 4),
          Wrap(spacing: 10, runSpacing: 4, children: [
            for (final s in steps)
              Row(mainAxisSize: MainAxisSize.min, children: [
                FarmIcon(s.recipe.output, size: 26),
                const SizedBox(width: 3),
                Text('×${s.missing}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
          ]),
          if (absent.isNotEmpty)
            Text('${absent.join(', ')} henüz yok', style: _missing),
        ]),
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6));
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard(
      {required this.number,
      required this.step,
      required this.state,
      required this.built});
  final int? number;
  final ChainStep step;
  final FarmState state;
  final bool built;

  @override
  Widget build(BuildContext context) {
    final r = step.recipe;
    final place = gardenKind(r.building)?.label ?? 'Yapı';
    const arrow = Padding(
        padding: EdgeInsets.symmetric(horizontal: 2),
        child: Icon(Icons.arrow_right_alt, size: 20, color: kFarmSoft));
    return farmCard(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text.rich(TextSpan(children: [
            if (number != null)
              TextSpan(
                  text: '$number. ', style: const TextStyle(color: kFarmSoft)),
            TextSpan(
                text: kFarmGoodById[r.output]!.label,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            TextSpan(
                text: '  $place',
                style: const TextStyle(fontSize: 12.5, color: kFarmSoft)),
            if (!built) const TextSpan(text: '  henüz yok', style: _missing),
          ])),
          const SizedBox(height: 4),
          Row(children: [
            Expanded(
                child: r.inputs.isEmpty
                    ? Row(children: [
                        FarmUiIcon(r.isCrop ? 'seedBag' : 'water', size: 26),
                        const SizedBox(width: 6),
                        Flexible(
                            child: Text(
                                r.isCrop ? 'Tohum ek' : 'Kendiliğinden büyür',
                                style: const TextStyle(
                                    fontSize: 13, color: kFarmSoft))),
                      ])
                    : Wrap(spacing: 8, runSpacing: 4, children: [
                        for (final e in r.inputs.entries)
                          _Amount(e.key, state.have(e.key), e.value * step.runs)
                      ])),
            arrow,
            SizedBox.square(
                dimension: 40, child: KindSprite(r.building, fill: true)),
            arrow,
            Column(mainAxisSize: MainAxisSize.min, children: [
              FarmIcon(r.output, size: 30),
              Text('×${step.missing > 0 ? step.missing : step.need}',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.bold)),
            ]),
          ]),
        ]),
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6));
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.good, this.have, this.need);
  final String good;
  final int have, need;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        FarmIcon(good, size: 24),
        const SizedBox(width: 3),
        Text('$have/$need',
            style: TextStyle(
                color: have < need ? kFarmRed : kFarmLeaf,
                fontWeight: FontWeight.bold)),
      ]);
}
