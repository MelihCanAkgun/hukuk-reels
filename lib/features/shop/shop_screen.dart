import 'dart:async';

import '../farm/farm_icon.dart';
import '../guide/guide_overlay.dart';
import '../farm/farm_rules.dart';
import '../farm/farm_state.dart';
import '../farm/farm_texts.dart';
import '../garden/garden_lands.dart';
import '../garden/garden_progress_api.dart';
import '../garden/garden_facing.dart';
import 'collectors.dart';
import 'gold_toast.dart';
import 'shop_categories.dart';
import 'upgrades.dart';

import 'package:flutter/material.dart';
import '../guide/kind_info.dart';

import '../../core/services/sfx_service.dart';
import 'sign_text.dart';
import '../garden/garden_growth.dart';
import '../garden/garden_shop_kinds.dart';
import '../garden/garden_time.dart';
import '../garden/garden_wood.dart';
import 'bag_sheet.dart';
import 'gold_amount.dart';
import 'gold_coin.dart';
import 'gold_pill.dart';
import 'kind_sprite.dart';
import 'shop_catalog.dart';
import 'shop_contract.dart';
import 'wallet_store.dart';

const _wood = Color(0xFF6B4226),
    _woodDark = Color(0xFF3E2414),
    _woodLight = Color(0xFF9A6A3E),
    _paper = Color(0xFFFFF4DE),
    _ink = Color(0xFF2E2018);
const _font = 'Alagard';

/// ShopItem.seasons dizini (0 ilkbahar … 3 kış).
int shopSeason(GardenSeason s) => switch (s) {
      GardenSeason.spring => 0,
      GardenSeason.summer => 1,
      GardenSeason.autumn => 2,
      GardenSeason.winter => 3,
    };

const _seasonNames = ['İlkbaharda', 'Yazın', 'Sonbaharda', 'Kışın'];

/// Bahçede görünen mevsim (ayarlardaki seçim; yoksa takvim).
GardenSeason _seasonNow([DateTime? now]) =>
    FarmStore.instance.state.value.settings.seasonAt(now ?? DateTime.now());

/// Bahçenin görünen mevsiminde satılıyor mu?
bool onSale(ShopItem i, [DateTime? now]) =>
    i.seasons == null || i.seasons!.contains(shopSeason(_seasonNow(now)));

/// Ürünün görünen adı: büyüyen türler fidan/tohum olarak satılır.
String shopName(ShopItem i) {
  final label = gardenKind(i.kind)?.label ?? i.kind;
  final g = kGrowthSpecs[i.kind];
  if (g == null) return label;
  return g.stages >= 4 ? '$label fidanı' : '$label tohumu';
}

