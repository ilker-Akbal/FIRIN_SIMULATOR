# Günışığı Fırını · iOS 1.0.0

## Doğrulama durumu

[İmzasız GitHub Actions denemesi](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51689393939) macOS makinesi ayrılmadan durdu. GitHub, hesap ödemesi veya harcama sınırı nedeniyle `Billing & plans` ayarlarının incelenmesini istedi. Hangi durumun geçerli olduğu doğrulanamadı. Depoya bağlı ayrı bir macOS çalıştırıcısı bulunamadı. Bu denemede Xcode arşivi, IPA, iPhone/iPad görüntüsü veya TestFlight build'i oluşmadı. İmzalama, gerçek StoreKit işlemi, UMP formu ve reklam gösterimi cihazda doğrulanmayı bekliyor.

Windows'ta ayrı bir geçici dizinde yapılan kontroller şunlardı.

- Godot 4.7.2, resmi `ios.zip` şablonundan Xcode proje dosyalarını üretti. Statik kitaplık aktarımını sınamak için şablondaki hazır bir XCFramework kullanıldı. Proje başvuruları, SwiftPM kilidi, iOS sürümü, kimlikler, listelenen 50 SKAdNetwork girdisi ve iki sağlayıcı gizlilik bildirimi kontrol edildi. Uygulama paketi ile yalnız simülatör için hazırlanan PCK içinde `ios_capture` betiğinin ayrıldığı görüldü.
- MSVC, godot-cpp ve ayrı bir Windows x64 deneme kitaplığıyla gerçek `FirinBridge.cpp` köprüsünün nesne kaydı ve sinyali çalıştırıldı. Başka bir iş parçacığından gelen üç UTF-8 ileti Godot'a aynı sırada ulaştı. Eski oturum kimlikli iletiler yok sayıldı. Swift sağlayıcısının yerinde yalnızca ileti döndüren bir deneme işlevi kullanıldı. Windows oyununa bu kitaplık eklenmez.
- Google'ın iki ikili SDK arşivi, paketlerindeki SHA-256 değerleriyle doğrulandı. Bildirim ve API başlıkları incelendi. Birleştirilmiş Swift kaynak dosyası Tree-sitter ile ayrıştırıldı. Bu kontrol Swift tür denetimini ya da Apple SDK derlemesini kapsamaz. `actionlint`, Bash ve Python sözdizimi kontrolleri geçti. Test trafiği doğrulaması verilmeden aday yapılandırma oluşturma girişimi reddedildi.

## Yapılandırma

