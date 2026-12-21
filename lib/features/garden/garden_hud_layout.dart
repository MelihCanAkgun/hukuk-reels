// Bahçe düğmelerinin ekrana göre yerleşimi. Dikeyde düğmeler altta tek
// sıradır; yatayda iki elle tutulan cihazın baş parmaklarına denk gelen yan
// sütunlara geçer ve ortayı bahçeye bırakır. Tablette düğmeler büyür.
import 'dart:math';

import 'package:flutter/material.dart';

@immutable
class GardenHudLayout {
  const GardenHudLayout._(this.view, this.safe, this.rails, this.tablet);

  factory GardenHudLayout.of(Size view, EdgeInsets safe) => GardenHudLayout._(
        view,
        safe,
        view.width > view.height * 1.1 && view.width >= 560,
        view.shortestSide >= 600,
      );

  final Size view;
  final EdgeInsets safe;

  /// Yatay düzen: sol ve sağ sütun.
  final bool rails;
  final bool tablet;

  double get left => safe.left + 10;
  double get right => safe.right + 10;
  double get top => safe.top + 8;
  double get bottom => safe.bottom + 10;

  /// Ana düğmenin kenarı.
  double get button => tablet
      ? 54
      : rails
          ? 46
          : 38;
  double get icon => tablet
      ? 36
      : rails
          ? 30
          : 24;
  double get gap => tablet ? 10 : 7;

  /// Kameranın yan sütunlar için kenardan taşma payı.
  double get sidePad => rails ? max(left, right) + button + 8 : 0;

  /// Köşedeki kapat ve ayarlar düğmesi.
  double get corner => tablet ? 46 : 38;
  double get cornerIcon => tablet ? 30 : 24;

  /// Yerleştirme oklarının bir tuşu.
  double get pad => tablet ? 54 : 42;

  /// Sütunun düşey yeri: telefonda en altta (baş parmak köşede), tablette
  /// kenarı ortasının biraz altından tutan elin hizasında.
  Alignment get railAlign =>
      tablet ? const Alignment(0, .45) : Alignment.bottomCenter;

  /// Görev şeridi: yatayda üst köşelerin arasında, dikeyde onların altında.
  double get tickerTop => rails ? top : top + corner + 4;
  double get tickerLeft => rails ? left + 2 * (corner + gap) + 8 : left;
  double get tickerRight => rails ? right + min(230, view.width * .32) : right;
  double get toastTop => rails ? top + corner + 8 : top + corner + 32;

  /// Seviye ve yükseltme panelleri: yatayda sağ sütunun soluna açılır.
  double get panelRight => rails ? right + button + 10 : right;
  double get panelBottom => rails ? bottom : bottom + 48;
}
