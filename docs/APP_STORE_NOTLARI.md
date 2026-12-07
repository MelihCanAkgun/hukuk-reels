# App Store / native yayın notları

2026-12-07 tarihli değerlendirme. Karar: **şimdilik rafta.** Apple kurallarına dayalı bir değerlendirmedir; inceleme sonucu garanti edilemez.

## Seçenekler: uygulamayı yalnız ikimize kapatmak

1. **TestFlight dahili test.** Önerilen yol.
   - App Store incelemesi yok, mağazada görünmez.
   - İki kişi App Store Connect'e ekip üyesi olarak eklenir.
   - Her derleme 90 gün geçerli.
   - Apple Developer Program gerekir (yıllık 99 $).
   - Müzikler ve oyun adları değişmeden kalabilir.
2. **Listelenmemiş dağıtım (Unlisted).**
   - Aramada çıkmaz, yalnız bağlantıyla indirilir.
   - Başvuru formuyla istenir, kabulü Apple'ın kararıdır.
   - Normal App Review'dan geçer.
3. **Herkese açık ama girişli.**
   - Davet kodu ya da hesap olmadan içine girilemez.
   - İnceleme ekibine deneme hesabı verilmeli.
   - Hesap oluşturulabiliyorsa uygulama içinden hesap silme zorunlu.

## App Review (özgünlük: 4.1 kopya, 4.3 spam, 5.2 fikri mülkiyet) riskleri

- **Müzikler (kesin red):** `assets/audio` içinde 18 ticari şarkı var, lisanssız. Çıkarılmalı ya da yerine Apple Music bağlantısı konmalı. TestFlight'ta sorun değil.
- **Block Blast:** Adı başka bir şirketin uygulamasıyla birebir aynı. Kuralları da orijinale yakın tutuldu (bkz. `APPLE_GAME_REVIEW.md`). Ad, ikon, logo, renk düzeni ve mağaza metni özgünleştirilmeli. Oynanış türü (8×8 blok bulmaca) serbest.
- **Flappy Cat:** "Flappy" kelimesi Apple'da geçmişte topluca reddedildi. Ad ve kahraman değişmeli; tür serbest.
- **Subway Silly:** Subway Surfers'ı çağrıştırıyor, adı değişmeli.
- **Silly Yumak, Adliye Kulesi:** Düşük risk (tür benzerliği serbest, adlar ve görseller özgün).

## Native taşıma için kod işleri

1. **Sosyal katman:** `web/social.js` içinde (sıralama, haftalık, 1v1, filmler, bildirimler); native'de taslak hâlinde. Dart'a taşınmalı (HTTP ve WebSocket). En büyük iş bu.
2. **Bildirim:** Worker yalnız Web Push gönderiyor. APNs desteği ve Apple anahtarı gerekli.
3. **Web köprüleri:** `lib/core/services/*_bridge_web.dart` altında 11 köprü var. Ses oturumu, avatar yükleme, notlar, davet ve bağlantı native'e yazılmalı. Güncelleme, motor seçimi ve service worker gerekmez.
4. **App Store için zorunlu:**
   - Hesap silme.
   - Kullanıcı içeriğinde (film yorumları, not panosu) şikâyet ve engelleme.
   - Gizlilik politikası ve gizlilik etiketi.
   - İnceleme için deneme hesabı.
5. **TMDB:** Kaynak belirtilmeli.
6. **Soru bankası:** Kaynağı kontrol edilmeli (ÖSYM ya da kitaptan alındıysa telif riski var).

## Hazır olanlar

- iOS/macOS runner'ları.
- Uygulama kimliği `com.melihcanakgun.hukukreels`.
- İkonlar.
- Native sürüm Impeller ile çizilir; iPhone'daki web yazı bozulması gibi sorunlar orada olmaz.
