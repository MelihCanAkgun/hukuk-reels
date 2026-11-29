/// Şiir sayfası açılınca çalan şarkı (AppConfig.musicTracks içinde olmalı).
const String kButterflySong = 'assets/audio/Sen_Yokken.m4a';

/// Kelebeği "yakalamak" için gereken dokunuş sayısı.
const int kButterflyCatchTaps = 3;

/// Bu süre dolunca kelebek dokunulmasa da şiir sayfası açılır.
const Duration kButterflyAutoOpen = Duration(seconds: 10);

/// ari'ye gönderilecek bildirim metni (sunucu 1–180 karakter kabul eder).
const String kButterflyNotificationText =
    'Vadide bir kelebek belirdi. Yakalayabilir misin birtanem 😔';
