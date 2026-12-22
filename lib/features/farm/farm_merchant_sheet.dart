// Tüccar Cavit'in tezgâhı: eksik malzemeyi altınla satan gezgin satıcı.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/sfx_service.dart';
import '../garden/garden_audio.dart' show GardenAudio;
import '../garden/garden_farm_life_art.dart' show kMerchantWho, visitorPortrait;
import '../guide/guide_overlay.dart';
import '../shop/gold_amount.dart';
import '../shop/gold_coin.dart';
import '../shop/gold_pill.dart' show formatGold;
import '../shop/wallet_store.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_sheet_kit.dart';
import 'farm_state.dart';
import 'farm_visitor_sheet.dart'
    show farmPlayerName, farmPlayers, loadFarmPlayers;

const String kMerchantName = 'Tüccar Cavit';

/// Tüccarın tezgâhı; yoksa ne zaman döneceği.
Future<void> showMerchantSheet(BuildContext context) {
  unawaited(loadFarmPlayers());
  return farmSheet(
      context, 'merchant', kMerchantName, (_) => const _Merchant());
}

class _Merchant extends StatefulWidget {
  const _Merchant();
  @override
  State<_Merchant> createState() => _MerchantState();
}

class _MerchantState extends State<_Merchant> {
  final store = FarmStore.instance;
  final _barn = GlobalKey();
  final _icons = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'merchant'));
    });
  }

  Future<void> _buy(int trip, MerchantOffer o) async {
    final from = _centerOf(_icons[o.idx]);
    final r = await store.buyOffer(trip, o.idx);
    if (!mounted) return;
    if (r.error case final error?) return farmToast(context, error);
    SfxService.instance
        .garden('coins_pay', gain: GardenAudio.mix['coins_pay']!);
    final to = _centerOf(_barn);
    if (from == null || to == null || MediaQuery.disableAnimationsOf(context)) {
      farmToast(context,
          '${o.qty} ${kFarmGoodById[o.good]?.label ?? o.good} ambara kondu');
      return;
    }
    late final OverlayEntry entry;
    entry = OverlayEntry(
        builder: (_) => _FlyingGood(
            good: o.good, from: from, to: to, onDone: () => entry.remove()));
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  static Offset? _centerOf(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize
        ? box.localToGlobal(box.size.center(Offset.zero))
        : null;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([farmPlayers, WalletStore.instance.gold]),
      builder: (_, __) => FarmTick(
          stale: (s, now) {
            final m = s.merchant;
            return m != null && (m.here ? now >= m.until : now >= m.at);
          },
          builder: (_, now) => _body(store.state.value, now)));

  Widget _portrait(double size) => Container(
      decoration: BoxDecoration(
          color: kFarmTrack,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: kFarmLine, width: 2)),
      child: visitorPortrait(kMerchantWho, size: size));

  Widget _body(FarmState s, int now) {
    final m = s.merchant;
    return m != null && m.hereAt(now) ? _open(s, m, now) : _away(s, m, now);
  }

  // ── Yokken ──

  Widget _away(FarmState s, FarmMerchant? m, int now) {
    final (title, note) = !s.loaded
        ? ('Tezgâha bakılıyor…', '')
        : m == null
            ? s.settings.merchant
                ? (
                    'Cavit, bahçe Sv $kMerchantLevel olunca uğramaya başlar',
                    'Eksik malzemeyi altınla satar.'
                  )
                : (
                    'Cavit şimdilik uğramıyor',
                    'Bahçe ayarlarından yeniden çağırabilirsin.'
                  )
            : !m.here && m.at > now
                ? (
                    'Cavit ${farmTime(m.at - now)} sonra uğrar',
                    'Gelince tezgâhını bahçeye kurar.'
                  )
                : m.here
                    ? ('Cavit az önce toplandı', 'Yakında yine uğrar.')
                    : ('Cavit yolda, geldi geliyor…', '');
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(children: [
          _portrait(84),
          const SizedBox(height: 10),
          Text(title,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          if (note.isNotEmpty)
            Text(note,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: kFarmSoft)),
        ]));
  }

  // ── Tezgâh ──

  String _hello(FarmMerchant m) {
    if (m.offers.every((o) => o.sold)) {
      return 'Tezgâhta bir şey bırakmadınız, elinize sağlık!';
    }
    if (m.offers.any((o) => o.needed && !o.sold)) {
      return 'Tam aradığın şey bende. Taptaze!';
    }
    return const [
      'Buyur, tezgâh yeni açıldı!',
      'Hoş geldin! Bugün mallar bir harika.',
      'Bak bakalım, gönlün ne çeker?',
    ][m.trip % 3];
  }

  Widget _open(FarmState s, FarmMerchant m, int now) {
    final gold = WalletStore.instance.gold.value;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        _portrait(60),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_hello(m), style: const TextStyle(fontSize: 15)),
          const SizedBox(height: 4),
          Row(children: [
            const FarmUiIcon('clock', size: 16),
            const SizedBox(width: 4),
            Flexible(
                child: Text('${farmTime(m.until - now)} daha burada',
                    style: const TextStyle(fontSize: 13, color: kFarmSoft))),
          ]),
        ])),
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 6, runSpacing: 4, children: [
        _chip(
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${formatGold(gold)} ',
                  style: const TextStyle(fontSize: 14)),
              const GoldCoin(px: 1.6),
            ]),
            'Kumbarada $gold altın'),
        _chip(
            Row(mainAxisSize: MainAxisSize.min, children: [
              FarmUiIcon('barn', key: _barn, size: 18),
              Text(' ${s.stored}/${s.capacity}',
                  style: const TextStyle(fontSize: 14)),
            ]),
            'Ambarda ${s.stored}/${s.capacity}'),
      ]),
      LayoutBuilder(
          builder: (_, box) => farmGrid(box.maxWidth >= 520 ? 2 : 1,
              [for (final o in m.offers) _offer(s, m, o, gold)])),
    ]);
  }

  static Widget _chip(Widget child, String label) => Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
              color: kFarmTrack, borderRadius: BorderRadius.circular(7)),
          child: child));

  static Widget _tag(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
      child: Text(text,
          style: const TextStyle(
              fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)));

  Widget _offer(FarmState s, FarmMerchant m, MerchantOffer o, int gold) {
    final by = o.by;
    final label = kFarmGoodById[o.good]?.label ?? o.good;
    final poor = gold < o.price, full = s.free < o.qty;
    final busy = store.busy.value != null;
    final row = Row(children: [
      Container(
          key: _icons[o.idx] ??= GlobalKey(),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: o.needed && by == null ? kFarmGreen : kFarmTrack,
              borderRadius: BorderRadius.circular(8)),
          child: FarmIcon(o.good, size: 36)),
      const SizedBox(width: 10),
      Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
            Text('${o.qty} $label',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            if (by == null)
              Text('Ambarda ${s.have(o.good)}',
                  style: const TextStyle(fontSize: 13, color: kFarmSoft)),
            if (by == null && (o.needed || o.deal))
              Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Wrap(spacing: 4, runSpacing: 3, children: [
                    if (o.needed) _tag('İhtiyacın var', kFarmLeaf),
                    if (o.deal) _tag('Günün fırsatı', const Color(0xffb85a18)),
                  ])),
          ])),
      const SizedBox(width: 8),
      // Sağ sütun sınırlı: uzun oyuncu adı ya da büyük yazı ürünün adını
      // sıkıştırmasın.
      ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 88),
          child: by != null
              // Çok uzun ad kesilmez, biraz küçülür.
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth:
                              MediaQuery.textScalerOf(context).scale(110)),
                      child: Text(
                          farmPlayerName(by) == 'Sen'
                              ? 'Sen aldın ✓'
                              : '${farmPlayerName(by)} aldı ✓',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 14,
                              color: kFarmLeaf,
                              fontWeight: FontWeight.bold))))
              : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  FilledButton(
                      style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10)),
                      onPressed:
                          busy || poor || full ? null : () => _buy(m.trip, o),
                      child: Semantics(
                          label: '$label al, ${o.price} altın',
                          excludeSemantics: true,
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child:
                                  GoldText('${formatGold(o.price)} altın')))),
                  if (full || poor)
                    full
                        ? const Text('Ambarda yer yok',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: kFarmRed))
                        : GoldText('${formatGold(o.price - gold)} altın eksik',
                            textAlign: TextAlign.center,
                            style:
                                const TextStyle(fontSize: 12, color: kFarmRed)),
                ])),
    ]);
    return farmCard(by == null ? row : Opacity(opacity: .55, child: row),
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6));
  }
}

