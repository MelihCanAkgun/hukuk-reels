// Bahçe ayarları: mevsim, hava, meyve kuralı, sipariş zorluğu, tüccar.
// İkinize ortaktır; dokunuş hemen kaydeder, kaydedilemezse geri döner.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/sfx_service.dart';
import '../garden/garden_time.dart';
import '../guide/guide_book.dart';
import '../guide/guide_overlay.dart';
import '../look2/look.dart';
import 'farm_icon.dart';
import 'farm_rules.dart';
import 'farm_settings.dart';
import 'farm_sheet_kit.dart';
import 'farm_state.dart';
import 'farm_visitor_sheet.dart'
    show farmPlayerName, farmPlayers, loadFarmPlayers;

Future<void> showFarmSettings(BuildContext context) {
  unawaited(loadFarmPlayers());
  return farmSheet(
      context, 'settings', 'Bahçe ayarları', (_) => const _Settings());
}

/// "az önce", "12 dk önce", "3 sa önce", "2 gün önce".
String _ago(int ms) {
  final m = ms ~/ 60000;
  if (m < 1) return 'az önce';
  if (m < 60) return '$m dk önce';
  if (m < 24 * 60) return '${m ~/ 60} sa önce';
  return '${m ~/ (24 * 60)} gün önce';
}

class _Settings extends StatefulWidget {
  const _Settings();
  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  final store = FarmStore.instance;

