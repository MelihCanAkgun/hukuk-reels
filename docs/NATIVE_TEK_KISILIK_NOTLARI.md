# Native ve tek kişilik sürüm notları (Aşk Bahçesi)

> **Bu iş henüz başlamadı.** Melih (2026-12-22) oyunu ileride bağımsız bir uygulama olarak Google Play Store ve App Store'a çıkarabileceğini söyledi. İş açıldığında **önce aşağıdaki soruları ona yeniden sor**; "tam olarak ne istediğimi ayrıntılı açıklayacağım" dedi. Bu dosyadaki tasarım fikirleri karar değildir.

## Melih'in şimdiden söyledikleri

- Oyun native ve **tek kişilik** olacak. Bugün eklenen her özellik buna göre yeniden tasarlanabilir kalmalı.
- Oyun ilk açılışta karışık gelip oyuncuyu **korkutmamalı**. Özellikler **aşama aşama** açılmalı.

## O gün sorulacaklar

1. Partnerli mod tümüyle kalkıyor mu, yoksa isteğe bağlı mı kalıyor?
2. Kayıt yalnız cihazda mı, bulut yedeği (iCloud / Google Play) olacak mı?
3. Mevcut bahçeler yeni uygulamaya taşınacak mı?
4. Ücret modeli: ücretli, reklamlı, uygulama içi satın alma ya da tamamen ücretsiz?
5. Yalnız bahçe mi, öteki oyunlar ve hukuk içeriği de gelecek mi? Altın yalnız çiftlikten mi kazanılacak?
6. Adı, simgesi ve hedef yaş grubu? (Çocuklara yönelikse mağaza kuralları değişir.)
7. Hangi diller?
8. Aşama aşama açılma: hangi özellik hangi seviyede? (Aşağıdaki taslaktan başlanabilir.)

## Bugünkü yapı ve taşınması

| Parça | Bugün | Tek kişilikte |
|---|---|---|
| Kurallar (`farm_rules.dart`, `farm_settings.dart`) | Saf Dart, sunucuyla eş | Aynen kullanılır |
| Durum (`FarmState`, `FarmSettings`) | JSON'dan okunur | Aynı JSON cihazda saklanır |
| İşlemler (`FarmTransport`) | Worker'a istek | Aynı arayüzü uygulayan yerel bir `FarmTransport` |
| İş mantığı (`backend/src/farm*.js`) | Yalnız sunucuda | Dart'a taşınmalı. **En büyük iş budur.** Saf işlevler (`farm_requests.js`) kolay, SQL koşulları tek kişilikte gerekmez |
| Cüzdan, market, çanta (`WalletStore`, `wallet.js`) | Sunucuda | Aynı kalıpta yerel depo gerekir |
| Ağaç kesme ve temizlik (`garden_wood.dart` ↔ `wood.js`, `cut.js`) | Tablolar saf Dart, işlem sunucuda | Tablolar aynen kalır; `sync.cut` yerel uygulanır (odun, aşk puanı, fidan) |
| Marangoz (`kWoodBuilds`, `craft.js`) | Tablo saf Dart, işlem sunucuda | Aynı tabloyla yerel işlem |
| Yerleşim (`GardenSyncApi`) | Eşitleme | Yerel kayıt; arayüz zaten soyut |
| Bildirimler (`garden_push.js`) | Web push | Yerel zamanlanmış bildirim |
| Web'e özgü köprüler (`social_bridge`, `web/*.js`) | Tarayıcı | Native karşılıkları |

## Yeni özellik eklerken uyulacak ilkeler

1. Sayı ve kurallar saf Dart'ta durur; ekran koduna gömülmez.
2. İstekler `FarmTransport` / `GardenSyncApi` / `WalletStore` arkasında kalır; ekranlar ağı bilmez.
3. Rastgelelik ve saat dışarıdan verilir (`rng`, `now`), böylece Dart'a taşınıp sınanabilir.
4. "İkiniz", "partnerin" gibi sözler özelliğin çalışması için şart olmaz; tek oyuncuda metni değişen, kuralı aynı kalan bir özellik tasarlanır.
5. Her özelliğin bir açılma seviyesi olur.
6. Sık yapılan iş eşyanın yanındaki baloncuktan (`FarmTray`), ikinci derecedeki iş alttaki kutucuklardan (`GardenSelectBar`) yapılır; büyük sayfa yalnız "Ayrıntı"dan açılır. Bu düzen dokunmatik native sürümde de aynen kalır.

## Partnerliğe bağlı özellikler ve tek kişilik karşılığı

| Özellik | Bugün | Tek kişilik fikri |
|---|---|---|
| Balon sandıkları | İkiniz doldurursunuz ("Sen" / "Partnerin") | Tek oyuncu doldurur, sandık sayısı seviyeyle artar |
| Bahçe ayarları | İkinizi de etkiler, değiştiren görünür | Kişisel ayar |
| Ustalar | Kişi başı bir usta | İki usta aynı oyuncunun |
| Altın ve ambar | Ortak | Kişisel |
| Oyunlardan altın | Öteki oyunlardan gelir | Çiftlik kendi ekonomisini döndürmeli |
| Hediye tabelaları, aşk puanı, kavuşma öğeleri | Çifte özel | Kaldırılır ya da "bahçe puanı" gibi genelleştirilir |
| Tüccar, siparişler, ziyaretçiler, görev defteri | Ortak | Kural değişmeden çalışır |

## Aşamalı açılma taslağı

| Aşama | Açılan |
|---|---|
| 1 | Tek tarla, buğday, hasat, ambar |
| 2 | Sipariş panosu |
| 3 | Pazar ve yerleştirme |
| 4 | Yem ve kümes |
| 5 | İlk atölye (fırın) ve iş sırası |
| 6 | Ziyaretçiler, görev defteri |
| 7 | Yükseltmeler ve ustalar |
| 8 | Tüccar, meyveler, mandıra, ağaç kesme ve marangoz |
| 9 | Balon, araziler, pasta tezgâhı ve özel siparişler |
| 10 | Bahçe ayarları, süslerin etki alanları |

Henüz açılmayan düğmeler ekranda hiç görünmez; açılınca Ari kısa bir rehberle tanıtır.
