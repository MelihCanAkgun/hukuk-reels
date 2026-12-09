import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/sfx_service.dart';
import '../../core/widgets/pixel_text.dart';
import '../garden/garden_growth.dart';
import '../garden/garden_shop_kinds.dart';
import '../garden/garden_time.dart';
import 'bag_sheet.dart';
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
const _font = 'PixelifySans';

/// ShopItem.seasons dizini (0 ilkbahar … 3 kış).
int shopSeason(GardenSeason s) => switch (s) {
      GardenSeason.spring => 0,
      GardenSeason.summer => 1,
      GardenSeason.autumn => 2,
      GardenSeason.winter => 3,
    };

const _seasonNames = ['İlkbaharda', 'Yazın', 'Sonbaharda', 'Kışın'];

/// Bu mevsim satılıyor mu?
bool onSale(ShopItem i, [DateTime? now]) =>
    i.seasons == null ||
    i.seasons!
        .contains(shopSeason(GardenTime.at(now ?? DateTime.now()).season));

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
  var _cat = ShopCategory.values.first;

  List<ShopItem> get _items => [
        for (final i in kShopItems)
          if (i.category == _cat) i
      ];

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF8FBF6A),
      body: Column(children: [
        _Header(top: pad.top, onClose: () => Navigator.of(context).pop()),
        _tabs(),
        Expanded(
          child: LayoutBuilder(builder: (context, c) {
            final cols = (c.maxWidth / 150).floor().clamp(2, 6);
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: .78),
              itemCount: _items.length,
              itemBuilder: (context, i) =>
                  _ItemCard(item: _items[i], onTap: () => _confirm(_items[i])),
            );
          }),
        ),
        _footer(pad.bottom),
      ]),
    );
  }

  Widget _tabs() => Container(
        height: 46,
        color: _woodDark,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          children: [
            for (final c in ShopCategory.values)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () => setState(() => _cat = c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c == _cat ? _paper : _wood,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: _ink, width: 2),
                    ),
                    child: Text(c.label,
                        style: TextStyle(
                            fontFamily: _font,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c == _cat ? _ink : _paper)),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _footer(double bottom) => Container(
        padding: EdgeInsets.fromLTRB(12, 8, 12, 8 + bottom),
        color: _woodDark,
        child: Row(children: [
          Expanded(
            child: ValueListenableBuilder<List<InventoryItem>>(
              valueListenable: WalletStore.instance.inventory,
              builder: (context, inv, _) {
                final n = inv.where((i) => !i.placed).length;
                return _WoodButton(
                  label: 'ÇANTA ($n)',
                  onTap: () => showBag(context, onPlace: widget.onPlace),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          _WoodButton(label: 'KUMBARA', onTap: () => _history(context)),
        ]),
      );

  Future<void> _confirm(ShopItem item) async {
    final bought = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _BuySheet(item: item),
    );
    if (bought != null && bought > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: _woodDark,
        duration: const Duration(seconds: 2),
        // Alt çubuğun (ÇANTA, KUMBARA) üstünde dursun, düğmeleri kapatmasın.
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 76),
        content: Text(
            bought > 1
                ? '$bought × ${shopName(item)} çantana eklendi'
                : '${shopName(item)} çantana eklendi',
            style: const TextStyle(fontFamily: _font, color: _paper)),
      ));
    }
  }

  void _history(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: _paper,
        builder: (_) => ValueListenableBuilder<List<WalletEntry>>(
          valueListenable: WalletStore.instance.history,
          builder: (context, h, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Center(child: PixelText('ORTAK KUMBARA', px: 2.5)),
              const SizedBox(height: 4),
              ValueListenableBuilder<int>(
                valueListenable: WalletStore.instance.earnedToday,
                builder: (context, e, _) => Text(
                    'Bugün kazandığın: $e / $kEarnDailyCap',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: _font, color: _ink)),
              ),
              const SizedBox(height: 10),
              if (h.isEmpty)
                const Text('Henüz hareket yok. Oyunlarda altın topla!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: _font, color: _ink)),
              for (final e in h.take(30))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(
                        child: Text(_reason(e.reason),
                            style: const TextStyle(
                                fontFamily: _font, fontSize: 15, color: _ink))),
                    Text('${e.delta > 0 ? '+' : ''}${formatGold(e.delta)}',
                        style: TextStyle(
                            fontFamily: _font,
                            fontSize: 15,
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
    const games = {
      'subway': 'Subway Cat',
      'flappy': 'Flappy Cat',
      'tower': 'Kule',
      'yumak': 'Silly Yumak',
      'block': 'Block Blast',
      'battle': '1v1',
      'daily': 'Günlük hediye',
    };
    return switch (k) {
      'earn' => games[v] ?? v,
      'buy' => '${gardenKind(v)?.label ?? v} alındı',
      'sell' => '${gardenKind(v)?.label ?? v} satıldı',
      _ => r,
    };
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.top, required this.onClose});
  final double top;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: top + 86,
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _AwningPainter())),
          Positioned(
            top: top + 8,
            left: 8,
            child: _WoodButton(label: '✕', onTap: onClose, square: true),
          ),
          Positioned(
            top: top + 12,
            left: 0,
            right: 0,
            child: const Center(child: PixelText('PAZAR', px: 4)),
          ),
          Positioned(top: top + 12, right: 10, child: const GoldPill()),
        ]),
      );
}