/// Pazarı tam ekran açar. [onPlace]: çantadan "Bahçeye koy" seçilince.
Future<void> showShop(BuildContext context,
    {void Function(InventoryItem item)? onPlace}) {
  WalletStore.instance.refresh();
  return Navigator.of(context).push(MaterialPageRoute<void>(
      settings: const RouteSettings(name: 'shop'),
      builder: (_) => ShopScreen(onPlace: onPlace)));
}

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, this.onPlace});
  final void Function(InventoryItem item)? onPlace;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  ShopShelf? _cat;
  ShopSort _sort = ShopSort.ascending;
  final wallet = WalletStore.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'market'));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: _woodDark,
      body: SafeArea(
          child: ListenableBuilder(
              listenable: Listenable.merge([
                wallet.inventory,
                wallet.gold,
                _progress,
                FarmStore.instance.state
              ]),
              builder: (context, _) => LayoutBuilder(builder: (context, box) {
                    final season = _seasonNow();
                    // Geniş ekranda raflar solda, ürünlere daha çok yer.
                    final wide = box.maxWidth >= 600;
                    return Column(children: [
                      _header(context, season),
                      if (!wide) _shelfBar(),
                      Expanded(
                          child: Row(children: [
                        if (wide) _shelfColumn(),
                        Expanded(child: _goods(season)),
                      ])),
                    ]);
                  }))));

  Widget _header(BuildContext context, GardenSeason season) => SizedBox(
      height: 58,
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _AwningPainter(season))),
        Padding(
            padding: const EdgeInsets.fromLTRB(7, 3, 7, 11),
            child: LayoutBuilder(builder: (context, bar) {
              final narrow = bar.maxWidth < 346;
              return Row(children: [
                _WoodButton(
                    label: 'Kapat',
                    square: true,
                    onTap: () => Navigator.pop(context)),
                const SizedBox(width: 6),
                // Büyük yazıda düğme değil içindeki yazı küçülür.
                ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: narrow ? 76 : 112),
                    child: _WoodButton(
                        label:
                            'Çanta (${wallet.inventory.value.where((i) => !i.placed).length})',
                        onTap: () =>
                            showBag(context, onPlace: widget.onPlace))),
                // Kumbara çok doluysa dar ekranda tabelaya yer kalmaz.
                Expanded(
                    child: LayoutBuilder(
                        builder: (_, box) => box.maxWidth < 40
                            ? const SizedBox()
                            : Center(
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Container(
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 6),
                                        decoration: _frame(_woodDark),
                                        padding: const EdgeInsets.fromLTRB(
                                            9, 4, 9, 5),
                                        child: const SignText('Pazar',
                                            size: 26)))))),
                Tooltip(
                    message: 'Ortak kumbara',
                    child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: narrow ? 118 : 180),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: GoldPill(onTap: () => _history(context))))),
                const SizedBox(width: 6),
                Tooltip(
                    message: 'Altın nasıl kazanılır?',
                    child: _WoodButton(
                        label: '?',
                        square: true,
                        onTap: () => _goldInfo(context))),
              ]);
            }))
      ]));

  // ── Raflar ──

  Widget _shelfChoice(ShopShelf? c, {bool wide = false}) => _choice(
      active: c == _cat,
      wide: wide,
      onTap: () => setState(() => _cat = c),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox.square(
            dimension: 22,
            child: Center(child: KindSprite(c?.icon ?? 'crates', fill: true))),
        const SizedBox(width: 5),
        if (wide)
          Expanded(
              child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(c?.label ?? 'Hepsi')))
        else
          Text(c?.label ?? 'Hepsi')
      ]));

  Widget _sortChoice({bool wide = false}) => Tooltip(
      message: 'Sırala',
      child: _choice(
          active: false,
          wide: wide,
          onTap: () => setState(() => _sort =
              ShopSort.values[(_sort.index + 1) % ShopSort.values.length]),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.swap_vert, size: 18, color: _paper),
            const SizedBox(width: 2),
            Flexible(
                child:
                    FittedBox(fit: BoxFit.scaleDown, child: Text(_sort.label))),
          ])));

  /// Dar ekranda yatay kayan raf şeridi.
  Widget _shelfBar() => SizedBox(
      height: 44,
      child: Row(children: [
        Expanded(
            child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(6, 2, 0, 6),
                children: [
              for (final c in <ShopShelf?>[null, ...ShopShelf.values])
                _shelfChoice(c)
            ])),
        Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 4),
            child: _sortChoice()),
      ]));

  /// Geniş ekranda soldaki raf sütunu.
  Widget _shelfColumn() => SizedBox(
      width: 158,
      child: Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(7, 6, 3, 6),
            child: _sortChoice(wide: true)),
        Expanded(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(7, 0, 3, 8),
                children: [
              for (final c in <ShopShelf?>[null, ...ShopShelf.values])
                Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _shelfChoice(c, wide: true))
            ])),
      ]));

  // ── Ürünler ──

  Widget _goods(GardenSeason season) {
    final now = shopSeason(season);
    final sections = shopSections(kShopItems, _cat, _sort, season: now);
    return ColoredBox(
        color: const Color(0xFF8DAF62),
        child: LayoutBuilder(
            builder: (context, c) => CustomScrollView(
                    key: ValueKey((_cat, _sort)),
                    primary: false,
                    slivers: [
                      for (final s in sections) ...[
                        SliverToBoxAdapter(child: _sectionTitle(s, now)),
                        SliverPadding(
                            padding: const EdgeInsets.fromLTRB(9, 0, 9, 6),
                            sliver: SliverGrid.builder(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: (c.maxWidth / 145)
                                            .floor()
                                            .clamp(2, 8),
                                        mainAxisExtent: 190,
                                        mainAxisSpacing: 10,
                                        crossAxisSpacing: 8),
                                itemCount: s.items.length,
                                itemBuilder: (context, index) {
                                  final item = s.items[index];
                                  return _ItemCard(
                                      item: item,
                                      gold: wallet.gold.value,
                                      inventory: wallet.inventory.value,
                                      onTap: () => _confirm(item));
                                })),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 8)),
                    ])));
  }

  /// Bölümün tahta levhası: "Hayvanlar · Yemle, ürününü al". Bütün raflar
  /// bir aradayken rafın adı da yazar.
  Widget _sectionTitle(ShopSection s, int season) {
    final g = s.group;
    final open = s.items.any((i) => i.seasons?.contains(season) ?? false);
    return Semantics(
        header: true,
        child: Container(
            margin: const EdgeInsets.fromLTRB(9, 9, 9, 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: _frame(_wood),
            child: Row(children: [
              SizedBox.square(
                  dimension: 26,
                  child: Center(
                      child: KindSprite(s.items.first.kind,
                          variant: s.items.first.variant ?? 0, fill: true))),
              const SizedBox(width: 8),
              Expanded(
                  child: Text.rich(
                      TextSpan(children: [
                        if (_cat == null)
                          TextSpan(
                              text: '${g.shelf.label} › ',
                              style: _type(15, const Color(0xFFE8C89A))),
                        TextSpan(text: g.label, style: _type(17, _paper)),
                        TextSpan(
                            text: open ? '  Şimdi satışta' : '  ${g.note}',
                            style: _type(
                                13,
                                open
                                    ? const Color(0xFFFFD36A)
                                    : const Color(0xFFE8C89A))),
                      ]),
                      maxLines: 2)),
            ])));
  }

  Future<void> _confirm(ShopItem item) async {
    final bought = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => ShopDetail(item: item));
    if (mounted && bought != null && bought > 0) {
      GoldToast.show(context, 0, purchased: bought);
    }
  }

  void _goldInfo(BuildContext context) => showDialog<void>(
      context: context,
      builder: (d) => Dialog(
          backgroundColor: _paper,
          insetPadding: const EdgeInsets.all(14),
          child: Container(
              width: 346,
              padding: const EdgeInsets.all(14),
              decoration: _frame(_paper),
              child: SingleChildScrollView(
                  child: DefaultTextStyle(
                      style: _type(15),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Row(children: [
                          const GoldCoin(px: 2),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Text('Altın nasıl kazanılır?',
                                  style: _type(18))),
                          IconButton(
                              tooltip: 'Kapat',
                              onPressed: () => Navigator.pop(d),
                              icon: const Icon(Icons.close, color: _ink))
                        ]),
                        const GoldText(
                            'Oyunlar · Kişi başı günde en çok $kEarnDailyCap altın',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 6),
                        Container(
                            decoration: _frame(const Color(0xFFFFE7AD)),
                            padding: const EdgeInsets.all(8),
                            child: Column(children: [
                              Text('Oyun başına en fazla',
                                  style: _type(13, _wood)),
                              for (final s in EarnSource.values)
                                if (s != EarnSource.daily)
                                  Row(children: [
                                    Expanded(child: Text(_games[s.name]!)),
                                    Text('${kEarnMaxPerEvent[s]}'),
                                    const SizedBox(width: 4),
                                    const GoldCoin(px: 1.3)
                                  ])
                            ])),
                        const SizedBox(height: 8),
                        GoldText(
                            'İlk açılış hediyesi · Günde ${kEarnMaxPerEvent[EarnSource.daily]} altın'),
                        const GoldText(
                            'Bal ve meyve · Günde toplam $kCollectDailyCap altın',
                            textAlign: TextAlign.center),
                        const GoldText(
                            'Çiftlik · Ortak, günde en çok $kFarmGoldDailyCap altın',
                            textAlign: TextAlign.center),
                        const Text('Görev ve rozet ödülleri · Sınırsız',
                            textAlign: TextAlign.center),
                        Text('Hediye ve ortak hasat oyun sınırına dahil değil.',
                            style: _type(12, _wood),
                            textAlign: TextAlign.center)
                      ]))))));

  void _history(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: _paper,
        builder: (_) => ValueListenableBuilder<List<WalletEntry>>(
          valueListenable: WalletStore.instance.history,
          builder: (context, h, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Center(child: SignText('Ortak kumbara')),
              const SizedBox(height: 4),
              ValueListenableBuilder<int>(
                valueListenable: WalletStore.instance.earnedToday,
                builder: (context, e, _) => GoldText(
                    'Bugün kazandığın: $e/$kEarnDailyCap altın',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: _font,
                        fontFamilyFallback: ['Inter'],
                        color: _ink)),
              ),
              const SizedBox(height: 10),
              if (h.isEmpty)
                const Text('Henüz hareket yok. Oyunlarda altın topla!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: _font,
                        fontFamilyFallback: ['Inter'],
                        color: _ink)),
              for (final e in h.take(30))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(
                        child: Text(_reason(e.reason),
                            style: const TextStyle(
                                fontFamily: _font,
                                fontFamilyFallback: ['Inter'],
                                fontSize: 16,
                                color: _ink))),
                    Text('${e.delta > 0 ? '+' : ''}${formatGold(e.delta)}',
                        style: TextStyle(
                            fontFamily: _font,
                            fontFamilyFallback: const ['Inter'],
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: e.delta >= 0
                                ? const Color(0xFF2F7A2F)
                                : const Color(0xFFB03A2E))),
                    const SizedBox(width: 4),
                    const GoldCoin(px: 1.5),
                  ]),
                ),
            ],
          ),
        ),
      );

  static String _reason(String r) {
    final (k, v) = switch (r.split(':')) {
      [final a, final b] => (a, b),
      _ => (r, ''),
    };

    return switch (k) {
      'reward' when v == 'glevel' => 'Bahçe seviyesi ödülü',
      'reward' when v == 'quest' => 'Görev ödülü',
      'reward' when v == 'balloon' => 'Balon ikramiyesi',
      'gift' => 'Kasa hediyesi',
      'earn' => _games[v] ?? 'Oyun',
      'land' => '${kGardenLandById[v]?.label ?? 'Arazi'} alındı',
      'buy' => '${gardenKind(v)?.label ?? v} alındı',
      'sell' => '${gardenKind(v)?.label ?? v} satıldı',
      'upgrade' => '${gardenKind(v)?.label ?? v} yükseltildi',
      'collect' => '${gardenKind(v)?.label ?? v} hasadı',
      'rush' => '${gardenKind(v)?.label ?? v} hızlandırıldı',
      'cut' => kCutTrees.contains(v) ? 'Ağaç kesme' : 'Temizlik',
      'craft' => 'Marangoz: ${gardenKind(v)?.label ?? v}',
      'farm' => switch (v) {
          'order' => 'Sipariş teslim edildi',
          'sell' => 'Ambardan satış',
          'seed' => 'Tohum alındı',
          'visitor' => 'Ziyaretçi',
          'balloon' => 'Balon',
          'rush' => 'Hızlandırma',
          'merchant' => 'Tüccardan alışveriş',
          _ => 'Çiftlik',
        },
      _ => 'Kumbara hareketi',
    };
  }
}

