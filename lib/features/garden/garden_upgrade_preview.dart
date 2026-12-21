// Yükseltme önizlemesi: "Yükselt"e ilk basışta seçim çubuğunun üstünde
// açılır; eşyanın şimdiki ve yükseltilmiş görünümünü yan yana, artan
// özellikleri, süreyi ve bedeli gösterir. İkinci basış ("Onayla") yükseltir.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../shop/gold_amount.dart';
import '../farm/farm_rules.dart';
import '../shop/collectors.dart';
import '../shop/upgrades.dart';
import 'garden_lands.dart';
import 'garden_look.dart';
import 'garden_time.dart';

const _font = 'PixelifySans';
const _ink = Color(0xFF3A2416);
const _soft = Color(0xFF7A5A40);
const _up = Color(0xFF2F8A3A);

/// Önizlemede bir satır: "Saatte altın 2 → 3".
class UpgradeStat {
  const UpgradeStat(this.label, this.from, this.to);
  final String label, from, to;
}

class GardenUpgradePreview extends StatelessWidget {
  const GardenUpgradePreview({
    super.key,
    required this.name,
    this.kind,
    this.perk,
    this.variant = 0,
    this.dir = 0,
    this.time =
        const GardenTime(GardenSeason.summer, GardenPhase.day, false, 0.5),
    this.base,
    this.overlayNow,
    this.overlayNext,
    required this.from,
    int? to,
    this.stats = const [],
    this.cost = 0,
    this.duration = '',
    this.count = 1,
    this.blocker,
  }) : to = to ?? from + 1;

  /// Tür verilirse her iki seviye paintLook ile ayrı çizilir.
  final String? kind;
  final LandPerk? perk;
  final int variant, dir;
  final GardenTime time;

  /// Şimdi onaylanamıyorsa nedeni ("Ustalar meşgul", "Altın yetmiyor").
  final String? blocker;

  final String name;

  /// Eşyanın temel resmi; seviye süsleri üstüne aynı köşeden çizilir.
  final ui.Image? base;
  final ui.Image? overlayNow, overlayNext;
  final int from, to;
  final List<UpgradeStat> stats;

  /// Grubun tamamı için ödenecek altın.
  final int cost;

  /// Boşsa "Anında".
  final String duration;

  /// Sıra yükseltiliyorsa parça sayısı.
  final int count;

  List<UpgradeStat> get _stats {
    final k = kind;
    return [
      ..._baseStats,
      if (k != null && kFarmAuras.containsKey(k))
        UpgradeStat(k == 'scarecrow' ? 'Koruma alanı' : 'Etki alanı',
            '${auraRadius(k, from)}', '${auraRadius(k, to)}'),
      if (k == 'scarecrow' && scarecrowBonus(from) != scarecrowBonus(to))
        UpgradeStat(
            'Hasat', '+${scarecrowBonus(from)}', '+${scarecrowBonus(to)}'),
    ];
  }

  List<UpgradeStat> get _baseStats {
    final k = kind;
    if (stats.isNotEmpty || k == null || !kProducers.containsKey(k)) {
      return stats;
    }
    String rate(int l) => produceRate(k, l, perk: perk)
        .toString()
        .replaceFirst(RegExp(r'\.0$'), '')
        .replaceAll('.', ',');
    return [
      UpgradeStat('Saatte altın', rate(from), rate(to)),
      UpgradeStat('Depo', '${storeCap(k, from, perk: perk)}',
          '${storeCap(k, to, perk: perk)}')
    ];
  }

  @override
  Widget build(BuildContext context) {
    final maxed = from >= kMaxItemLevel;
    final changes = maxed ? const <UpgradeStat>[] : _stats;
    Widget look(int level, bool glow) => Flexible(
        child: _Thumb(base, glow ? overlayNext : overlayNow,
            level: level,
            glow: glow,
            kind: kind,
            variant: variant,
            dir: dir,
            time: time));
    return Container(
        constraints: BoxConstraints(
            maxWidth: 300,
            maxHeight: (MediaQuery.maybeSizeOf(context)?.height ?? 600) * 0.72),
        decoration: BoxDecoration(
            color: const Color(0xFFFFF4DE),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF7A4A2E), width: 2),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x55000000), blurRadius: 7, offset: Offset(0, 3))
            ]),
        child: DefaultTextStyle(
            style: const TextStyle(
                fontFamily: _font,
                fontFamilyFallback: ['Inter'],
                fontSize: 13,
                color: _ink,
                fontWeight: FontWeight.w700),
            child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(count > 1 ? '$name ×$count' : name,
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 5),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    look(from, false),
                    if (!maxed) ...[
                      const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(Icons.double_arrow_rounded,
                              color: _up, size: 26)),
                      look(to, true)
                    ]
                  ]),
                  const SizedBox(height: 5),
                  if (maxed)
                    const Text('En yüksek seviye', style: TextStyle(color: _up))
                  else ...[
                    if (changes.isEmpty)
                      const Text('Yeni görünüm', style: TextStyle(color: _up)),
                    for (final s in changes) _statRow(s),
                    const Divider(height: 10, color: Color(0xFFD6BA8A)),
                    GoldText(
                        "${duration.isEmpty ? 'Anında' : duration} · ${count > 1 ? 'Toplam ' : ''}$cost altın",
                        textAlign: TextAlign.center),
                    if (blocker != null)
                      Text(blocker!,
                          style: const TextStyle(color: Color(0xFFAD3222)))
                  ]
                ]))));
  }

  Widget _statRow(UpgradeStat s) => Text.rich(
        TextSpan(children: [
          TextSpan(text: '${s.label} ', style: const TextStyle(color: _soft)),
          TextSpan(text: s.from, style: const TextStyle(color: _ink)),
          const TextSpan(text: ' → ', style: TextStyle(color: _soft)),
          TextSpan(
              text: s.to,
              style: const TextStyle(color: _up, fontWeight: FontWeight.w700)),
        ]),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontFamily: _font, fontSize: 13, height: 1.3),
      );
}

