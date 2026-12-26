# Günışığı Fırını · Build 3 sonrası mağaza ve reklamlar

**27 Aralık 2026 · [1.0.0 (4)](https://appstoreconnect.apple.com/teams/3fdf1fac-2adf-4d3c-95a1-9ff86fb620f3/apps/6851883701/testflight/ios/5b789c72-3482-4f7d-bf7d-d1435c49caef)** yalnız kişisel TestFlight grubunda test ediliyor. [İmza ve yükleme doğrulaması](ios.md) Build 4’e, aşağıdaki oyun ve cihaz kontrolleri RC5 değişikliklerine aittir.

Bu çalışma [Build 3 kaynağından](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/commit/722dea2449dfb47ccc29aa577c061a37a70d0682) ayrıldı. TestFlight’taki Build 3 yeni özellikleri içermez. RC5 için iOS 1.0.0 (4) ve Android versionCode 17 yapılandırıldı. Android sayacı yeni bir APK üretildiği anlamına gelmez.

## Oyun içindeki kurallar

- İlk gün reklamsızdır. İkinci gün hazırlıktan itibaren oyun ekranının altında, mağazada ve gün sonunda aynı banner birimi kullanılır. Oyun sırasında banner için ayrı bir şerit ve dokunma aralığı ayrılır. Alan sığmazsa veya yükleme başarısız olursa yer oyuna geri verilir.
- Kayıt iki yeni oyun günü tamamladığında **Yeni güne başla** dokunuşuyla, kayıt başarıyla yazıldıktan sonra, yalnızca hazır geçiş reklamı bir kez gösterilebilir. Geç yüklenen reklam vardiyayı bölmez. Kapanışta ödüllü reklam izlendiğinde geçiş reklamı atlanır. Mevcut `remove_banners` sahipleri her iki zorunlu yerleşimden muaftır. Ödüllü reklamlar isteğe bağlıdır.
- Hazırlıkta **Ekip** ekranında işe alınmış kasiyer ve raf çırağı için ayrı ayrı reklam izlenebilir. Kazanım, çalışanı o vardiyaya alır ve yalnız o gün kasiyerin 18 veya çırağın 24 para tutarındaki maaşını karşılar. İşe alma bedelleri ve erişim koşulları korunur.
- İkinci gün açılan 2× hızın başlangıç hakkı mobilde kayıt başına 600 gerçek saniyedir. Yalnız 2× etkin ve oyun ilerliyorken düşer. Duraklatma, arka plan ve 1× kullanımı süre tüketmez. Bitince 1× hızına dönülür. Hız düğmesinden tamamlanan her yeni reklam 600 saniye sağlar. Reklam köprüsü olmayan masaüstünde süre sınırı yoktur.
- Şema 12, mevcut kayda başlangıç süresini bir kez tanımlar ve eski günleri reklam sayacına katmaz. Ödüller kazanım bildirimiyle aynı deneme için bir kez işlenir. Erken kapatma ve yükleme hatası ödül vermez. Satıştan gelen gün sonu teklifi ayrı tutulur.

## Mağaza → Para

[App Store Connect](https://appstoreconnect.apple.com/apps/6851883701/distribution/iaps) üzerinde üç tüketilebilir ürün taslağı oluşturuldu. Apple kimliklerinin başına `com.firinsimulator.bakery.` eklenir. Android kısa kodu doğrudan kullanır. Oyunda yerel fiyat mağazadan gelir.

| Oyun parası | Ürün kodu | ABD baz fiyatı | Apple taslağı |
| ---: | --- | ---: | --- |
| 150 | `coins_150` | 0,99 USD | [6852543062](https://appstoreconnect.apple.com/apps/6851883701/distribution/iaps/6852543062) |
| 500 | `coins_500` | 2,99 USD | [6852543008](https://appstoreconnect.apple.com/apps/6851883701/distribution/iaps/6852543008) |
| 1.200 | `coins_1200` | 5,99 USD | [6852543069](https://appstoreconnect.apple.com/apps/6851883701/distribution/iaps/6852543069) |

Üçünde de Türkçe ve en-US metinleri, inceleme notları ve 142/175 bölge seçimi kaydedildi. Otomatik bölge ekleme kapalı. Taslakların durumu **Prepare for Submission**. Satışa uygunluk ve inceleme onayı henüz doğrulanmadı.

Doğrulanmış, yeni bir işlem kasaya eklenir. Faaliyet kârı değişmez. İşlem özeti ve bakiye birlikte kaydedilir. Yedek de yazılmadan işlem StoreKit’te bitirilmez veya Play’de tüketilmez. Aynı işlem tekrar ulaştığında ikinci kez para eklenmez. Kalıcı hakları geri yüklemek tüketilmiş paketleri yeniden ödemez. Bakiye yereldir. Cihazlar arası sunucu eşitlemesi, iki kayıt kopyasının birden silinmesi ve harcanmış tutarın iade sonrası otomatik geri alınması kapsam dışındadır.

## AdMob

Yayıncı öneki `ca-app-pub-6107626869594815`. İki uygulamada da mevcut banner ve mağaza ödülüne ek olarak üçer yeni birim açıldı. [iOS eşlemesi](../native/ios/prepare.py) ve [Android eşlemesi](../native/android/bridge.gradle) aşağıdaki son ekleri kullanır.

| Kullanım | [iOS](https://admob.google.com/v2/apps/9084780266/adunits/list) | [Android](https://admob.google.com/v2/apps/3564171913/adunits/list) |
| --- | --- | --- |
| Uygulama | `~9084780266` | `~3564171913` |
| Banner | `/3783663769` | `/4155887216` |
| Gün sonu ödülü | `/1129580260` | `/3629594406` |
| Gün geçişi | `/8826432411` | `/9876945151` |
| Ekip · bir vardiya | `/1550577623` | `/9923891665` |
| 2× · 10 dakika | `/1989561322` | `/1500119506` |

AdMob’da iOS 1.0.0 test modu açık. İmzasız iOS ve Android debug Google demo kimliklerini kullanır. Avrupa TR/EN ve ABD eyaletleri mesajları iki uygulamada yayımlanmış durumda. Reklam istekleri UMP uygunluğuna bağlıdır. Mağaza bağlantısı ve inceleme tamamlanana dek konsol iki uygulamada da sınırlı gösterim bildiriyor.

## Doğrulama

- [Godot 4.7.2](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52010844661) üzerinde 3.326 kontrol geçti. Ödeme, süre ve gün akışı 218, banner yerleşimi 55, mağaza ve dokunma 432, canlı oyun 236, vardiya kuralları 980, önceki oynanış 1.405 kontrol içeriyor. Ayrı iOS başsız oyun koşusu sıfır hatayla bitti.
- [Android](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52008898714) için Java debug derlemesi ve yinelenen sınıf kontrolü geçti. Play ödemesi ve imzalı paket bu testin dışındadır.
- [İmzasız cihaz arşivi](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52009983574) Xcode 27.2 ve iOS 27.2 SDK ile oluşturuldu. Bu işlem App Store Connect’e dosya yüklemez.
- [Apple’ın yerel StoreKit oturumu](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52010498117) iki testi de geçti. Beş ürün, üç farklı para alımı, ikinci 150’lik alım, iptal, yeniden başlatma, geri yükleme ve iki kalıcı hakkın iadesi denendi. Bu koşu Xcode’un yerel kataloğunu kullandı.
- [iPhone 12 simülatörü](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52008493658) 95/95 geçti. 75 kontrol oyunda ve platform bağlantısıyla, 20 kontrol ayrı test sağlayıcısıyla yapıldı. StoreKit iki dilde beş gerçek ürünün fiyatını döndürdü. Üç para paketinin ABD fiyatları 0,99 / 2,99 / 5,99 USD. Mağazada Google test bannerı göründü. [Geçici test arşivindeki](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52008493658/artifacts/17936033184) `iphone12-ios-en-coins.png` görüntüsü 2532×1170, üç fiyat aynı ekranda. Simülatör için grafik maliyeti azaltıldı. Bu koşu fiziksel cihazda satın alma veya gerçek birimden ödül teslimini doğrulamaz.

## Kişisel TestFlight denemesi ve yayın öncesi kontroller

1. Uygulamayı silmeden TestFlight üzerinden 1.0.0 (4) sürümüne güncelle. Şema 12 kaydını eski sürümle açma.
2. Gün 1’de reklam olmamalı. İkinci gün oyun alanı, kuyruk, hedef ve kısayollar iPhone’un iki yatay yönünde de banner alanından ayrı kalmalı. [Google’ın yerleşim önerilerini](https://support.google.com/admob/answer/6275345) dikkate al. Test reklamını görsel olarak kontrol et. Canlı reklama dokunma. İki gün tamamla, raporu açıp kapat, yeni güne geç. Yeni vardiyada gecikmiş bir tam ekran reklam çıkmamalı. Çevrimdışı ve izin alınamayan durumda geçişi de dene.
3. Ekipte önce reklamı kapat, ardından tamamla. İki çalışana ayrı ayrı uygulandığında maaş toplamı 42 → 24 → 0 olmalı. Ertesi gün ikisi de görevdeyse 42’ye dönmeli. Hız süresini 1×, 2×, duraklatma, arka plan, yeniden başlatma ve 10 dakikalık kazanımla kontrol et.
4. Fiziksel iPhone’da sandbox ile 150’lik paketi iki kez al. Harcama ve satış yokken başlangıca göre fark +300 olmalı. Yeniden başlatıp kalıcı hakları geri yükle. Para tekrar eklenmemeli. 500 ve 1.200 paketlerinin fiyatlarını ve teslimini de doğrula. Reklam kaldırma hakkıyla oyun, mağaza, rapor ve gün geçişini kontrol et. İsteğe bağlı reklamlar açık kalmalı.
5. Hazır iPhone görüntüsünü üç üründe de **Review Information → Screenshot** alanına ekle. Bu görsel ürün taslaklarına henüz yüklenmedi. Herkese açık mağaza görsellerini son sürümden ayrıca hazırla. Eski `remove_banners` kimliğini koru. Genişleyen kapsam için önerilen TR metni **Reklamları Kaldır** · “Banner ve gün geçişi reklamlarını kalıcı kaldır.” EN metni **Remove Ads** · “Permanently remove banners and day transition ads.” İsteğe bağlı reklamların sürdüğünü inceleme notlarında açıkla. Eski satış kontrolünde görülen `CANNOT_SELL` sonucunu yeniden sorgula. Bölge seçimini genişletme.
6. [TR/EN destek ve gizlilik taslaklarını](https://github.com/ilker-Akbal/ilker-Akbal.github.io/tree/draft/firin-mobile-shop/firin) yeni sürümle birlikte gözden geçir. App Privacy ile son SDK davranışını karşılaştır. Play geliştirici hesabının kimlik ve telefon doğrulaması bitince uygulama kaydını, ürünleri, imzayı ve lisans testini tamamla.
7. Manuel yayını koru. TestFlight denemesi sonrasında inceleme için ayrı onay al. Yeni bir genel dağıtım derlemesi yapılırsa aynı kontrolleri tekrarla. Herkese açık mağaza bağlantıları çalıştığında AdMob mağaza eşlemesini, app-ads.txt doğrulamasını ve inceleme durumunu kontrol et. Canlı gösterime geçişi test adımlarından ayrı tut.