const _games = {
  'subway': 'Subway Cat',
  'flappy': 'Flappy Cat',
  'tower': 'Kule',
  'yumak': 'Silly Yumak',
  'block': 'Block Blast',
  'battle': '1v1',
  'daily': 'Günlük hediye',
};

/// Çizgili tente ve dalgalı saçak (mevsime göre renk).
class _AwningPainter extends CustomPainter {
  _AwningPainter(this.season);
  final GardenSeason season;

  @override
  void paint(Canvas canvas, Size size) {
    final stripe = switch (season) {
      GardenSeason.winter => const Color(0xFF2F6FB0),
      GardenSeason.spring => const Color(0xFFE0789A),
      GardenSeason.summer => const Color(0xFFD9483B),
      GardenSeason.autumn => const Color(0xFFD9822B),
    };
    final p = Paint()..isAntiAlias = false;
    p.color = _woodDark;
    canvas.drawRect(Offset.zero & size, p);
    // Tente ekranın iki kenarına kadar uzanır (çentiğin yanında boşluk
    // kalmaz).
    const sw = 24.0, over = 6;
    final body = size.height - 14;
    for (var x = -sw * over, i = 0; x < size.width + sw * over; x += sw, i++) {
      p.color = i.isEven ? stripe : _paper;
      canvas.drawRect(Rect.fromLTWH(x, 0, sw, body), p);
      // Saçak: her şeridin altında yarım daire dilim.
      canvas.drawOval(Rect.fromLTWH(x, body - 9, sw, 18), p);
    }
    p.color = const Color(0x33000000);
    canvas.drawRect(
        Rect.fromLTWH(-sw * over, body - 4, size.width + sw * over * 2, 3), p);
  }