| Bileşen | Değer |
| --- | --- |
| Uygulama | Günışığı Fırını, `com.firinsimulator.bakery`, takım `4WNJT722WH`, Apple ID `6851883701` |
| Sürümler | Kaynak `1.0.0-rc2`, Apple pazarlama sürümü `1.0.0`, aday build numarası açıkça girilir |
| Cihaz | ARM64, yatay iPhone ve iPad, en az iOS 15 |
| Araçlar | `macos-15`, Xcode 26.3, iOS 26 SDK, Python 3.12, SCons 4.9.1 |
| Oyun motoru | [Godot 4.7.2](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable) ve aynı sürümün iOS şablonu |
| Godot C++ bağlaması | [godot-cpp 4.5-stable](https://github.com/godotengine/godot-cpp/tree/e83fd0904c13356ed1d4c3d09f8bb9132bdc6b77), MIT, yalnızca gerekli API sınıfları |
| Satın alma | Apple StoreKit 2, iOS SDK içinde |
| Reklam | [Google Mobile Ads 13.13.0](https://github.com/googleads/swift-package-manager-google-mobile-ads/blob/13.13.0/Package.swift), iOS 13+ |
| Onay | [Google User Messaging Platform 3.1.0](https://github.com/googleads/swift-package-manager-google-user-messaging-platform/blob/3.1.0/Package.swift), iOS 12+ |

[Godot'un iOS hedefi](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/ios/export/export_plugin.h) ve StoreKit 2 için iOS 15 gerekir. [Apple'ın gönderim koşulu](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/) derleme araçları ile SDK sürümünü belirler. SwiftPM paket sarmalayıcılarının lisansı Apache 2.0'dır. Google'ın ikili reklam/onay SDK'larına sağlayıcının kendi koşulları uygulanır. Arşivleme adımı, Godot ve godot-cpp MIT lisanslarını ve paket sarmalayıcılarının lisansını uygulama kaynaklarına ekler.

## Derleme yolu

[İş akışı](../.github/workflows/ios.yml) yalnız elle başlatılır. Varsayılan deneme gizli anahtar gerektirmez.

```sh
gh workflow run ios.yml --ref release/1.0.0-rc2 -f mode=unsigned -f simulator=true
```

1. [build.sh](../native/ios/build.sh) sabitlenmiş arşivleri doğrular. Oyunun yalnız kaynak ve varlıklarını geçici dizine kopyalar. Godot editörü için satın alma işlevi olmayan bir yükleme giriş noktası hazırlar. ARM64 iOS için gerçek C++ köprüsünü ve bağlamaları derleyip statik XCFramework oluşturur.
2. `application/export_project_only` ile [Godot iOS projesi](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) oluşturulur. [prepare.py](../native/ios/prepare.py) giriş sembolünü bağlar, statik kitaplığı kaynak klasöründen çıkarır, şema hedefini denetler, Swift kodunu ve gizlilik bildirimlerini ekler. SwiftPM bağımlılıkları sürüm ve commit ile sabittir. Doğrudan Godot menüsünden dışa aktarma, bu adımların tamamını gerçekleştirmez.
3. `unsigned` cihaz arşivi `Firin-unsigned-demo.xcarchive.zip` adıyla saklanır. `simulator=true` seçilirse ayrı ARM64 simülatör uygulamasıyla temiz başlangıç denenir. Otomatik ekran görüntüleri yalnız ikinci simülatör kopyasına eklenen `ios_capture.gd` ile alınır. Simülatör doğrulaması fiziksel cihaz testinin yerini tutmaz.
4. `archive` imzalı arşiv ve IPA üretir. `testflight` ayrıca aynı IPA'yı [App Store Connect'e yükler](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/). Her ikisi de `release/1.0.0-rc2` dalında, doğrulanmış test trafiği ve kullanılmamış pozitif `build_number` ile çalıştırılır. Önayardaki `1` yalnız imzasız deneme için varsayılandır. Yeni yüklemede Apple'da kullanılan son numara kontrol edilip artırılır. İşlem, gruba otomatik dağıtım, inceleme veya genel yayın başlatmaz.

İmza için GitHub Actions Secrets içinde `IOS_P12_BASE64`, `IOS_P12_PASSWORD` ve `IOS_PROFILE_BASE64` kullanılır. App Store dağıtım profili yalnız bu takıma ve uygulamaya ait olmalıdır. [İmza betiği](../native/ios/sign.sh) geçici anahtar zinciri kullanır. Yükleme için ek olarak App Store Connect takım API anahtarının `ASC_KEY_ID`, `ASC_ISSUER_ID` ve `ASC_KEY_BASE64` değerleri gerekir. Anahtar, profil ve parolalar proje dosyalarına konmaz.

## Satın alma ve kalıcı haklar

| Mantıksal ürün | Apple Non-Consumable kimliği |
| --- | --- |
| Banner Reklamlarını Kaldır | `com.firinsimulator.bakery.remove_banners` |
| Mahalle Siparişleri | `com.firinsimulator.bakery.neighborhood_orders` |

Bu eşleme App Store Connect'teki fiyatı veya satışa açılma durumunu kanıtlamaz. [FirinNative.swift](../native/ios/FirinNative.swift) yalnız StoreKit'in getirdiği `displayPrice` metnini gönderir. [FirinBridge.cpp](../native/ios/FirinBridge.cpp) oyuna özel bir GDExtension'dır. `FirinStore.request` ile aldığı JSON'u ana UIKit iş parçacığına iletir. Dönüşte kuyruktaki `event` sinyallerini Godot'un kare çağrısında işler. Oyun kartları Swift tarafında tutulmaz.

Başlangıçta `Transaction.updates` dinlenir. Başlangıç ve ön plana dönüşte [currentEntitlements](https://developer.apple.com/documentation/storekit/transaction/currententitlements) ve bitmemiş işlemler kontrol edilir. `AppStore.sync()` yalnız oyuncu geri yüklemeyi seçtiğinde çağrılır. Yalnız doğrulanmış, bu uygulamaya ait, tanınan ve geri çekilmemiş kalıcı ürünler teslim edilir. Godot hak kaydını kalıcı olarak yazıp işlem belirtecini onayladıktan sonra `finish()` çağrılır. İptal veya bekleyen işlem hak vermez. Eksik ya da çevrimdışı sonuçlar tek başına eski hakkı kaldırmaz.

iOS 16 ve sonrasında doğrulanmış [AppTransaction](https://developer.apple.com/documentation/storekit/apptransaction/shared) veya doğrulanmış satın alma ortamı kullanılır. iOS 15’te StoreKit makbuz konumu ve doğrulanmış işlem verisi kullanılır. Ortam bulunamazsa satın alma seçeneği kapalı kalır. [TestFlight işlemleri](https://developer.apple.com/documentation/storekit/testing-at-all-stages-of-development-with-xcode-and-the-sandbox) `apple_sandbox`, gerçek mağaza işlemleri `apple` kapsamında tutulur. Geri çekilen hak oyun ilerlemesini silmez.

## Reklamlar, onay ve gizlilik

[Advertising.swift](../native/ios/Advertising.swift) açılışta reklam yüklemez. İkinci günden itibaren ilk uygun mağaza veya kapanış ekranında [UMP bilgisi](https://developers.google.com/admob/ios/privacy) yenilenir. Ağ yanıtı gelmeden oyuncu ayrılırsa oyun sahnesinde form açılmaz. Gerekli formun ardından `canRequestAds` kontrol edilir. Gerekli gizlilik tercihleri mağazadan yeniden açılabilir.

- [Uyarlanabilir banner](https://developers.google.com/admob/ios/banner) yalnız ayrılan güvenli alana sığdığında gösterilir. Küçük alanlarda klasik uyarlanabilir boyut kullanılır. Kart kapanınca, uygulama arka plana geçince, hak alınınca veya tam ekran işlem başlayınca görünüm kaldırılır.
- [Ödüllü reklam](https://developers.google.com/admob/ios/rewarded) yalnız kullanıcının seçtiği deneme kimliğiyle yüklenir. Yalnız SDK'nın kazanım olayı oyun katmanına iletilen `earned` sonucunu üretir. Kapatma ve odak değişikliği ödeme üretmez. İşletim sistemi sinyal oyuna ulaşıp kaydedilmeden süreci kapatırsa yalnız istemci tarafındaki bu yöntem ödemenin korunacağını garanti etmez.
- `unsigned` yapılandırmasında [Google demo kimlikleri](https://developers.google.com/admob/ios/test-ads) kullanılır. İmzalı adayda iOS uygulaması `ca-app-pub-6107626869594815~9084780266`, banner `ca-app-pub-6107626869594815/3783663769` ve ödüllü birim `ca-app-pub-6107626869594815/1129580260` kullanılır. `test_ads_verified` yalnız AdMob'da [iOS 1.0.0 için test modu](https://support.google.com/admob/answer/17080939) veya katılacak cihazların kaydı doğrulanınca seçilir. Bu giriş konsol ayarını değiştirmez. Test modunda gelir oluşmaz. Manuel genel yayından önce test modu ayrıca kapatılmalıdır.
- Reklam kişiselleştirmesi, yayıncı birinci taraf kimliği ve SDK'nın yaklaşık konum toplama seçeneği kapatılır. Konum izni veya ATT istemi eklenmez. UMP onayı, IDFA izni vermez. Konsolda IDFA mesajı ve kullanıcı yaşıyla ilgili ayarlar ayrıca doğrulanmalıdır. [Google'ın gizlilik kılavuzundaki](https://developers.google.com/admob/ios/privacy/strategies) SKAdNetwork girdileri uygulamanın Info.plist dosyasına yazılır.
- SDK gizlilik bildirimleri değişmeden kaynak paketi olarak eklenir. Google Mobile Ads bildirimi cihaz kimliği, yaklaşık konum, reklam verisi, ürün etkileşimi, performans ve tanılama kategorilerini içerir. Cihaz kimliği kaydında sağlayıcı izleme kullanımını da bildirir. UMP bildiriminde yaklaşık konum, performans ve ürün etkileşimi bulunur. [App Privacy yanıtları](https://developers.google.com/admob/ios/privacy/data-disclosure) gerçek imzalı arşivin Xcode gizlilik raporu, konsol yapılandırması ve uygulamanın fiilî davranışıyla karşılaştırılmalıdır.

## Kişisel TestFlight denemesi için metin

**TR** · İkinci gün mağazayı aç. Ücretsiz bir mahalle siparişini tamamla. Sandbox'ta Mahalle Siparişleri paketini alıp çok aşamalı bir işi dene. Kapanıştan sonra isteğe bağlı reklamı tamamla, aynı teklifin ikinci kez ödenmediğini kontrol et. Bannerları kaldır, uygulamayı yeniden aç ve satın alımları geri yükle. Ödüllü reklam seçeneği kalmalı. Test etiketi doğrulanmamış reklama dokunma.

**EN** · Open the store on day two. Complete a free neighborhood order. Buy Neighborhood Orders in the sandbox and try a multi-stage job. After closing, complete an optional rewarded ad and check that the same offer cannot pay twice. Remove banners, restart the app and restore purchases. Rewarded ads should remain optional. Do not tap an ad unless its test status is confirmed.
