import 'package:flutter/material.dart';

import 'gold_coin.dart';

/// Yazının içindeki "12 altın", "+1.250 altın", "25 altına" gibi tutarları
/// sayı + altın simgesi olarak gösterir; kalan sözcükler yazı kalır.
/// Ekran okuyucu özgün cümleyi okur. Tutar içermeyen yazı düz [Text] gibidir.
///
/// Kural: ekranda altın tutarı gösteren HER yazı bunu (ya da yanında
/// [GoldCoin] olan sayıyı) kullanır; düz "N altın" metni yazılmaz.
class GoldText extends StatelessWidget {
  const GoldText(this.text,
      {super.key, this.style, this.textAlign, this.maxLines, this.overflow});
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// Tutar: işaret, sayı (binlik noktalı ya da "a/b") ve " altın" sözcüğü.
  static final _amount = RegExp(
      r'([+\-−]?\d[\d.,]*(?:/\d[\d.,]*)?) altın(ına|ını|a|ı)?(?!\p{L})',
      unicode: true);

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final size = base.fontSize ?? 14;
    final spans = <InlineSpan>[];
    var at = 0;
    for (final m in _amount.allMatches(text)) {
      if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
      spans.add(TextSpan(
          text: '${m[1]}\u00A0',
          style: const TextStyle(fontWeight: FontWeight.w700)));
      spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: GoldCoin(px: size * 1.05 / 9)));
      at = m.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(TextSpan(children: spans),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        semanticsLabel: text);
  }
}