  @override
  bool shouldRepaint(_AwningPainter old) => old.season != season;
}

TextStyle _type(double size, [Color color = _ink]) => TextStyle(
    fontFamily: _font,
    fontFamilyFallback: const ['Inter'],
    fontWeight: FontWeight.w700,
    fontSize: size,
    color: color,
    height: 1.15);
BoxDecoration _frame(Color color) => BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: _ink, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x66411B0C), offset: Offset(0, 3))
        ]);
Widget _choice(
        {required bool active,
        required VoidCallback onTap,
        required Widget child,
        bool wide = false}) =>
    Semantics(
        button: true,
        selected: active,
        child: GestureDetector(
            onTap: onTap,
            child: Container(
                height: 36,
                constraints: const BoxConstraints(minWidth: 36),
                width: wide ? double.infinity : null,
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: _frame(active ? const Color(0xFFFFD36A) : _wood),
                child: Center(
                    widthFactor: 1,
                    child: DefaultTextStyle(
                        style: _type(15, active ? _ink : _paper),
                        child: child)))));
String _rate(String kind, int level) =>
    'Saatte ${produceRate(kind, level).toString().replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',')} altın';

final _progress = GardenProgressStore.instance.progress;

({int remaining, String? reason, bool locked}) _availability(
    String kind, List<InventoryItem> inventory) {
  final level = _progress.value.level;
  final unlock = kFarmKindUnlock[kind] ?? 1;
  final limit = farmKindLimit(kind, level);
  final remaining = limit - inventory.where((i) => i.kind == kind).length;
  final locked = level < unlock;
  return (
    remaining: remaining,
    locked: locked,
    reason: locked
        ? 'Bahçe Sv $unlock'
        : remaining <= 0
            ? 'En çok $limit'
            : null
  );
}

