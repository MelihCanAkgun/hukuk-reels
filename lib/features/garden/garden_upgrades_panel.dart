// Clash of Clans usulü "Önerilen yükseltmeler" paneli: yükseltilebilir ya da
// yapımı süren bahçe eşyalarını tek listede gösterir. Saf bileşendir; uygulama
// durumuna erişmez.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/widgets/pressable.dart';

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
const _instantGreen = Color(0xFF3E7F28);

/// Paneldeki tek bir yükseltme önerisi (ya da sürmekte olan inşaat).
class UpgradeSuggestion {
  const UpgradeSuggestion({
    required this.uid,
    required this.label,
    required this.level,
    required this.cost,
    required this.duration,
    this.thumb,
    this.upgrading = false,
    this.left,
  });

  /// Bahçe eşyasının benzersiz kimliği.
  final String uid;

  /// Eşyanın Türkçe adı.
  final String label;

  /// Şimdiki düzey (1..2).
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
    required this.items,
    required this.gold,
    required this.freeBuilders,
    required this.totalBuilders,
    required this.onPick,
    required this.onClose,
  });

  /// Çağırının belirlediği sıradaki yükseltme önerileri (yeniden sıralanmaz).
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
                      freeBuilders: freeBuilders,
                      totalBuilders: totalBuilders,
                      onClose: onClose,
                    ),
                    if (items.isEmpty)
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
                                    for (final x in items)
                                      if (x.upgrading) x
                                  ]
                                ),
                                (
                                  'Önerilen yükseltmeler',
                                  [
                                    for (final x in items)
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
                                      freeBuilders: freeBuilders,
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
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF8A6440),
          ),
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.freeBuilders,
    required this.totalBuilders,
    required this.onClose,
  });

  final int freeBuilders;
  final int totalBuilders;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final hasFree = freeBuilders > 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: const BoxDecoration(
        color: _headerBg,
        border: Border(bottom: BorderSide(color: _divider, width: 1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.hardware_rounded, size: 15, color: _border),
          const SizedBox(width: 5),
          const Expanded(
            child: Text(
              'Yükseltmeler',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: _font,
                fontFamilyFallback: _fontFallback,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _ink,
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color:
                  hasFree ? const Color(0xFFE7D1A4) : const Color(0xFFF6D4CC),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color:
                    hasFree ? const Color(0xFFC29E66) : const Color(0xFFD9958B),
                width: 1,
              ),
            ),
            child: Text(
              'Usta $freeBuilders/$totalBuilders',
              maxLines: 1,
              style: TextStyle(
                fontFamily: _font,
                fontFamilyFallback: _fontFallback,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: hasFree ? _ink : _red,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(width: 2),
          Pressable(
            semanticLabel: 'Kapat',
            onTap: onClose,
            child: const Padding(
              padding: EdgeInsets.all(3),
              child: Icon(Icons.close_rounded, size: 17, color: _ink),
            ),
          ),
        ],
      ),
    );
  }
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

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.item,
    required this.gold,
    required this.freeBuilders,
    required this.onTap,
  });

  final UpgradeSuggestion item;
  final int gold;
  final int freeBuilders;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unaffordable = !item.upgrading && item.cost > gold;
    final noBuilder =
        !item.upgrading && item.duration > Duration.zero && freeBuilders <= 0;
    final dimmed = unaffordable || noBuilder;

    return Pressable(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      pressedScale: 0.98,
      child: Opacity(
        opacity: dimmed ? 0.55 : 1.0,
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          color: item.upgrading ? const Color(0x185BA63A) : null,
          child: Row(
            children: [
              _ThumbBox(image: item.thumb),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: _font,
                        fontFamilyFallback: _fontFallback,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${item.level} → ${item.level + 1}',
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: _font,
                        fontFamilyFallback: _fontFallback,
                        fontSize: 10.5,
                        color: item.upgrading ? _activeGreen : _muted,
                        height: 1.05,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (item.upgrading)
                _UpgradingStatus(left: item.left)
              else
                _CostAndDuration(
                  cost: item.cost,
                  duration: item.duration,
                  unaffordable: unaffordable,
                ),
            ],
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
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: const Color(0xFFECD8B4),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFD2B78A), width: 1),
      ),
      child: Center(
        child: image != null
            ? RawImage(
                image: image,
                width: 22,
                height: 22,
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

class _CostAndDuration extends StatelessWidget {
  const _CostAndDuration({
    required this.cost,
    required this.duration,
    required this.unaffordable,
  });

  final int cost;
  final Duration duration;
  final bool unaffordable;

  @override
  Widget build(BuildContext context) {
    final instant = duration <= Duration.zero;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
          decoration: BoxDecoration(
            color: unaffordable
                ? const Color(0xFFFFF3EC)
                : const Color(0xFFF0DCBA),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: unaffordable
                  ? const Color(0xFFD6857B)
                  : const Color(0xFFC49E68),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: _coin,
                  shape: BoxShape.circle,
                  border: Border.all(color: _coinRim, width: 1),
                ),
              ),
              const SizedBox(width: 3.5),
              Text(
                '$cost',
                maxLines: 1,
                style: TextStyle(
                  fontFamily: _font,
                  fontFamilyFallback: _fontFallback,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: unaffordable ? _red : _ink,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 1.5),
        Text(
          GardenUpgradesPanel.formatShortDuration(duration),
          maxLines: 1,
          style: TextStyle(
            fontFamily: _font,
            fontFamilyFallback: _fontFallback,
            fontSize: 10,
            color: instant ? _instantGreen : _muted,
            height: 1.05,
          ),
        ),
      ],
    );
  }
}

class _UpgradingStatus extends StatelessWidget {
  const _UpgradingStatus({required this.left});

  final Duration? left;

  @override
  Widget build(BuildContext context) {
    final text = left == null
        ? 'Yapılıyor'
        : left! <= Duration.zero
            ? 'Bitiyor'
            : '${GardenUpgradesPanel.formatShortDuration(left!)} kaldı';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2D4),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF8BBF68), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule_rounded, size: 12, color: _activeGreen),
          const SizedBox(width: 3),
          Text(
            text,
            maxLines: 1,
            style: const TextStyle(
              fontFamily: _font,
              fontFamilyFallback: _fontFallback,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: _activeGreen,
              height: 1.05,
            ),
          ),
        ],
      ),
    );
  }
}
