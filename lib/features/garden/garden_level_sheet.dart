// Bahçe Seviyesi paneli: aşk puanı, sonraki seviyeye kalan, kısa ipuçları ve
// seviye listesi (ulaşılan ✓, alınabilir "Al +25", kilitli ve gereken puan).
// Yatay telefonda ekranı kapatmayacak kadar kompakt. Saf bileşendir.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/widgets/pressable.dart';
import '../shop/gold_coin.dart';
import 'garden_level_chip.dart' show PixelHeartBadge;
import 'garden_progress.dart';
import 'garden_progress_api.dart' show GardenProgress;

const _font = 'PixelifySans';
const _fontFallback = ['Inter'];
const _paper = Color(0xFFFFF4DE);
const _headerBg = Color(0xFFF3E2C0);
const _ink = Color(0xFF2E2018);
const _border = Color(0xFF7A4A2E);
const _muted = Color(0xFF7A5234);
const _coin = Color(0xFFFFC23D);
const _coinRim = Color(0xFF9A6612);
const _green = Color(0xFF347222);
const _pink = Color(0xFFE0457B);
const _barBg = Color(0xFFE7D1A4);

const _rowH = 28.0;

TextStyle _text(double size,
        {Color color = _ink, FontWeight weight = FontWeight.w500}) =>
    TextStyle(
      fontFamily: _font,
      fontFamilyFallback: _fontFallback,
      fontSize: size,
      height: 1.1,
      color: color,
      fontWeight: weight,
    );

/// Bahçe seviyesi paneli (en çok 300 px genişlik, yüksekliğin %80'i).
class GardenLevelSheet extends StatefulWidget {
  const GardenLevelSheet({
    super.key,
    required this.progress,
    required this.onClaim,
    required this.onClose,
    this.claimingLevel,
  });

  final GardenProgress progress;

  /// "Al +N" düğmesine basılınca seviye numarasıyla çağrılır.
  final void Function(int level) onClaim;

  final VoidCallback onClose;

  /// Ödülü alınmakta olan seviye (düğme kilitlenir).
  final int? claimingLevel;

  @override
  State<GardenLevelSheet> createState() => _GardenLevelSheetState();
}

class _GardenLevelSheetState extends State<GardenLevelSheet> {
  ScrollController? _scroll;