class _ItemCard extends StatelessWidget {
  const _ItemCard(
      {required this.item,
      required this.gold,
      required this.inventory,
      required this.onTap});
  final ShopItem item;
  final int gold;
  final List<InventoryItem> inventory;
  final VoidCallback onTap;

  Widget badge(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      child: Text(text, style: _type(13, Colors.white)));

  @override
  Widget build(BuildContext context) {
    final sale = onSale(item), useful = isUseful(item.kind);
    final stock = _availability(item.kind, inventory);
    final missing = item.price - gold;
    final owned = inventory.where((i) =>
        i.kind == item.kind &&
        (item.variant == null || item.variant == i.variant));
    final bag = owned.where((i) => !i.placed).length,
        garden = owned.length - bag;
    return Semantics(
        button: true,
        label: '${shopName(item)}, ${item.price} altın',
        child: GestureDetector(
            key: ValueKey(item.id),
            onTap: onTap,
            child: Container(
                decoration: _frame(stock.locked
                    ? const Color(0xFF8F8C88)
                    : stock.reason == null && sale && missing <= 0
                        ? _paper
                        : const Color(0xFFE1D4BE)),
                padding: const EdgeInsets.all(5),
                child: Column(children: [
                  Expanded(
                      child: Container(
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: stock.locked
                                      ? const [
                                          Color(0xFF77767A),
                                          Color(0xFF5C5B60)
                                        ]
                                      : stock.reason == null &&
                                              sale &&
                                              missing <= 0
                                          ? const [
                                              Color(0xFFFFE9AC),
                                              Color(0xFFC9E9A2),
                                              Color(0xFFA1CC77)
                                            ]
                                          : const [
                                              Color(0xFFE7DDC7),
                                              Color(0xFFB4BCA1)
                                            ]),
                              border: const Border(
                                  bottom:
                                      BorderSide(color: _woodLight, width: 4))),
                          child: Stack(children: [
                            Positioned.fill(
                                top: 17,
                                bottom: bag + garden > 0 ? 17 : 3,
                                child: Center(
                                    child: _shade(
                                        stock.locked,
                                        KindSprite(item.kind,
                                            variant: item.variant ?? 0,
                                            fill: true)))),
                            if (stock.locked)
                              const Positioned(
                                  right: 2, bottom: 2, child: _LockSeal()),
                            Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: _badges([
                                  if (stock.locked)
                                    badge('Kilitli', const Color(0xFF3A393D))
                                  else if (useful)
                                    badge('İşe yarar', const Color(0xFF2F6B3C))
                                  else
                                    badge('Süs', const Color(0xFF8A6A48)),
                                  if (item.seasons != null)
                                    badge(
                                        sale
                                            ? 'Mevsimi'
                                            : '${_seasonNames[item.seasons!.first]} satılır',
                                        const Color(0xFF3B6A98))
                                  else if (item.isNew && !stock.locked)
                                    badge('Yeni', const Color(0xFFAD4025)),
                                ])),
                            if (bag + garden > 0)
                              Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: _badges([
                                    if (bag > 0)
                                      badge('Çantada $bag',
                                          const Color(0xFF33614B)),
                                    if (garden > 0)
                                      badge('Bahçede $garden', _wood)
                                  ])),
                          ]))),
                  SizedBox(
                      height: 23,
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(shopName(item),
                              style:
                                  _type(16, stock.locked ? _lockInk : _ink)))),
                  SizedBox(
                      height: 30,
                      child: Center(
                          child: Text(kindPurpose(item.kind),
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              textScaler: TextScaler.noScaling,
                              style: _type(
                                  13,
                                  stock.locked
                                      ? _lockInk
                                      : useful
                                          ? const Color(0xFF2F6B3C)
                                          : const Color(0xFF7A5638))))),
                  const SizedBox(height: 2),
                  Container(
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                          color: stock.locked
                              ? const Color(0xFF3A393D)
                              : stock.reason == null && sale && missing <= 0
                                  ? const Color(0xFFFFD466)
                                  : const Color(0xFFF8E9CE),
                          borderRadius: BorderRadius.circular(4)),
                      alignment: Alignment.center,
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            if (stock.reason case final reason?)
                              Text(reason,
                                  style: _type(
                                      15,
                                      stock.locked
                                          ? const Color(0xFFF1E6CF)
                                          : _wood)),
                            if (stock.reason == null) ...[
                              const GoldCoin(px: 1.6),
                              const SizedBox(width: 4),
                              Text(formatGold(item.price), style: _type(16)),
                            ],
                            if (stock.reason == null && (!sale || missing > 0))
                              Text(
                                  !sale
                                      ? ' · Kapalı'
                                      : ' · ${formatGold(missing)} eksik',
                                  style: _type(13, const Color(0xFF993321)))
                          ])))
                ]))));
  }

  static const _lockInk = Color(0xFF3A393D);

  /// Kilitli eşyanın resmi renksiz ve silik durur.
  static Widget _shade(bool locked, Widget child) => !locked
      ? child
      : ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .30, .59, .11, 0, 0, //
            .30, .59, .11, 0, 0, //
            .30, .59, .11, 0, 0, //
            0, 0, 0, .62, 0,
          ]),
          child: child);

  static Widget _badges(List<Widget> children) => FittedBox(
      alignment: Alignment.topLeft,
      fit: BoxFit.scaleDown,
      child: Row(children: [
        for (final (i, w) in children.indexed) ...[
          if (i > 0) const SizedBox(width: 2),
          w
        ]
      ]));
}

