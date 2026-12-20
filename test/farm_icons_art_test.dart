import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hukuk_reels/core/utils/pixel_canvas.dart';
import 'package:hukuk_reels/features/farm/farm_icons_art.dart';
import 'package:hukuk_reels/features/farm/farm_rules.dart';

import 'preview_sheet.dart';

const List<String> _uiIconIds = [
  'barn',
  'orders',
  'water',
  'seed',
  'sickle',
  'clock',
  'lock',
  'heart',
  'coin',
];

bool _samePixels(PixelCanvas a, PixelCanvas b) {
  if (a.width != b.width || a.height != b.height) return false;
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      if (a.pixel(x, y) != b.pixel(x, y)) return false;
    }
  }
  return true;
}

int _opaqueCount(PixelCanvas c) {
  var n = 0;
  for (var y = 0; y < c.height; y++) {
    for (var x = 0; x < c.width; x++) {
      if (c.pixel(x, y).a > 0) n++;
    }
  }
  return n;
}

/// Simgeyi [bg] zeminli 14×14 kutuya ortalar (önizleme sayfası için).
PixelCanvas _onTile(PixelCanvas icon, ui.Color bg) {
  final tile = PixelCanvas(icon.width + 2, icon.height + 2)
    ..fillRect(
      ui.Rect.fromLTWH(
        0,
        0,
        (icon.width + 2).toDouble(),
        (icon.height + 2).toDouble(),
      ),
      bg,
    );
  tile.blit(icon, 1, 1);
  return tile;
}

void main() {
  test('kGoodIconSize 12 ve bütün ürünler + arayüz simgeleri geçerli', () {
    expect(kGoodIconSize, 12);
    expect(kFarmGoods, hasLength(14));

    final allNamed = <(String, PixelCanvas)>[
      for (final g in kFarmGoods) ('good:${g.id}', paintGoodIcon(g.id)),
      ('good:__unknown__', paintGoodIcon('__unknown__')),
      for (final id in _uiIconIds) ('ui:$id', paintFarmUiIcon(id)),
    ];

    for (final (name, canvas) in allNamed) {
      // Tam boyut 12×12.
      expect(canvas.width, kGoodIconSize, reason: '$name genişlik');
      expect(canvas.height, kGoodIconSize, reason: '$name yükseklik');

      // Boş olmamalı ve saydam zemin (dolu kare değil) taşımalı.
      final opaque = _opaqueCount(canvas);
      expect(opaque, greaterThan(20), reason: '$name çok boş ($opaque px)');
      expect(opaque, lessThan(kGoodIconSize * kGoodIconSize),
          reason: '$name saydam zemin içermeli');

      // Köşeler saydam (yuvarlatılmış 1px dış hat 12×12 içine sığar).
      expect(canvas.pixel(0, 0).a, 0, reason: '$name sol-üst köşe saydam');
      expect(canvas.pixel(11, 0).a, 0, reason: '$name sağ-üst köşe saydam');
      expect(canvas.pixel(0, 11).a, 0, reason: '$name sol-alt köşe saydam');
      expect(canvas.pixel(11, 11).a, 0, reason: '$name sağ-alt köşe saydam');
    }
  });

  test('determinizm: aynı girdi her zaman birebir aynı pikselleri üretir', () {
    for (final g in kFarmGoods) {
      expect(
        _samePixels(paintGoodIcon(g.id), paintGoodIcon(g.id)),
        isTrue,
        reason: 'good:${g.id}',
      );
    }
    expect(
      _samePixels(paintGoodIcon('nope1'), paintGoodIcon('nope2')),
      isTrue,
      reason: 'bilinmeyen kimlikler aynı soru işaretli kutuyu döner',
    );
    for (final id in _uiIconIds) {
      expect(
        _samePixels(paintFarmUiIcon(id), paintFarmUiIcon(id)),
        isTrue,
        reason: 'ui:$id',
      );
    }
  });

  test('14 ürün + 9 arayüz simgesi + bilinmeyen kutu çift olarak farklı', () {
    final items = <(String, PixelCanvas)>[
      for (final g in kFarmGoods) ('good:${g.id}', paintGoodIcon(g.id)),
      for (final id in _uiIconIds) ('ui:$id', paintFarmUiIcon(id)),
      ('good:__unknown__', paintGoodIcon('__unknown__')),
    ];
    expect(items, hasLength(24));

    for (var i = 0; i < items.length; i++) {
      for (var j = i + 1; j < items.length; j++) {
        expect(
          _samePixels(items[i].$2, items[j].$2),
          isFalse,
          reason: '${items[i].$1} ile ${items[j].$1} aynı piksel olmamalı',
        );
      }
    }
  });

  test('PREVIEW=1 verilirse açık ve koyu zeminli ×4 önizleme sayfası yazar',
      () async {
    if (!previewEnabled) return;

    const lightBg = ui.Color(0xFFFFF4DE); // Uygulama parşömen/kart zemini.
    const darkBg = ui.Color(0xFF2B1A0E); // Uygulama koyu ahşap HUD zemini.

    final goodsRow1 = [
      for (final g in kFarmGoods.take(7)) paintGoodIcon(g.id),
    ];
    final goodsRow2 = [
      for (final g in kFarmGoods.skip(7)) paintGoodIcon(g.id),
    ];
    final uiRow = [
      for (final id in _uiIconIds) paintFarmUiIcon(id),
      paintGoodIcon('__unknown__'),
    ];

    final rows = <List<PixelCanvas>>[
      [for (final s in goodsRow1) _onTile(s, lightBg)],
      [for (final s in goodsRow1) _onTile(s, darkBg)],
      [for (final s in goodsRow2) _onTile(s, lightBg)],
      [for (final s in goodsRow2) _onTile(s, darkBg)],
      [for (final s in uiRow) _onTile(s, lightBg)],
      [for (final s in uiRow) _onTile(s, darkBg)],
    ];

    const outPath = 'build/previews/farm/icons.png';
    await writeSheet(
      outPath,
      rows,
      scale: 4,
      pad: 3,
      bg: const ui.Color(0xFF6E7580),
    );
    expect(File(outPath).existsSync(), isTrue);
  });
}
