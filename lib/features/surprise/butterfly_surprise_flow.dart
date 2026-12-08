import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/progress_service.dart';
import '../home/home_store.dart';
import 'butterfly_config.dart';
import 'butterfly_overlay.dart';
import 'butterfly_poem_screen.dart';

Route<void> _fade(Widget page) => PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
    );

/// Güncellemeden sonraki ilk açılış: ana ekranda uçan kelebek → şiir.
/// Kelebek yakalanınca ya da süre dolunca şiir sayfası açılır ve şarkı çalar.
/// Sürpriz, şiir sayfası açılırken görülmüş sayılır; ondan önce uygulama
/// kapanırsa (ya da katman iptal olursa) bir sonraki açılışta kelebek yeniden
/// gelir. ari'ye ve mqcan'a ([HomeStore.seesButterfly]) gösterilir.
Future<void> showButterflySurprise(BuildContext context) async {
  if (!HomeStore.instance.seesButterfly) return;
  // Şarkı kelebek uçarken önceden yüklenir: iOS, 3. dokunuşta ancak hazır
  // kaynağı beklemeden çalabilir.
  unawaited(AudioService.instance.prepareSpecial(kButterflySong));
  final outcome = await showButterflyOverlay(
    context,
    // Son dokunuşun içinde senkron: web'de ses için kullanıcı etkileşimi şart.
    onCaught: () {
      if (HomeStore.instance.seesButterfly) {
        unawaited(AudioService.instance.playSpecial(kButterflySong));
      }
    },
  );
  // İptal edildiyse (ya da bu arada oyuncu değiştiyse) görülmüş sayılmaz.
  if (outcome == ButterflyOutcome.cancelled ||
      !context.mounted ||
      !HomeStore.instance.seesButterfly) {
    return;
  }
  if (outcome == ButterflyOutcome.timedOut) {
    // Dokunuş olmadığından en iyi çaba; tarayıcı engellerse şiir sayfasının
    // "dokun" yedeği devreye girer.
    unawaited(AudioService.instance.playSpecial(kButterflySong));
  }
  await ProgressService.instance.setButterflySurpriseSeen(true);
  if (!context.mounted) return;
  await Navigator.of(context).push(_fade(const ButterflyPoemScreen()));
}

/// Bahçedeki şiir çiçeği: şiiri istediği zaman yeniden aç (ari ve mqcan). Dokunuşun
/// içinden çağrılmalı (şarkı senkron başlatılır).
Future<void> openButterflyPoem(BuildContext context) async {
  if (!HomeStore.instance.seesButterfly) return;
  unawaited(AudioService.instance.playSpecial(kButterflySong));
  await Navigator.of(context).push(_fade(const ButterflyPoemScreen()));
}
