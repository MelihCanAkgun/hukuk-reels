import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hukuk_reels/core/config/app_config.dart';
import 'package:hukuk_reels/core/services/progress_service.dart';
import 'package:hukuk_reels/features/surprise/butterfly_config.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await ProgressService.instance.init();
  });

  test('AppConfig.musicTracks kButterflySong iceriyor ve son eleman', () {
    expect(AppConfig.musicTracks, contains(kButterflySong));
    expect(AppConfig.musicTracks.last, kButterflySong);
  });

  test('sarki dosyasi mevcut ve boyutu 1 MB uzerinde', () {
    final file = File(kButterflySong);
    expect(file.existsSync(), isTrue);
    expect(file.lengthSync(), greaterThan(1024 * 1024));
  });

  test('bildirim metni sinirlar icinde ve beklenen metinle birebir ayni', () {
    final trimmedLen = kButterflyNotificationText.trim().length;
    expect(trimmedLen, inInclusiveRange(1, 180));
    expect(
      kButterflyNotificationText,
      'Vadide bir kelebek belirdi. Yakalayabilir misin birtanem 😔',
    );
  });

  test('dokunus sayisi ve otomatik acilma suresi sabitleri dogru', () {
    expect(kButterflyCatchTaps, 3);
    expect(kButterflyAutoOpen, const Duration(seconds: 10));
  });

  test('ProgressService kelebek goruldu bayragi kalici ve bagimsiz', () async {
    final prefs = await SharedPreferences.getInstance();

    expect(ProgressService.instance.butterflySurpriseSeen, isFalse);
    expect(
      prefs.containsKey(ProgressService.kButterflySurpriseSeenKey),
      isFalse,
    );
    expect(ProgressService.instance.flowerSurpriseSeen, isFalse);

    await ProgressService.instance.setButterflySurpriseSeen(true);
    expect(ProgressService.instance.butterflySurpriseSeen, isTrue);
    expect(
      prefs.getBool(ProgressService.kButterflySurpriseSeenKey),
      isTrue,
    );
    expect(ProgressService.instance.flowerSurpriseSeen, isFalse);

    // Çiçek bayrağı açıkken kelebek bayrağını sıfırlamak çiçeği etkilemez.
    await ProgressService.instance.setFlowerSurpriseSeen(true);
    expect(ProgressService.instance.flowerSurpriseSeen, isTrue);

    await ProgressService.instance.setButterflySurpriseSeen(false);
    expect(ProgressService.instance.butterflySurpriseSeen, isFalse);
    expect(
      prefs.containsKey(ProgressService.kButterflySurpriseSeenKey),
      isFalse,
    );
    expect(ProgressService.instance.flowerSurpriseSeen, isTrue);
    expect(
      prefs.getBool(ProgressService.kFlowerSurpriseSeenKey),
      isTrue,
    );

    await ProgressService.instance.setFlowerSurpriseSeen(false);
  });
}
