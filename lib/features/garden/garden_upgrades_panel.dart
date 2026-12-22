// Clash of Clans usulü "Önerilen yükseltmeler" paneli: yükseltilebilir ya da
// yapımı süren bahçe eşyalarını tek listede gösterir. Saf bileşendir; uygulama
// durumuna erişmez.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../shop/gold_amount.dart';
import '../shop/gold_coin.dart';
import '../guide/kind_info.dart';

import '../../core/widgets/pressable.dart';

import '../shop/upgrades.dart';
import 'garden_upgrade_groups.dart';
import 'garden_upgrade_preview.dart' show UpgradePips;

const _font = 'PixelifySans';
const _fontFallback = ['Inter'];
const _paper = Color(0xFFFFF4DE);
const _headerBg = Color(0xFFF3E2C0);
const _ink = Color(0xFF2E2018);
const _border = Color(0xFF7A4A2E);
const _divider = Color(0xFFD6BA8A);
const _muted = Color(0xFF7A5234);
const _coin = Color(0xFFFFC23D);
const _coinRim = Color(0xFF9A6612);
const _red = Color(0xFFC0392B);
const _activeGreen = Color(0xFF347222);

/// Paneldeki tek bir yükseltme önerisi (ya da sürmekte olan inşaat).
class UpgradeSuggestion {
  const UpgradeSuggestion({
    required this.uid,
    required this.label,
    required this.level,
    required this.cost,
    required this.duration,
    this.thumb,
    this.group,
    this.kind,
    this.upgrading = false,
    this.left,
  });

  /// Bahçe eşyasının benzersiz kimliği.
  final String uid;
  final UpgradeGroup? group;
  final String? kind;

  /// Eşyanın Türkçe adı.
  final String label;

  /// Şimdiki düzey (1..5).
  final int level;

  /// Yükseltme bedeli (altın).
  final int cost;

  /// Yükseltme süresi ([Duration.zero] ise çitler gibi anında tamamlanır).
  final Duration duration;

  /// Piksel sanatı küçük görseli ([FilterQuality.none], 22×22 içine oranlı sığar).
  final ui.Image? thumb;

  /// Şu an inşaatı sürüyor mu.
  final bool upgrading;

  /// İnşaat sürüyorsa kalan süre.
  final Duration? left;
}

/// Yatay telefonda ekranı kapatmayacak kadar kompakt, en çok 300 px genişlikte
/// ve kullanılabilir yüksekliğin %70'ine kadar uzayıp kaydırılan yükseltme paneli.
class GardenUpgradesPanel extends StatelessWidget {
  const GardenUpgradesPanel({
    super.key,
    this.items = const [],
    this.groups = const [],
    this.thumbFor,
    this.onUpgradeGroup,
    this.onRush,
    required this.gold,
    required this.freeBuilders,
    this.totalBuilders = kUpgradeBuilders,
    required this.onPick,
    required this.onClose,
  });

  /// groupUpgrades sonucunu aynı altın ve boş usta sayısıyla verin.
  final List<UpgradeGroup> groups;
  final ui.Image? Function(String uid)? thumbFor;

  /// Yalnız düğmede gösterilen adet kadar kimlik iletilir.
  final ValueChanged<List<String>>? onUpgradeGroup;
  final ValueChanged<String>? onRush;

  /// Eski ekran için tekil satırlar. Çağırının belirlediği sıradaki yükseltme önerileri (yeniden sıralanmaz).
  final List<UpgradeSuggestion> items;

  /// Oyuncunun elindeki altın.
  final int gold;

  /// Boştaki ve toplam usta sayısı.
  final int freeBuilders, totalBuilders;

  /// Satıra dokunulunca eşyaya odaklanıp seçmek için çağrılır.
  final void Function(String uid) onPick;

  /// Kapat düğmesine basılınca çağrılır.
  final VoidCallback onClose;

  /// Süreyi kısa Türkçe biçime çevirir: `'anında'`, `'5 dk'`, `'2 sa'`,
  /// `'1 sa 30 dk'`, 24 saat ve üzeri için `'1 gün'`, `'1 gün 2 sa'`.
  static String formatShortDuration(Duration d) {
    if (d <= Duration.zero) return 'anında';
    if (d.inSeconds < 60) {
      final s = d.inSeconds < 1 ? 1 : d.inSeconds;
      return '$s sn';
    }
    if (d.inHours >= 24) {
      final days = d.inDays;
      final remHours = d.inHours - days * 24;
      return remHours > 0 ? '$days gün $remHours sa' : '$days gün';
    }
    if (d.inHours >= 1) {
      final hours = d.inHours;
      final remMin = d.inMinutes - hours * 60;
      return remMin > 0 ? '$hours sa $remMin dk' : '$hours sa';
    }
    return '${d.inMinutes} dk';
  }

