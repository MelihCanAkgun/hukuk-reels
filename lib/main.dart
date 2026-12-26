import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app/theme.dart';
import 'core/services/audio_service.dart';
import 'core/services/invite_bridge.dart';
import 'core/services/progress_service.dart';
import 'features/game/block_battle_lobby.dart';
import 'features/game/game_art_warmup.dart';
import 'features/gate/access_gate.dart';
import 'features/garden/garden_alerts.dart'
    if (dart.library.js_interop) 'features/garden/garden_alert_banner.dart'
    as garden;
import 'features/garden/garden_screen.dart' show openGarden;
import 'features/shell/home_shell.dart';
import 'core/services/sfx_service.dart';
import 'core/utils/font_prewarm.dart';
import 'core/widgets/graphics_warmup.dart';
import 'features/look2/look.dart';
import 'core/widgets/web_safe_area.dart';

void main() async {
  // Tarayıcı geçmişine giriş eklenmez. Böylece iPhone'da kenardan sağa
  // kaydırma Safari'nin "geri" gezinmesini (açılıştaki yükleme ekranının
  // eski görüntüsü, birkaç saniyelik takılma) tetiklemez; hareketi
  // Flutter'ın kendi iOS geri kaydırması karşılar ve önceki ekrana döner.
  setUrlStrategy(null);
  WidgetsFlutterBinding.ensureInitialized();

  // Kalıcı ilerleme deposunu ve müziği hazırla.
  await ProgressService.instance.init();
  await loadLook();
  // Audio must never hold the first frame hostage.
  unawaited(AudioService.instance.init());
  unawaited(SfxService.instance.init());

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(const HukukReelsApp());

  // Bildirimdeki 1v1 davetine dokunuldu: lobi oda koduyla açılır. Dinleme ilk
  // kareden sonra başlar; açılışı sağlayan davet o an teslim edilir.
  // Açık lobi/oyun ekranları kapanır; tek lobi davetteki odaya katılır.
  // Emoji/sembol yazı tipleri ilk kareden hemen sonra, kullanıcı bir ekrana
  // girmeden yüklensin (yoksa kullanım sırasında takılma yapar).
  WidgetsBinding.instance.addPostFrameCallback(
      (_) => Timer(const Duration(milliseconds: 400), prewarmFallbackFonts));
  // Oyun sprite'ları, katmanları ve ödül yazıları da arkada, GPU'yu
  // bekletmeden hazırlanır (GPU programlarının ısıtması: GraphicsWarmup).
  WidgetsBinding.instance.addPostFrameCallback(
      (_) => Timer(const Duration(milliseconds: 2500), warmGameArt));

  // Erişim kapısı kapalıyken hiçbir şey açılmaz; davet kapı açılınca işlenir.
  WidgetsBinding.instance.addPostFrameCallback(
      (_) => listenInvites((room) => AccessGate.whenUnlocked(() {
            BlockBattleLobby.inviteOpened = true;
            final nav = navigatorKey.currentState;
            if (nav == null) return;
            nav.popUntil((route) => route.isFirst);
            nav.push(MaterialPageRoute<void>(
                builder: (_) => BlockBattleLobby(invite: room)));
          })));
}

final navigatorKey = GlobalKey<NavigatorState>();

void _openGarden() => AccessGate.whenUnlocked(() {
      final context = navigatorKey.currentState?.overlay?.context;
      if (context != null) unawaited(openGarden(context));
    });

class HukukReelsApp extends StatelessWidget {
  const HukukReelsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hukuk Reels · Oyunlar',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      // Türkçe tarih/saat seçicileri ve Material metinleri.
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // iPhone'un ana ekran çizgisi ve çentiği için güvenli alan (web).
      // GraphicsWarmup: efektlerin GPU programları açılışta derlenir.
      builder: (context, child) =>
          GraphicsWarmup(child: WebSafeArea(child: garden.GardenAlertBanner(
            unlocked: AccessGate.unlocked,
            open: _openGarden,
            child: child!,
          ))),
      // Alt sekmeler: Ana sayfa, Oyunlar, Çalış, Profil. Oyuncu kodu
      // olmayan cihaz yalnız erişim kapısını görür.
      home: const AccessGate(child: HomeShell()),
    );
  }
}
