// SÖZLEŞME: görev defteri (dosyalar, günlük görevler, rozetler).
import 'package:flutter/material.dart';

Future<void> showQuestBook(BuildContext context) async {}

/// Bahçe ekranında duran küçük görev şeridi: sıradaki dosya ve ilerlemesi,
/// biterse "Al". Yer kaplamaz (tek satır); dokununca defter açılır. Gösterecek
/// görev yoksa boş.
class QuestTicker extends StatelessWidget {
  const QuestTicker({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