/// Kilitli eşyanın köşesindeki asma kilit.
class _LockSeal extends StatelessWidget {
  const _LockSeal();
  @override
  Widget build(BuildContext context) => Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: const Color(0xFFF1E6CF),
          shape: BoxShape.circle,
          border: Border.all(color: _ink, width: 2)),
      child: const FarmUiIcon('lock', size: 22));
}

class ShopDetail extends StatefulWidget {
  const ShopDetail({super.key, required this.item});
  final ShopItem item;
  @override
  State<ShopDetail> createState() => _ShopDetailState();
}

class _ShopDetailState extends State<ShopDetail> {
  late int _variant = widget.item.variant ?? 0;
  int _index = 0, _level = 1, _count = 1;
  bool _busy = false, _failed = false;

  Future<void> _buy(int count) async {
    final item = widget.item;
    final stock =
        _availability(item.kind, WalletStore.instance.inventory.value);
    if (_busy ||
        stock.reason != null ||
        count > stock.remaining ||
        !onSale(item) ||
        WalletStore.instance.gold.value < item.price * count) {
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok =
        await WalletStore.instance.buy(item, variant: _variant, count: count);
    if (!mounted) return;
    if (ok) {
      SfxService.instance.garden('heart_pop');
      Navigator.pop(context, count);
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  Widget _preview() {
    final item = widget.item;
    final cycle = facingCycle(item.kind);
    Widget arrow(int step) => IconButton(
        tooltip: step < 0 ? 'Sola döndür' : 'Sağa döndür',
        onPressed: () =>
            setState(() => _index = (_index + step) % cycle.length),
        icon: Icon(step < 0 ? Icons.chevron_left : Icons.chevron_right,
            color: _woodDark));
    return Container(
        height: 178,
        decoration: _frame(const Color(0xFFC4DE95)),
        child: Row(children: [
          if (cycle.length > 1) arrow(-1),
          Expanded(
              child: Center(
                  child: KindSprite(item.kind,
                      variant: _variant,
                      dir: cycle[_index],
                      level: _level,
                      fill: true,
                      maxScale: 12))),
          if (cycle.length > 1) arrow(1)
        ]));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([
          _progress,
          WalletStore.instance.inventory,
          FarmStore.instance.state, // mevsimi eşi değiştirebilir
        ]),
        builder: (context, _) => _detail(context),
      );

  Widget _detail(BuildContext context) {
    final stock =
        _availability(widget.item.kind, WalletStore.instance.inventory.value);
    final quantities = <int>{
      1,
      5,
      10,
      if (widget.item.kind == kCropPlot) stock.remaining,
    }.where((n) => n > 0 && n <= kMaxBuyCount && n <= stock.remaining).toList()
      ..sort();
    final count = quantities.contains(_count) ? _count : 1;
    final item = widget.item;
    final kind = gardenKind(item.kind)!;
    final grow = kGrowthSpecs[item.kind];
    final tiered = kUpgradableKinds.contains(item.kind);
    var duration = Duration.zero;
    for (var i = 2; i <= _level; i++) {
      duration += upgradeDuration(item.kind, item.price, i);
    }
    final total = item.price * count;
    final controls = Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
            child: Text(shopName(item),
                textAlign: TextAlign.center, style: _type(20))),
        KindInfoButton(
            onTap: () => showKindInfo(context, item.kind, level: _level))
      ]),
      Text(
          switch (farmUseText(item.kind)) {
            final use? => 'Ne işe yarar? $use',
            _ when isUseful(item.kind) => '${kindPurpose(item.kind)}.',
            _ => 'Süs · ${kindPurpose(item.kind)}.',
          },
          textAlign: TextAlign.center,
          style: _type(15, _wood)),
      if (grow != null)
        Text('${grow.days.round()} gün · Her gün sula',
            style: _type(15, _wood)),
      if (item.variant == null && kind.variants > 1)
        Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(runSpacing: 5, children: [
              for (var v = 0; v < kind.variants; v++)
                _choice(
                    active: v == _variant,
                    onTap: () => setState(() => _variant = v),
                    child: SizedBox.square(
                        dimension: 28,
                        child: Center(
                            child:
                                KindSprite(item.kind, variant: v, fill: true))))
            ])),
      if (tiered) ...[
        const SizedBox(height: 7),
        Wrap(
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Seviye  ', style: _type(15)),
              for (var i = 1; i <= kMaxItemLevel; i++)
                _choice(
                    active: i == _level,
                    onTap: () => setState(() => _level = i),
                    child: Text('$i'))
            ]),
        const SizedBox(height: 6),
        GoldText(
            'Toplam ${formatGold(investedIn(item.price, _level))} altın · ${formatUpgradeTime(duration)}',
            style: _type(15, _wood))
      ],
      if (kProducers.containsKey(item.kind))
        GoldText(
            '${_rate(item.kind, _level)} · Depo ${storeCap(item.kind, _level)} altın',
            style: _type(15, const Color(0xFF33614B))),
      if (item.price <= 60 && stock.reason == null && stock.remaining > 1)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child:
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('Adet  ', style: _type(15)),
              for (final n in quantities)
                _choice(
                    active: n == count,
                    onTap: () => setState(() => _count = n),
                    child: Text('×$n'))
            ])),
      const SizedBox(height: 10),
      ValueListenableBuilder(
          valueListenable: WalletStore.instance.gold,
          builder: (context, gold, _) {
            final sale = onSale(item);
            final enabled =
                stock.reason == null && sale && gold >= total && !_busy;
            return Column(children: [
              if (stock.reason == null && (!sale || gold < total || _failed))
                GoldText(
                    !sale
                        ? '${_seasonNames[item.seasons!.first]} satışta'
                        : gold < total
                            ? '${formatGold(total - gold)} altın eksik'
                            : 'Satın alınamadı. Tekrar dene.',
                    style: _type(15, const Color(0xFF983525))),
              Row(children: [
                _WoodButton(
                    label: 'Kapat',
                    square: true,
                    onTap: () => Navigator.pop(context)),
                const SizedBox(width: 6),
                Expanded(
                    child: _WoodButton(
                        label: stock.reason ??
                            (_busy
                                ? 'Alınıyor…'
                                : '${tiered ? 'Sv 1 · ' : ''}Satın al · ${formatGold(total)}'),
                        locked: stock.locked,
                        coin: stock.reason == null,
                        primary: true,
                        onTap: enabled ? () => _buy(count) : null))
              ])
            ]);
          })
    ]);
    return PopScope(
        canPop: !_busy,
        child: AbsorbPointer(
            absorbing: _busy,
            child: SafeArea(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Container(
                        decoration: _frame(_paper),
                        padding: const EdgeInsets.all(12),
                        child: SingleChildScrollView(
                            child: LayoutBuilder(
                                builder: (context, c) => c.maxWidth >= 464
                                    ? Row(children: [
                                        Expanded(flex: 4, child: _preview()),
                                        const SizedBox(width: 12),
                                        Expanded(flex: 6, child: controls)
                                      ])
                                    : Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                            _preview(),
                                            const SizedBox(height: 8),
                                            controls
                                          ]))))))));
  }
}