  @override
  Widget build(BuildContext context) {
    final rows = [
      ...items,
      for (final g in groups)
        UpgradeSuggestion(
            group: g,
            uid: g.first.uid,
            label: g.first.label,
            level: g.fromLevel,
            cost: g.unitCost,
            duration: g.duration,
            thumb: thumbFor?.call(g.first.uid),
            upgrading: g.upgrading,
            left: g.left)
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final availH = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : (MediaQuery.maybeSizeOf(context)?.height ?? 400.0);
        final maxH = availH * 0.7;
        final maxW = constraints.hasBoundedWidth
            ? math.min(300.0, constraints.maxWidth)
            : 300.0;

        return Align(
          alignment: Alignment.topRight,
          widthFactor: 1,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW, maxHeight: maxH),
            child: Container(
              decoration: BoxDecoration(
                color: _paper,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _border, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(
                      gold: gold,
                      freeBuilders: freeBuilders,
                      totalBuilders: totalBuilders,
                      onClose: onClose,
                    ),
                    if (rows.isEmpty)
                      const _EmptyState()
                    else
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (title, list) in [
                                (
                                  'Süren inşaatlar',
                                  [
                                    for (final x in rows)
                                      if (x.upgrading) x
                                  ]
                                ),
                                (
                                  'Önerilen yükseltmeler',
                                  [
                                    for (final x in rows)
                                      if (!x.upgrading) x
                                  ]
                                ),
                              ])
                                if (list.isNotEmpty) ...[
                                  _Section(title),
                                  for (var i = 0; i < list.length; i++) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: Color(0x287A4A2E),
                                      ),
                                    _SuggestionRow(
                                      item: list[i],
                                      gold: gold,
                                      onUpgradeGroup: onUpgradeGroup,
                                      onRush: onRush,
                                      onTap: () => onPick(list[i].uid),
                                    ),
                                  ],
                                ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bölüm başlığı ("Süren inşaatlar", "Önerilen yükseltmeler").
class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFF7EBD2),
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 4),
        child: Text(
          title,
          style: const TextStyle(
            fontFamily: _font,
            fontFamilyFallback: _fontFallback,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF8A6440),
          ),
        ),
      );
}

TextStyle _style(double size, [Color color = _ink]) => TextStyle(
    fontFamily: _font,
    fontFamilyFallback: _fontFallback,
    fontWeight: FontWeight.w700,
    fontSize: size,
    color: color,
    height: 1.15);

