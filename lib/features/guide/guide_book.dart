// Ari'nin el kitabı: bütün anlatımlar konu konu. Buradan okumak tek seferlik
// rehberlerin "görüldü" kaydını ve oturum kotasını etkilemez.
import 'dart:async';

import 'package:flutter/material.dart';

import '../farm/farm_icon.dart';
import '../farm/farm_sheet_kit.dart';
import '../game/arcade/arcade_kit.dart' show SpriteBank;
import 'guide_lawyer_sprites.dart';
import 'guide_overlay.dart';
import 'guides.dart';

/// Konu grupları: başlık, simge ve rehber kimlikleri (okuma sırasıyla).
const List<(String, String, List<String>)> kGuideChapters = [
  (
    'İlk adımlar',
    'guide',
    [
      'garden_welcome',
      'level_up',
      'quests',
      'settings',
      'new_look',
      'notifications'
    ]
  ),
  (
    'Bahçeyi kurmak',
    'hammer',
    ['market', 'placement', 'upgrade', 'aura', 'lands', 'lands_bought']
  ),
  ('Odun ve temizlik', 'axe', ['clear', 'wood', 'carpenter']),
  ('Tarla ve ambar', 'seedBag', ['farm_plot', 'swipe', 'barn']),
  (
    'Üretim',
    'chest',
    ['quickbar', 'workshop', 'queue', 'chains', 'pastry', 'animals']
  ),
  (
    'Sipariş ve misafirler',
    'orders',
    ['orders', 'special_orders', 'visitors', 'merchant', 'balloon']
  ),
];

Future<void> showGuideBook(BuildContext context) =>
    farmSheet(context, 'guide', "Ari'nin el kitabı", (_) => const GuideBook(),
        refreshFarm: false);

class GuideBook extends StatelessWidget {
  const GuideBook({super.key});

  @override
  Widget build(BuildContext context) {
    final ari = SpriteBank.instance.of(kGuideLawyerIdle);
    return LayoutBuilder(
        builder: (context, box) =>
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                RawImage(
                    image: ari,
                    width: ari.width * 2,
                    height: ari.height * 2,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.none),
                const SizedBox(width: 8),
                const Expanded(
                    child: Padding(
                        padding: EdgeInsets.only(bottom: 10),
                        child: Text(
                            'Emsal kararlarım burada. Konuyu seç, yeniden anlatayım.',
                            style: TextStyle(color: kFarmSoft)))),
              ]),
              for (final (title, icon, ids) in kGuideChapters) ...[
                Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Row(children: [
                      FarmUiIcon(icon, size: 22),
                      const SizedBox(width: 6),
                      Expanded(
                          child: Text(title,
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.bold))),
                    ])),
                farmGrid(box.maxWidth >= 500 ? 3 : 2, [
                  for (final id in ids) _topic(context, guideById(id)!),
                ]),
              ],
            ]));
  }

  Widget _topic(BuildContext context, GuideSpec spec) => Semantics(
      button: true,
      child: farmCard(
          ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 26),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(spec.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)))),
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
          tap: () => unawaited(showGuideInfo(context, spec))));
}