class _WoodButton extends StatelessWidget {
  const _WoodButton(
      {required this.label,
      required this.onTap,
      this.square = false,
      this.coin = false,
      this.locked = false,
      this.primary = false});
  final String label;
  final VoidCallback? onTap;
  final bool square, coin, primary, locked;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        enabled: onTap != null,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 40,
            width: square ? 40 : null,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: square ? 0 : 8),
            decoration: BoxDecoration(
              color: onTap == null
                  ? const Color(0xFF766D60)
                  : primary
                      ? const Color(0xFF3F8A3A)
                      : _wood,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _ink, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0x66000000), offset: Offset(0, 3))
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (locked) const FarmUiIcon('lock', size: 18),
              if (coin) ...[const GoldCoin(px: 1.5), const SizedBox(width: 6)],
              if (square && label == 'Kapat')
                const Icon(Icons.close, color: _paper, size: 22)
              else
                Flexible(
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontFamily: _font,
                              fontFamilyFallback: ['Inter'],
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _paper))),
                ),
            ]),
          ),
        ),
      );
}

/// Çanta ekranının da kullandığı tahta düğme.
Widget woodButton(String label, VoidCallback onTap,
        {bool primary = false, bool coin = false}) =>
    _WoodButton(label: label, onTap: onTap, primary: primary, coin: coin);