  /// Kaydedilmeyi bekleyen ve o an kaydedilen seçimler; sunucunun durumu
  /// üstüne gösterilir. Hata olursa silinir, eski seçim görünür.
  final _next = <String, Object>{};
  var _sending = const <String, Object>{};
  bool _running = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(showGuide(context, 'settings'));
    });
  }

  FarmSettings get _shown => FarmSettings.fromJson(
      {...store.state.value.settings.toJson(), ..._sending, ..._next});

  void _set(String key, Object value) {
    if (_shown.toJson()[key] == value) return;
    SfxService.instance.garden('settings_tap');
    setState(() => _next[key] = value);
    if (!_running) unawaited(_save());
  }

  Future<void> _save() async {
    _running = true;
    try {
      while (_next.isNotEmpty) {
        _sending = Map.of(_next);
        _next.clear();
        final r = await store.saveSettings(_sending);
        _sending = const {};
        if (r.error case final error?) {
          _next.clear();
          if (mounted) farmToast(context, error);
        }
        if (mounted) setState(() {});
      }
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = store.state.value;
    if (!state.loaded) {
      return const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Ayarlar yükleniyor…', textAlign: TextAlign.center));
    }
    final s = _shown;
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 500;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _title('Görünüm · yalnız bu cihazda'),
        farmGrid(2, [
          for (final (fresh, title, text) in const [
            (true, 'Yeni', 'Yeniden çizilen bahçe.'),
            (false, 'Klasik', 'Bahçenin ilk çizimleri.'),
          ])
            _Option(
                title: title,
                text: text,
                scene: fresh ? 'look_new' : 'look_old',
                selected: newLook.value == fresh,
                onTap: () {
                  if (newLook.value == fresh) return;
                  SfxService.instance.garden('settings_tap');
                  Navigator.of(context).pop();
                  setLook(fresh);
                }),
        ]),
        _shared(state.settings),
        _title('Mevsim'),
        farmGrid(1, [
          _Option(
              title: 'Takvim',
              text: 'Mevsimler gerçek takvimle değişir.',
              scene: 'calendar',
              row: true,
              selected: s.season == null,
              onTap: () => _set('season', 'auto')),
        ]),
        farmGrid(wide ? 4 : 2, [
          for (final (season, title, text) in const [
            (GardenSeason.spring, 'İlkbahar', 'Dallar çiçek açar.'),
            (GardenSeason.summer, 'Yaz', 'Güneşli ve yemyeşil.'),
            (GardenSeason.autumn, 'Sonbahar', 'Yapraklar kızarır.'),
            (GardenSeason.winter, 'Kış', 'Bahçe karla örtülür.'),
          ])
            _Option(
                title: title,
                text: text,
                scene: season.name,
                selected: s.season == season,
                onTap: () => _set('season', season.name)),
        ]),
        _title('Hava'),
        farmGrid(3, [
          for (final (weather, title, text) in const [
            (FarmWeather.auto, 'Takvim', 'Kendi hâlinde değişir.'),
            (FarmWeather.clear, 'Açık', 'Hiç yağmaz.'),
            (FarmWeather.wet, 'Yağışlı', 'Yağar, ekini sulamaz.'),
          ])
            _Option(
                title: title,
                text: text,
                scene: 'sky_${weather.name}',
                selected: s.weather == weather,
                onTap: () => _set('weather', weather.name)),
        ]),
        _title('Üretim ve ticaret'),
        _Toggle(
            icon: const FarmIcon('apple', size: 34),
            title: 'Meyveler her mevsim yetişsin',
            text: s.fruit == FarmFruitRule.always
                ? 'Elma ve ahududu yıl boyu büyür.'
                : 'Elma yaz ve sonbaharda, ahududu ilkbahar ve yazda.',
            value: s.fruit == FarmFruitRule.always,
            onChanged: (on) => _set('fruit', on ? 'always' : 'season')),
        _Toggle(
            icon: const FarmUiIcon('merchant', size: 34),
            title: 'Tüccar uğrasın',
            text: s.merchant
                ? 'Sv $kMerchantLevel ile ara sıra gelir, eksik malzeme satar.'
                : 'Tezgâhını açmaz.',
            value: s.merchant,
            onChanged: (on) => _set('merchant', on)),
        _title('Sipariş zorluğu'),
        farmGrid(3, [
          for (final (mode, title, text, good) in const [
            (FarmOrderMode.easy, 'Kolay', 'Çoğu tarladan.', 'carrot'),
            (FarmOrderMode.balanced, 'Karışık', 'Her şeyden biraz.', 'bread'),
            (FarmOrderMode.master, 'Usta', 'Çok aşamalı ürünler.', 'applePie'),
          ])
            _Option(
                title: title,
                text: text,
                icon: FarmIcon(good, size: 36),
                selected: s.orders == mode,
                onTap: () => _set('orders', mode.name)),
        ]),
        const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Yeni gelen siparişlerden başlar.',
                style: TextStyle(fontSize: 14, color: kFarmSoft))),
        const SizedBox(height: 14),
        OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
            onPressed: () => unawaited(showGuideBook(context)),
            icon: const FarmUiIcon('guide', size: 24),
            label: const Text("Ari'nin el kitabı")),
        // Yazı tipinin lisansı yazarının anılmasını ister (CC BY 3.0).
        const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
                'Bahçenin yazı tipi: Alagard, Hewett Tsoi (Pix3M), CC BY 3.0; '
                'Türkçe harfler eklendi.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: kFarmSoft))),
      ]);
    });
  }

  Widget _title(String text) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Text(text,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)));

  Widget _shared(FarmSettings saved) => ValueListenableBuilder(
      valueListenable: farmPlayers,
      builder: (_, __, ___) =>
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 14),
            const Text('Aşağıdaki ayarlar ikinizi de etkiler.',
                style: TextStyle(color: kFarmSoft)),
            if (saved.by case final by?)
              Text(
                  'Son değiştiren: ${farmPlayerName(by)}, '
                  '${_ago(math.max(0, store.now() - saved.at))}',
                  style: const TextStyle(fontSize: 14, color: kFarmSoft)),
          ]));
}