class _Header extends StatelessWidget {
  const _Header(
      {required this.gold,
      required this.freeBuilders,
      required this.totalBuilders,
      required this.onClose});
  final int gold, freeBuilders, totalBuilders;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => Container(
      decoration: const BoxDecoration(
          color: _headerBg,
          border: Border(bottom: BorderSide(color: _divider))),
      padding: const EdgeInsets.fromLTRB(9, 5, 3, 5),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Yükseltmeler', style: _style(16)),
          const SizedBox(height: 2),
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(children: [
                for (var i = 0; i < totalBuilders; i++)
                  Icon(Icons.engineering_rounded,
                      size: 15,
                      color: i < freeBuilders ? _activeGreen : _muted),
                const SizedBox(width: 3),
                Text('Ustalar $freeBuilders/$totalBuilders boşta',
                    style: _style(11, freeBuilders > 0 ? _activeGreen : _red))
              ]))
        ])),
        ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 84),
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Container(
                    decoration: BoxDecoration(
                        color: _border,
                        borderRadius: BorderRadius.circular(12)),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    child: Row(children: [
                      const GoldCoin(px: 1.3),
                      const SizedBox(width: 4),
                      Text('$gold', style: _style(12, _paper))
                    ])))),
        Pressable(
            semanticLabel: 'Kapat',
            onTap: onClose,
            child: const SizedBox.square(
                dimension: 34,
                child: Icon(Icons.close_rounded, size: 20, color: _ink)))
      ]));
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Yükseltilecek eşya yok',
            maxLines: 1,
            style: TextStyle(
              fontFamily: _font,
              fontFamilyFallback: _fontFallback,
              fontSize: 10.5,
              color: _ink.withValues(alpha: 0.72),
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThumbBox extends StatelessWidget {
  const _ThumbBox({required this.image});

  final ui.Image? image;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFECD8B4),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFD2B78A), width: 1),
      ),
      child: Center(
        child: image != null
            ? RawImage(
                image: image,
                width: 36,
                height: 36,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.none,
              )
            : const Icon(
                Icons.home_repair_service_rounded,
                size: 13,
                color: _muted,
              ),
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow(
      {required this.item,
      required this.gold,
      required this.onTap,
      required this.onUpgradeGroup,
      required this.onRush});
  final UpgradeSuggestion item;
  final int gold;
  final VoidCallback onTap;
  final ValueChanged<List<String>>? onUpgradeGroup;
  final ValueChanged<String>? onRush;

  @override
  Widget build(BuildContext context) {
    final g = item.group;
    final count = g?.count ?? 1;
    final n = g?.startableCount ?? 0;
    final left = item.left;
    final rush = g?.rushCost ?? rushCost(left?.inMilliseconds ?? 0);
    final busy = item.upgrading;
    final disabled = busy ? rush > gold : n == 0;
    final action = busy
        ? '⚡ $rush'
        : n == 0
            ? (item.cost > gold ? 'Altın yetmiyor' : 'Ustalar meşgul')
            : n == 1
                ? 'Yükselt'
                : 'Yükselt ×$n';
    final time = GardenUpgradesPanel.formatShortDuration(left ?? item.duration);
    return Container(
        color: busy ? const Color(0xFFEAF3D6) : _paper,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(children: [
          Expanded(
              child: Pressable(
                  onTap: onTap,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          _ThumbBox(image: item.thumb),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Row(children: [
                                  Flexible(
                                      child: Text(item.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _style(14))),
                                  if (g?.kind ?? item.kind case final kind?)
                                    KindInfoButton(
                                        onTap: () => showKindInfo(context, kind,
                                            level: item.level)),
                                  if (count > 1)
                                    Container(
                                        margin: const EdgeInsets.only(left: 4),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                            color: _border,
                                            borderRadius:
                                                BorderRadius.circular(5)),
                                        child: Text('×$count',
                                            style: _style(12, _paper)))
                                ]),
                                FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(children: [
                                      Text(
                                          'Sv ${item.level} → ${item.level + 1}',
                                          style: _style(11, _muted)),
                                      const SizedBox(width: 5),
                                      UpgradePips(item.level,
                                          highlightNext: true)
                                    ])),
                                if (busy &&
                                    left != null &&
                                    item.duration > Duration.zero)
                                  Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: LinearProgressIndicator(
                                          value: (1 -
                                                  left.inMilliseconds /
                                                      item.duration
                                                          .inMilliseconds)
                                              .clamp(0.0, 1.0),
                                          color: _activeGreen,
                                          backgroundColor: _divider,
                                          minHeight: 6,
                                          borderRadius:
                                              BorderRadius.circular(4)))
                              ]))
                        ]),
                        if (!busy)
                          Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: GoldText(
                                      count > 1
                                          ? '${item.cost} altın/adet · Toplam ${g!.totalCost} altın'
                                          : '${item.cost} altın',
                                      style: _style(11.5,
                                          item.cost > gold ? _red : _muted))))
                      ]))),
          const SizedBox(width: 5),
          SizedBox(
              width: 90,
              child: Column(children: [
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(busy ? '$time kaldı' : time,
                        style: _style(
                            11.5,
                            busy || item.duration == Duration.zero
                                ? _activeGreen
                                : _muted))),
                const SizedBox(height: 3),
                if (busy ? onRush != null : onUpgradeGroup != null && g != null)
                  Pressable(
                      onTap: disabled
                          ? null
                          : busy
                              ? () => onRush!(item.uid)
                              : () => onUpgradeGroup!(g!.startableUids),
                      semanticLabel: busy ? 'Hızlandır, $rush altın' : action,
                      child: Container(
                          height: 32,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                              color: disabled
                                  ? _headerBg
                                  : busy
                                      ? _coin
                                      : _activeGreen,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                  color: disabled
                                      ? _divider
                                      : busy
                                          ? _coinRim
                                          : const Color(0xFF24531C)),
                              boxShadow: disabled
                                  ? null
                                  : const [
                                      BoxShadow(
                                          color: _border, offset: Offset(0, 2))
                                    ]),
                          child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(action,
                                        style: _style(
                                            disabled ? 11 : 13,
                                            disabled
                                                ? _red
                                                : busy
                                                    ? _ink
                                                    : Colors.white)),
                                    if (busy) ...const [
                                      SizedBox(width: 3),
                                      GoldCoin(px: 1.4)
                                    ],
                                  ]))))
              ]))
        ]));
  }
}