class UpgradePips extends StatelessWidget {
  const UpgradePips(this.level, {super.key, this.highlightNext = false});
  final int level;
  final bool highlightNext;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (int i = 1; i <= kMaxItemLevel; i++)
          Container(
              width: 9,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(color: const Color(0x887A4A2E)),
                  color: i <= level
                      ? const Color(0xFFFFBE31)
                      : highlightNext && i == level + 1
                          ? const Color(0xFF77C852)
                          : const Color(0xFFE2CEAB)))
      ]);
}

class _Thumb extends StatefulWidget {
  const _Thumb(this.base, this.overlay,
      {required this.level,
      required this.glow,
      required this.kind,
      required this.variant,
      required this.dir,
      required this.time});
  final ui.Image? base, overlay;
  final bool glow;
  final String? kind;
  final int level, variant, dir;
  final GardenTime time;
  @override
  State<_Thumb> createState() => _ThumbState();
}

class _ThumbState extends State<_Thumb> {
  ui.Image? _look;
  // Ekranın her saat güncellemesinde aynı resmi yeniden üretme.
  Object _key(_Thumb w) => (
        w.kind,
        w.variant,
        w.dir,
        w.level,
        w.time.season,
        w.time.phase,
        w.time.christmas,
        w.time.sky
      );
  @override
  void didUpdateWidget(_Thumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_key(oldWidget) != _key(widget)) {
      _look?.dispose();
      _look = null;
    }
  }

  @override
  void dispose() {
    _look?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = widget.glow;
    if (widget.kind case final k?) {
      _look ??= paintLookStill(
              k, widget.variant, widget.dir, widget.level, widget.time)
          .toImageSync();
    }
    final image = _look ?? widget.base;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 102,
          height: 82,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: glow ? const Color(0xFFE3F5D2) : const Color(0xFFF0E2C4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color:
                      glow ? const Color(0xFF7CC05A) : const Color(0xFFCDB48C),
                  width: 2)),
          child: image == null
              ? const Icon(Icons.home_repair_service_rounded, color: _soft)
              : CustomPaint(
                  painter: _SpritePainter(
                      image, _look == null ? widget.overlay : null))),
      const SizedBox(height: 2),
      Text('Seviye ${widget.level}',
          style: TextStyle(color: glow ? _up : _soft)),
      const SizedBox(height: 2),
      UpgradePips(widget.level)
    ]);
  }
}

/// Temel resim ve seviye süsü, tam sayı büyütmeyle (pikseller keskin)
/// kutunun altına ortalanır.
class _SpritePainter extends CustomPainter {
  _SpritePainter(this.base, this.overlay);
  final ui.Image? base, overlay;

  @override
  void paint(Canvas canvas, Size size) {
    final b = base;
    if (b == null) return;
    final fit = (size.width / b.width).clamp(0.0, size.height / b.height);
    // 2 kattan büyükse tam sayı (keskin), küçükse kutuyu doldursun.
    final s = fit >= 2 ? fit.floorToDouble() : fit;
    final w = b.width * s, h = b.height * s;
    final dst = Rect.fromLTWH((size.width - w) / 2, size.height - h, w, h);
    final p = Paint()..filterQuality = FilterQuality.none;
    canvas.drawImageRect(
        b, Rect.fromLTWH(0, 0, b.width * 1.0, b.height * 1.0), dst, p);
    final o = overlay;
    if (o != null) {
      canvas.drawImageRect(
          o,
          Rect.fromLTWH(0, 0, o.width * 1.0, o.height * 1.0),
          Rect.fromLTWH(dst.left, dst.top, o.width * s, o.height * s),
          p);
    }
  }

  @override
  bool shouldRepaint(_SpritePainter old) =>
      old.base != base || old.overlay != overlay;
}