/// Resimli seçenek: resim, ad ve tek cümle.
class _Option extends StatelessWidget {
  const _Option(
      {required this.title,
      required this.text,
      required this.selected,
      required this.onTap,
      this.scene,
      this.icon,
      this.row = false});
  final String title, text;
  final String? scene;
  final Widget? icon;
  final bool selected, row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final picture = scene == null
        ? SizedBox(height: 40, child: Center(child: icon))
        : ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: SizedBox(
                height: 42,
                width: row ? 126 : double.infinity,
                child: CustomPaint(painter: _ScenePainter(scene!))));
    final words = Column(
        crossAxisAlignment:
            row ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title,
              textAlign: row ? TextAlign.start : TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(text,
              textAlign: row ? TextAlign.start : TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, height: 1.15, color: kFarmSoft)),
        ]);
    return Semantics(
        button: true,
        selected: selected,
        child: Stack(fit: StackFit.passthrough, children: [
          farmCard(
              row
                  ? Row(children: [
                      picture,
                      const SizedBox(width: 10),
                      Expanded(child: words),
                    ])
                  : Column(children: [
                      picture,
                      const SizedBox(height: 5),
                      words,
                    ]),
              selected: selected,
              tap: onTap,
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8)),
          if (selected)
            const Positioned(
                right: 4,
                top: 4,
                child: IgnorePointer(
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: kFarmLeaf, shape: BoxShape.circle),
                        child: Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(Icons.check,
                                size: 14, color: Colors.white))))),
        ]));
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle(
      {required this.icon,
      required this.title,
      required this.text,
      required this.value,
      required this.onChanged});
  final Widget icon;
  final String title, text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
      child: farmCard(
          Row(children: [
            icon,
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(text,
                      style: const TextStyle(
                          fontSize: 13, height: 1.15, color: kFarmSoft)),
                ])),
            const SizedBox(width: 6),
            Switch(
                value: value,
                activeThumbColor: Colors.white,
                activeTrackColor: kFarmLeaf,
                inactiveThumbColor: kFarmSoft,
                inactiveTrackColor: kFarmTrack,
                onChanged: onChanged),
          ]),
          tap: () => onChanged(!value)));
}

/// Mevsim ve havanın minik piksel manzarası (kareler tam sayı ölçekli).
class _ScenePainter extends CustomPainter {
  const _ScenePainter(this.scene);
  final String scene;
  static const _px = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = (size.width / _px).ceil(), h = (size.height / _px).ceil();
    final p = Paint()..isAntiAlias = false;
    void r(num x, num y, num rw, num rh, int color) => canvas.drawRect(
        Rect.fromLTWH(x * _px, y * _px, rw * _px, rh * _px),
        p..color = Color(color));

    void ground(int x, int width, int light, int dark) {
      r(x, h - 4, width, 4, light);
      r(x, h - 4, width, 1, dark);
    }

    // Yuvarlak tepeli ağaç; [cx] gövdenin solu, [spots] taçtaki benekler.
    void tree(int cx, int leaf, int shade, int spots) {
      r(cx, h - 7, 2, 4, 0xff7a4a2e);
      r(cx - 3, h - 12, 8, 5, leaf);
      r(cx - 2, h - 13, 6, 1, leaf);
      r(cx - 4, h - 11, 10, 3, leaf);
      r(cx - 3, h - 8, 8, 1, shade);
      r(cx - 2, h - 11, 1, 1, spots);
      r(cx + 1, h - 10, 1, 1, spots);
      r(cx + 3, h - 12, 1, 1, spots);
      r(cx - 3, h - 9, 1, 1, spots);
      r(cx + 4, h - 9, 1, 1, spots);
    }

    void sun(int x, int y) {
      r(x + 1, y, 3, 5, 0xffffd75a);
      r(x, y + 1, 5, 3, 0xffffd75a);
      r(x + 1, y + 1, 2, 2, 0xfffff0a8);
    }

    void cloud(int x, int y, int light, int dark) {
      r(x + 3, y, 5, 2, light);
      r(x + 1, y + 1, 10, 2, light);
      r(x, y + 2, 12, 2, light);
      r(x, y + 4, 12, 1, dark);
    }

