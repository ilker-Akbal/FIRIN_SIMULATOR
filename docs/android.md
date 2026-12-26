# Android mağazası ve reklamlar

Android köprüsü bu proje için yazılmış bir [GodotPlugin v2](https://docs.godotengine.org/en/stable/tutorials/platform/android/android_plugin.html) sınıfıdır. Kaynağı `native/android/java/com/firinsimulator/store` altındadır. Harici bir Godot mağaza eklentisi veya ikili AAR depoya kopyalanmaz. Godot 4.7.2'nin resmi [MIT lisanslı](https://godotengine.org/license/) Gradle şablonu ve beraberindeki Android kitaplığı kullanılır. Google Maven'daki üç paketin POM dosyalarında [Android SDK lisansı](https://developer.android.com/studio/terms) belirtilmiştir. İlgili mağaza ve reklam hizmetlerinin koşulları ayrıca geçerlidir.

| Bileşen | Sabit sürüm | Görev |
| --- | --- | --- |
| [Play Billing](https://developer.android.com/google/play/billing/release-notes) | `com.android.billingclient:billing:9.2.1` | Tek seferlik ürünler ve sahiplik |
| [Google Mobile Ads SDK Legacy](https://developers.google.com/admob/android/rel-notes) | `com.google.android.gms:play-services-ads:25.6.0` | Sabit banner, geçiş ve ödüllü reklamlar |
| [User Messaging Platform](https://developers.google.com/admob/android/privacy) | `com.google.android.ump:user-messaging-platform:4.0.0` | Onay ve gizlilik seçenekleri |

## Derleme

Godot 4.7.2 standart dışa aktarma şablonları, Python 3, JDK 17, Android SDK 36, Build Tools 36.1.0 ve NDK 29.0.14206865 gerekir. Mevcut Google Maven ve Gradle önbellekleri kullanılabilir. `prepare.py` şablondaki Gradle 8.11.1 ile [AGP 8.10.1](https://developer.android.com/build/releases/past-releases/agp-8-10-0-release-notes) sürümünü eşler. Minimum API 24, derleme ve hedef API 36'dır. Çıktı ARM64 ve x86-64 içerir.

Godot ayarlarında Android SDK ile Java SDK yollarını ve kullanılacak debug imzasını doğrulayın. Aynı kurulumun güncellenmesi için önceki APK ile aynı imza gerekir. Ardından proje kökünde şu komutları çalıştırın.

```powershell
python native/android/prepare.py
New-Item -ItemType Directory -Force -Path artifacts/builds | Out-Null
godot --headless --path . --export-debug Android
```

Farklı konumdaki özgün 4.7.2 şablonunu `--template <android_source.zip>` ile verebilirsiniz. İlk çağrı, Git'in dışladığı `android/build/` altına şablonu açar. Uygulamanın Gradle dosyasına tek bir `bridge.gradle` çağrısı ekler. Betik mevcut farklı şablonun üzerine yazmaz. Aynı sürümde Java kodu ve manifest doğrudan kaynaktan derlenir. Tek başına Java kontrolü için `android/build` içinde `.\gradlew.bat :compileStandardDebugJavaWithJavac :checkStandardDebugDuplicateClasses` çalıştırılabilir.

Godot, `com.firinsimulator.bakery` uygulamasını **Günışığı Fırını** etiketiyle paketler. RC4 için versionCode 16’dır. `FIRIN_SIMULATOR` proje adı, paket kimliği ve kayıt dosyasının yolu değişmez. `native/android/AndroidManifest.xml` ana Godot manifestine standard varyantında eklenir. Gradle dizini ile yerel kaynaklar oyun varlıkları arasına katılmaz. Debug APK üretim imzasıyla dağıtılacak bir AAB değildir.

RC4 kontrolünde API 36 emülatörünün geçici kopyasında uygulama verileri korunarak güncelleme yapıldı. Son APK’nın imzası RC3 ile eşleşti. **İncele** üzerinden sürükleme listeyi kaydırdı, kısa dokunuş S2’yi açtı. Geri dönüşte konum korundu. Dört sekme açıldı. UMP `canRequestAds=true` döndürdü ve 840×131 piksellik demo banner göründü. Play doğrulama anahtarı olmadan fiyatlar kullanılamıyor. Gerçek Play ürün ve lisans testi yapılmadı.

RC3 denemesinde API 36 emülatöründe aynı imzayla 14 → 15 güncellemesi yapıldı. UMP canRequestAds=true döndürdü. Google’ın demo biriminden 2268×162 banner geldi. Ayrı bir ödüllü test reklamı tamamlandığında kasa 528’den 546’ya çıktı. Uygulama tekrar açıldığında ödeme korundu ve aynı gün için ikinci teklif oluşmadı. Gerçek Play ürünleri, fiyatlar ve lisans testi Play Console erişimi bekliyor.

## Play ürünleri ve doğrulama

| Mantıksal hak | Önerilen Play ürün kimliği | Tür |
| --- | --- | --- |
| Banner reklamlarını kaldır | `remove_banners` | Kalıcı INAPP |
| Mahalle Siparişleri | `neighborhood_orders` | Kalıcı INAPP |
| 150 para | `coins_150` | Tüketilebilir INAPP |
| 500 para | `coins_500` | Tüketilebilir INAPP |
| 1.200 para | `coins_1200` | Tüketilebilir INAPP |

Hesap doğrulaması nedeniyle uygulama oluşturma kapalı. [Yeni ürün ve reklam eşlemeleri](monetization-4.md) oyun kodunda hazır. Play Console kayıtları ve lisans testi bekleniyor. Mevcut ürünler farklı bir kimlik kullanıyorsa `PlayStore.IDS` eşlemesinin sağ tarafı buna göre güncellenmelidir. Android kimlikleri Apple ürün kimliklerinden bağımsızdır.

`FIRIN_PLAY_PUBLIC_KEY` ortam değişkeni, uygulamanın Play Console'daki Base64 X.509 RSA lisans **açık anahtarını** alır. İmzalama anahtarı veya servis hesabı girilmez. Anahtarı değiştirince APK yeniden derlenir. Geçerli açık anahtar yoksa satın alma başlatılmaz, fiyat yerine kullanılamıyor durumu gösterilir. [Ürün ayrıntıları ve yerelleştirilmiş fiyatlar](https://developer.android.com/google/play/billing/integrate) Play'den alınır. Satın alma öncesinde teklif yeniden sorgulanır. Fiyat değişirse oyuncunun yeni fiyatı görmesi gerekir.

`FirinStore.request(String)` komutları ana Android iş parçacığına taşır. `event(String)` sinyali Godot iş parçacığına iletilir. Ürünler bağlantı ve öne dönüş sırasında sorgulanan haklarla eşleştirilir. Yalnız başarılı tam sorgu artık bulunmayan bir hakkı geri çeker. Ağ hatası mevcut hakkı silmez. Bekleyen veya askıya alınan işlem hak kazandırmaz. `PURCHASED` durumu, paket, ürün, miktar, token ve satın alma imzası denetlenir. Eşleşen kalıcı hak kaydedildikten sonra Godot'un `finish` olayı Play onayını başlatır. Para paketleri hak listesine girmez. Bakiye ve işlem özeti kaydedilince aynı olay para paketleri için `consumeAsync` çağrısını başlatır. Onaylanmamış işlemler sonraki sorguda tekrar sunulabilir.

Debug hakları `play_test`, yayın hakları `play` altında saklanır. Android tarafında doğrulama cihazda yapılır. Google'ın [önerdiği sunucu doğrulaması](https://developer.android.com/google/play/billing/security) ve mağaza bildirimleri bu yapıda yoktur. İade ve erişim değişiklikleri sonraki başarılı Play sorgusunda görünür. [Google Play lisans test kullanıcıları](https://developer.android.com/google/play/billing/test), aynı paket kimliğiyle dışarıdan kurulan bir debug APK üzerinde de test edebilir. Bu denemede Play uygulaması, ürünler, doğrulama anahtarı ve lisans test hesabına erişim yoktu. Bu yüzden satın alma, iade ve başarılı geri yükleme doğrulanamadı. Yayın öncesinde bu akışlar lisans test hesabıyla kontrol edilmelidir.

## Reklam ve gizlilik

Debug varyantında yalnızca Google'ın [örnek uygulaması](https://developers.google.com/admob/android/quick-start) ve [demo birimleri](https://developers.google.com/admob/android/test-ads) bulunur. Uygulama kimliğinin sonu `~3347511713`, banner biriminin sonu `/9214589741`, ödüllü birimin sonu `/5224354917` şeklindedir. Yayın varyantının gerçek Android kimlikleri `bridge.gradle` içindedir. Yayın varyantıyla canlı reklam etkileşimi yapılmamalıdır.

İlk gün reklam istemi yoktur. İkinci günden itibaren ilk uygun ekranda UMP bilgisi güncellenir. Oyun alanı, mağaza ve gün sonu bannerı aynı reklam birimini kullanır. İki oyun günü tamamlandığında yalnız gün geçişinde hazır reklam gösterilebilir. Gerekli form yalnızca uygun ekran açıkken gösterilir. `canRequestAds` onay vermedikçe SDK başlatılmaz ve reklam yüklenmez. Gerektiğinde mağazadaki gizlilik seçenekleri UMP formunu açar. [Banner](https://developers.google.com/admob/android/banner) önceden ayrılmış güvenli alt alana sığan ölçüyle gösterilir. Büyük format sığmazsa [standart 320×50 dp banner](https://developers.google.com/admob/android/reference/com/google/android/gms/ads/AdSize) denenir. Hiçbiri sığmıyorsa kontrol düğmelerinin üstüne yerleştirilmez. Kart, görünürlük veya kalıcı hak değişiminde eski görünüm kaldırılır.

[Ödüllü reklam](https://developers.google.com/admob/android/rewarded) yalnızca dokunmadan sonra yüklenir. Yalnız kazanma bildirimi aynı deneme kimliğiyle oyuna gönderilir. Kapatma, arka plana geçme ya da odak değişimi ödül değildir. Her deneme gün sonu parası, seçilen çalışanın tek günlük maaşı veya 600 saniye ek hız için ayrı kaydedilir. Tutarı oyun belirler. SDK bildiriminden önce uygulamanın sonlandırılması veya kayıt hatası durumunda ödeme garantisi yoktur.

**Temel oyun çevrimdışı çalışır. Satın alma, geri yükleme ve reklam hizmetleri bağlantı gerektirebilir.** Uygulama konum izni istemez. SDK'nın birleşik manifestinde reklam kimliği ve reklam hizmeti izinleri vardır. Google'ın [Play Veri Güvenliği açıklamasına](https://developers.google.com/admob/android/privacy/play-data-disclosure) göre IP adresi, etkileşimler, tanılama ve cihaz ya da hesap tanımlayıcıları reklam, analiz ve sahtecilikle mücadele amacıyla işlenebilir. IP adresinden yaklaşık konum çıkarılabilir. Son yayın varyantının Veri Güvenliği beyanı, gerçek hedef kitle ve onay mesajı ayarlarıyla ayrıca doğrulanmalıdır.