/// Alınan ürün tezgâhtan ambara kavis çizerek uçar, varınca parıldar.
class _FlyingGood extends StatefulWidget {
  const _FlyingGood(
      {required this.good,
      required this.from,
      required this.to,
      required this.onDone});
  final String good;
  final Offset from, to;
  final VoidCallback onDone;
  @override
  State<_FlyingGood> createState() => _FlyingGoodState();
}

class _FlyingGoodState extends State<_FlyingGood>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 950))
    ..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
          child: Stack(children: [
        Positioned.fill(
            child: CustomPaint(painter: _SparklePainter(_c, widget.to))),
        AnimatedBuilder(
            animation: _c,
            child: FarmIcon(widget.good, size: 40),
            builder: (_, child) {
              final t = (_c.value / .7).clamp(0.0, 1.0);
              final k = Curves.easeInOut.transform(t);
              final p = Offset.lerp(widget.from, widget.to, k)! -
                  Offset(0, math.sin(k * math.pi) * 46);
              return Positioned(
                  left: p.dx - 20,
                  top: p.dy - 20,
                  child: Opacity(
                      opacity: t >= 1 ? 0 : 1,
                      child: Transform.scale(
                          scale: 1 + math.sin(k * math.pi) * .3 - k * .5,
                          child: child)));
            }),
      ]));
}

class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t, this.at) : super(repaint: t);
  final Animation<double> t;
  final Offset at;
  static final _paints = [
    for (final c in const [0xffffd24a, 0xfffff4c2, 0xff8cd06a])
      Paint()
        ..color = Color(c)
        ..isAntiAlias = false
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final v = (t.value - .66) / .34;
    if (v <= 0) return;
    final r = 8 + 24 * Curves.easeOut.transform(v), s = 5 * (1 - v) + 1;
    for (var i = 0; i < 9; i++) {
      final a = i * 2 * math.pi / 9;
      canvas.drawRect(
          Rect.fromCenter(
              center: at + Offset(math.cos(a), math.sin(a)) * r,
              width: s,
              height: s),
          _paints[i % 3]);
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.at != at;
}