/// Çizgili tente ve dalgalı saçak (mevsime göre renk).
class _AwningPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final season = GardenTime.at(DateTime.now()).season;
    final stripe = switch (season) {
      GardenSeason.winter => const Color(0xFF2F6FB0),
      GardenSeason.spring => const Color(0xFFE0789A),
      GardenSeason.summer => const Color(0xFFD9483B),
      GardenSeason.autumn => const Color(0xFFD9822B),
    };
    final p = Paint()..isAntiAlias = false;
    p.color = _woodDark;
    canvas.drawRect(Offset.zero & size, p);
    const sw = 24.0;
    final body = size.height - 14;
    for (var x = 0.0, i = 0; x < size.width; x += sw, i++) {
      p.color = i.isEven ? stripe : _paper;
      canvas.drawRect(Rect.fromLTWH(x, 0, sw, body), p);
      // Saçak: her şeridin altında yarım daire dilim.
      canvas.drawOval(Rect.fromLTWH(x, body - 9, sw, 18), p);
    }
    p.color = const Color(0x33000000);
    canvas.drawRect(Rect.fromLTWH(0, body - 4, size.width, 3), p);
  }

  @override
  bool shouldRepaint(_AwningPainter old) => false;
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.onTap});
  final ShopItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sale = onSale(item);
    return Semantics(
      button: true,
      label: '${shopName(item)}, ${item.price} altın',
      child: GestureDetector(
        onTap: sale ? onTap : null,
        child: Container(
          decoration: BoxDecoration(
            color: _paper,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _ink, width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x55000000), offset: Offset(0, 3))
            ],
          ),
          child: Stack(children: [
            Column(children: [
              Expanded(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  decoration: BoxDecoration(
                    color: const Color(0xFFBFE3A0),
                    borderRadius: BorderRadius.circular(4),
                    border: const Border(
                        bottom: BorderSide(color: _woodLight, width: 6)),
                  ),
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
                  // Tohum/fidan da olsa büyüyünce ne olacağı görünsün.
                  child: KindSprite(item.kind,
                      variant: item.variant ?? 0, fill: true, maxScale: 8),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 5, 6, 2),
                child: Text(shopName(item),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: _font,
                        fontSize: 14,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                        color: _ink)),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const GoldCoin(px: 1.5),
                  const SizedBox(width: 4),
                  Text(formatGold(item.price),
                      style: const TextStyle(
                          fontFamily: _font,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF8A5A00))),
                ]),
              ),
            ]),
            if (item.isNew && sale)
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                      color: const Color(0xFFD9483B),
                      borderRadius: BorderRadius.circular(3)),
                  child: const Text('YENİ',
                      style: TextStyle(
                          fontFamily: _font,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ),
            if (!sale)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                      color: const Color(0xAA2E2018),
                      borderRadius: BorderRadius.circular(4)),
                  alignment: Alignment.center,
                  child: Text('${_seasonNames[item.seasons!.first]}\ngelir',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontFamily: _font,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _paper)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _BuySheet extends StatefulWidget {
  const _BuySheet({required this.item});
  final ShopItem item;

  @override
  State<_BuySheet> createState() => _BuySheetState();
}