  /// Liste ilk alınabilir ödülün (yoksa şimdiki seviyenin) bir satır üstünden
  /// açılır; son seviyelerde listenin sonunu aşmaz ([room]: görünen boy).
  ScrollController _scrollFor(double room) {
    if (_scroll case final c?) return c;
    final p = widget.progress;
    final focus = p.claimable.isNotEmpty ? p.claimable.first : p.level;
    final end = math.max(0.0, (kGardenMaxLevel - 1) * _rowH - room);
    return _scroll = ScrollController(
        initialScrollOffset: ((focus - 3) * _rowH).clamp(0.0, end).toDouble());
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.progress;
    return LayoutBuilder(builder: (context, constraints) {
      final availH = constraints.hasBoundedHeight
          ? constraints.maxHeight
          : (MediaQuery.maybeSizeOf(context)?.height ?? 400.0);
      final maxW = constraints.hasBoundedWidth
          ? math.min(300.0, constraints.maxWidth)
          : 300.0;
      return Align(
        alignment: Alignment.topRight,
        widthFactor: 1,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxW, maxHeight: availH * 0.8),
          child: Container(
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _border, width: 2),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 8,
                    offset: Offset(0, 3)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(progress: p, onClose: widget.onClose),
                  _Summary(progress: p),
                  const _Tips(),
                  const Divider(height: 1, thickness: 1, color: _barBg),
                  Flexible(
                    child: LayoutBuilder(
                        builder: (context, box) => ListView.builder(
                              controller: _scrollFor(box.maxHeight),
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              itemExtent: _rowH,
                              itemCount: kGardenMaxLevel - 1,
                              itemBuilder: (context, i) => _LevelRow(
                                level: i + 2,
                                progress: p,
                                claiming: widget.claimingLevel,
                                onClaim: widget.onClaim,
                              ),
                            )),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.progress, required this.onClose});
  final GardenProgress progress;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _headerBg,
      padding: const EdgeInsets.fromLTRB(8, 5, 4, 5),
      child: Row(
        children: [
          PixelHeartBadge(level: progress.level, size: 24),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Bahçe Seviyesi · ${progress.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _text(13, weight: FontWeight.w700),
            ),
          ),
          Pressable(
            onTap: onClose,
            semanticLabel: 'Kapat',
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.close, size: 16, color: _muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.progress});
  final GardenProgress progress;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Aşk puanı ', style: _text(11, color: _muted)),
              Text('${p.charm}',
                  style: _text(12, color: _pink, weight: FontWeight.w700)),
              const Spacer(),
              Flexible(
                child: Text(
                  p.maxed ? 'En yüksek seviye!' : 'Sonrakine ${p.toNext} puan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(10, color: _muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: _barBg,
              border: Border.all(color: _border, width: 1),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: p.fraction,
              heightFactor: 1,
              child: const ColoredBox(color: _pink),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips();

  static const _tips = [
    (Icons.yard_outlined, 'Eşya yerleştir'),
    (Icons.upgrade, 'Yükselt'),
    (Icons.diamond_outlined, 'Değerli eşya daha çok puan'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 2,
        children: [
          for (final (icon, text) in _tips)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 11, color: _muted),
                const SizedBox(width: 2),
                Text(text, style: _text(10, color: _muted)),
              ],
            ),
        ],
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({
    required this.level,
    required this.progress,
    required this.claiming,
    required this.onClaim,
  });

  final int level;
  final GardenProgress progress;
  final int? claiming;
  final void Function(int level) onClaim;

  @override
  Widget build(BuildContext context) {
    final reached = progress.level >= level;
    final claimed = progress.claimed.contains(level);
    final reward = gardenRewardOf(level);
    final Widget trailing;
    if (claimed) {
      trailing = Row(
        key: ValueKey('glevel-done-$level'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check, size: 14, color: _green),
          const SizedBox(width: 2),
          Text('Alındı', style: _text(10, color: _green)),
        ],
      );
    } else if (reached) {
      final busy = claiming != null;
      trailing = Pressable(
        key: ValueKey('glevel-claim-$level'),
        onTap: busy ? null : () => onClaim(level),
        semanticLabel: '$level. seviye ödülünü al, $reward altın',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: busy && claiming != level ? const Color(0xFFE9D9B8) : _coin,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _coinRim, width: 1.2),
          ),
          child: claiming == level
              ? const SizedBox(
                  width: 34,
                  height: 12,
                  child: Center(
                    child: SizedBox(
                      width: 10,
                      height: 10,
                      child: CircularProgressIndicator(
                          strokeWidth: 1.6, color: _ink),
                    ),
                  ),
                )
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Al +$reward',
                      style: _text(11, weight: FontWeight.w700)),
                  const SizedBox(width: 3),
                  const GoldCoin(px: 1.2),
                ]),
        ),
      );
    } else {
      trailing = Row(
        key: ValueKey('glevel-locked-$level'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline, size: 11, color: _muted),
          const SizedBox(width: 2),
          Text('${gardenThresholdOf(level)} puan · +$reward',
              style: _text(10, color: _muted)),
          const SizedBox(width: 3),
          const GoldCoin(px: 1.1),
        ],
      );
    }
    return Opacity(
      opacity: reached ? 1 : 0.6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: Text('$level',
                  style: _text(12,
                      color: reached ? _pink : _muted,
                      weight: FontWeight.w700)),
            ),
            Expanded(
              child: Text(
                gardenTitleOf(level),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _text(11),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