    void season(String id, int x, int width) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(x * _px, 0, width * _px, size.height));
      final mid = x + width ~/ 2;
      // Geniş kartta ağacın iki yanı boş kalmasın.
      final roomy = width > 24;
      switch (id) {
        case 'spring':
          r(x, 0, width, h, 0xffbfe6f2);
          ground(x, width, 0xff8ccf5e, 0xff6fb548);
          tree(mid, 0xfff7a8c8, 0xffd97aa4, 0xffffe3ee);
          for (var i = 2; i < width; i += 7) {
            r(x + i, h - 3, 1, 1, i.isEven ? 0xffffffff : 0xffffd75a);
          }
          if (roomy) r(mid - 12, h - 7, 2, 1, 0xffffffff);
        case 'summer':
          r(x, 0, width, h, 0xff8fd6f5);
          ground(x, width, 0xff6fbf4a, 0xff4f9c38);
          tree(mid, 0xff4aa53c, 0xff33802c, 0xffe8402e);
          if (roomy) sun(x + width - 9, 2);
        case 'autumn':
          r(x, 0, width, h, 0xfff6ddb0);
          ground(x, width, 0xffc49a4c, 0xffa67c38);
          tree(mid, 0xffe07a2c, 0xffb4501c, 0xffffc04a);
          for (var i = 1; i < width; i += 5) {
            r(x + i, h - 3 + i % 2, 1, 1, 0xffc8451e);
          }
          if (roomy) {
            r(mid - 10, 4, 1, 1, 0xffe07a2c);
            r(mid + 10, 7, 1, 1, 0xffc8451e);
          }
        case 'winter':
          r(x, 0, width, h, 0xffa9c6e4);
          ground(x, width, 0xffffffff, 0xffdce9f6);
          tree(mid, 0xffeef6ff, 0xffb8cfe8, 0xff6d9a86);
          for (var i = 2; i < width; i += 6) {
            r(x + i, (i * 5) % (h - 5), 1, 1, 0xffffffff);
          }
      }
      canvas.restore();
    }

    switch (scene) {
      case 'calendar':
        const ids = ['spring', 'summer', 'autumn', 'winter'];
        final each = (w / 4).ceil();
        for (final (i, id) in ids.indexed) {
          season(id, i * each, each);
        }
      case 'look_old':
        season('summer', 0, w);
      case 'look_new':
        r(0, 0, w, h, 0xffa8cbc4);
        r(0, h - 6, w, 2, 0xff5f8745);
        ground(0, w, 0xff7fa350, 0xffa3be63);
        tree(w ~/ 2, 0xff3f6e48, 0xff2c5044, 0xff8cb35a);
      case 'sky_auto':
        r(0, 0, w, h, 0xff9ed4ee);
        sun(w ~/ 2 - 7, 2);
        cloud(w ~/ 2 - 4, 5, 0xffffffff, 0xffcfdde8);
      case 'sky_clear':
        r(0, 0, w, h, 0xff8fd6f5);
        final x = w ~/ 2 - 2;
        sun(x, 5);
        for (final (dx, dy) in const [(2, -3), (2, 6), (-3, 2), (6, 2)]) {
          r(x + dx, 5 + dy, dx == 2 ? 1 : 2, dx == 2 ? 2 : 1, 0xffffd75a);
        }
      case 'sky_wet':
        r(0, 0, w, h, 0xff6f87a4);
        cloud(w ~/ 2 - 6, 2, 0xffdfe6ee, 0xffaab8c8);
        for (var i = 0; i < 6; i++) {
          r(w ~/ 2 - 6 + i * 2, 8 + (i * 3) % 4, 1, 2, 0xffbfe4ff);
        }
      default:
        season(scene, 0, w);
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.scene != scene;
}