class _BuySheetState extends State<_BuySheet>
    with SingleTickerProviderStateMixin {
  late int _variant = widget.item.variant ?? 0;
  String? _error;
  var _busy = false;
  var _count = 1;
  Timer? _repeat;
  late final _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360));

  /// Altının yettiği en çok adet (en az 1, en çok [kMaxBuyCount]).
  int get _maxCount => (WalletStore.instance.gold.value ~/ widget.item.price)
      .clamp(1, kMaxBuyCount);

  void _step(int d) {
    final next = (_count + d).clamp(1, _maxCount);
    if (next == _count) return;
    SfxService.instance.garden('fence_tap', rate: d > 0 ? 1.25 : .9);
    setState(() {
      _count = next;
      _error = null;
    });
  }

  /// Basılı tutunca hızlanarak artar/azalır.
  void _hold(int d) {
    _repeat?.cancel();
    var n = 0;
    _repeat = Timer.periodic(const Duration(milliseconds: 90), (_) {
      if (++n > 3) _step(d * (n > 15 ? 5 : 1));
    });
  }

  void _release() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  void dispose() {
    _repeat?.cancel();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _buy() async {
    if (_busy) return;
    final item = widget.item;
    final gold = WalletStore.instance.gold.value;
    final total = item.price * _count;
    if (gold < total) {
      setState(() => _error =
          'Altın yetmiyor: ${formatGold(total - gold)} altın daha lazım.\nOyunlarda altın toplayabilirsin!');
      _shake.forward(from: 0);
      SfxService.instance.garden('fence_tap', rate: .7);
      return;
    }
    setState(() => _busy = true);
    final ok =
        await WalletStore.instance.buy(item, variant: _variant, count: _count);
    if (!mounted) return;
    if (ok) {
      SfxService.instance.garden('heart_pop');
      Navigator.of(context).pop(_count);
    } else {
      setState(() {
        _busy = false;
        _error = 'Satın alınamadı. İnternet bağlantını kontrol et.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final kind = gardenKind(item.kind)!;
    final grow = kGrowthSpecs[item.kind];
    final pickVariant = item.variant == null && kind.variants > 1;
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.translate(
          offset: Offset(
              8 * (1 - _shake.value) * (_shake.value * 20).remainder(2) -
                  4 * (_shake.isAnimating ? 1 : 0),
              0),
          child: child),
      child: Container(
        padding: EdgeInsets.fromLTRB(
            18, 16, 18, 16 + MediaQuery.paddingOf(context).bottom),
        decoration: const BoxDecoration(
          color: _paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          border: Border(top: BorderSide(color: _ink, width: 3)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFBFE3A0),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _ink, width: 2),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (grow != null) ...[
                        KindSprite(item.kind,
                            variant: _variant, stage: 0, scale: 8),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Text('→',
                              style: TextStyle(fontSize: 22, color: _ink)),
                        ),
                      ],
                      KindSprite(item.kind, variant: _variant, scale: 8),
                    ]),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(shopName(item),
              style: const TextStyle(
                  fontFamily: _font,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _ink)),
          if (grow != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                  '${grow.days.round()} günde büyür. Her gün sulamayı unutma; '
                  'sulanmazsa büyümesi durur.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: _font, fontSize: 14, color: _ink)),
            ),
          if (pickVariant) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (var v = 0; v < kind.variants; v++)
                GestureDetector(
                  onTap: () => setState(() => _variant = v),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: v == _variant
                          ? const Color(0xFFFFE08A)
                          : const Color(0xFFEADCC2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _ink, width: 2),
                    ),
                    child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Center(
                            child:
                                KindSprite(item.kind, variant: v, fill: true))),
                  ),
                ),
            ]),
          ],
          const SizedBox(height: 12),
          _CountStepper(
            count: _count,
            max: _maxCount,
            onStep: _step,
            onHold: _hold,
            onRelease: _release,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 15,
                      color: Color(0xFFB03A2E))),
            ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: _WoodButton(
                    label: 'VAZGEÇ',
                    onTap: () => Navigator.of(context).pop(0))),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: _WoodButton(
                label: 'SATIN AL · ${formatGold(item.price * _count)}',
                coin: true,
                primary: true,
                onTap: _buy,
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// Adet seçici: − 3 +  (basılı tutunca hızlanır).
class _CountStepper extends StatelessWidget {
  const _CountStepper(
      {required this.count,
      required this.max,
      required this.onStep,
      required this.onHold,
      required this.onRelease});
  final int count, max;
  final void Function(int d) onStep, onHold;
  final VoidCallback onRelease;

  Widget _key(String label, int d, bool enabled) => Semantics(
        button: true,
        enabled: enabled,
        label: d > 0 ? 'Bir tane daha' : 'Bir tane eksik',
        child: GestureDetector(
          onTap: enabled ? () => onStep(d) : null,
          onLongPressStart: enabled ? (_) => onHold(d) : null,
          onLongPressEnd: (_) => onRelease(),
          onLongPressCancel: onRelease,
          child: Opacity(
            opacity: enabled ? 1 : .35,
            child: Container(
              width: 52,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _wood,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _ink, width: 2),
                boxShadow: const [
                  BoxShadow(color: Color(0x66000000), offset: Offset(0, 3))
                ],
              ),
              child: Text(label,
                  style: const TextStyle(
                      fontFamily: _font,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: _paper)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _key('−', -1, count > 1),
        Container(
          width: 84,
          height: 44,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3D6),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: _ink, width: 2),
          ),
          child: Text('$count adet',
              style: const TextStyle(
                  fontFamily: _font,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _ink)),
        ),
        _key('+', 1, count < max),
        const SizedBox(width: 10),
        // Altının yettiği kadar.
        GestureDetector(
          onTap: count < max ? () => onStep(max - count) : null,
          child: Opacity(
            opacity: count < max ? 1 : .35,
            child: const Text('EN ÇOK',
                style: TextStyle(
                    fontFamily: _font,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    color: _ink)),
          ),
        ),
      ]);
}

class _WoodButton extends StatelessWidget {
  const _WoodButton(
      {required this.label,
      required this.onTap,
      this.square = false,
      this.coin = false,
      this.primary = false});
  final String label;
  final VoidCallback onTap;
  final bool square, coin, primary;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 44,
            width: square ? 44 : null,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(horizontal: square ? 0 : 12),
            decoration: BoxDecoration(
              color: primary ? const Color(0xFF3F8A3A) : _wood,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _ink, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0x66000000), offset: Offset(0, 3))
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (coin) ...[const GoldCoin(px: 1.5), const SizedBox(width: 6)],
              Flexible(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: _font,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _paper)),
              ),
            ]),
          ),
        ),
      );
}

/// Çanta ekranının da kullandığı tahta düğme.
Widget woodButton(String label, VoidCallback onTap, {bool primary = false}) =>
    _WoodButton(label: label, onTap: onTap, primary: primary);
