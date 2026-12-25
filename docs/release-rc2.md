# Günışığı Fırını · RC2 yayın kontrolü

26 Aralık 2026 · Kaynak 1.0.0-rc2 · Apple 1.0.0 · Android 14

**[TestFlight 1.0.0 (1)](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51850384529) iç testte.** Apple işleme durumu `VALID`, iç test `IN_BETA_TESTING`. App Review başlatılmadı. Uygulama yayımlanmadı. [Paketler ve ölçümler](../README.md#100-rc2-doğrulaması) ayrı test kayıtlarına dayanır.

## Apple taslağı

- [Günışığı Fırını](https://appstoreconnect.apple.com/apps/6851883701/distribution/ios/version/inflight) · `com.firinsimulator.bakery` · `PREPARE_FOR_SUBMISSION` · ücretsiz · `MANUAL`. TR ve en-US açıklamaları, destek ve gizlilik adresleri kaydedildi. Geliştirici sitesi bağlantısı için her dilin destek sayfası pazarlama URL’si olarak da kullanıldı. Yayımlanmış geliştirici sayfaları ve [app-ads.txt](https://ilker-akbal.github.io/app-ads.txt) HTTP 200 döndürdü.
- [İki kalıcı ürün](https://appstoreconnect.apple.com/apps/6851883701/distribution/iaps) için yerelleştirmeler, inceleme notları ve ABD baz fiyatları doğrulandı. iPad’de StoreKit, Banner Reklamlarını Kaldır için 1,99 USD, Mahalle Siparişleri için 3,99 USD döndürdü. Eksik alan iki üründe de inceleme görüntüsüydü. [iPad çalışmasında](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51831055461/job/160239739458) test sağlayıcısı bağlanmadan önce alınan 2752×2064 ürün ekranları Apple’a eklendi. İki görsel de `COMPLETE`, iki ürün de `READY_TO_SUBMIT`. Satın alma onayı ve App Review bekliyor.
- [Firin - Personal QA](https://appstoreconnect.apple.com/teams/3fdf1fac-2adf-4d3c-95a1-9ff86fb620f3/apps/6851883701/testflight/groups/6574b0a3-78cf-4d02-9f4e-f8df3c459323) iç grubunda yalnız hesap sahibi var. Otomatik dağıtım kapalı. Yalnız 1.0.0 (1) bağlı, tek testçi için davet durumu `INVITED`. TR/EN notları build’e eklendi. Daveti kabul ederek TestFlight’tan kurulabilir. Cihazda kurulum doğrulanmadı.
- `4WNJT722WH` takımı ve uygulama için mevcut dağıtım sertifikası ve App Store profili kullanılıyor. Diğer uygulamaların profilleri ve sertifikaları değiştirilmedi. İmza malzemesi depoya konmadı. Daha önce macOS çalıştırıcısına erişimi engelleyen ödeme uyarısı bu koşularda tekrarlanmadı.

## Bölge kontrolü

**175 bölgeden 142’si seçili, 33’ü hariç.** Uygulamanın ve iki ürünün [ülke kodları](../artifacts/regions-rc2.csv) birebir karşılaştırıldı. Üçünde de yeni bölgelerin otomatik eklenmesi kapalı. [Apple API kontrolü](../artifacts/apple-rc2.log) seçili bölgelerde hem `AVAILABLE_FOR_SALE_UNRELEASED_APP` hem `CANNOT_SELL` döndürüyor. Taslakta coğrafi kapsam kaydedildi. Satış uygunluğu doğrulanmadı ve bu kodlar tek başına nedeni açıklamıyor.

Hariç tutulan 33 bölgenin kodları aşağıdadır.

| Gerekçe | Kodlar |
|---|---|
| AB’de adresin görünürlüğü | AUT, BEL, BGR, HRV, CYP, CZE, DNK, EST, FIN, FRA, DEU, GRC, HUN, IRL, ITA, LVA, LTU, LUX, MLT, NLD, POL, PRT, ROU, SVK, SVN, ESP, SWE |
| Oyun izni teyit edilmedi | CHN, VNM |
| Ek kontrol bekleyen dört bölge | JPN, TWN, IDN, BRA |

- [Apple’ın AB’deki iletişim bilgisi uygulaması](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements) nedeniyle AB 27 hariç. Hesap genelindeki satıcı veya DSA beyanına dokunulmadı. [Çin ana karası](https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information) ve [Vietnam](https://developer.apple.com/news/?id=06h4gf33) için oyun izinleri doğrulanmadı.
- [Japonya’da](https://www.no-trouble.caa.go.jp/foreignlanguage/english/qa/advertising.html) evden çalışan bireyin adresi ve [alternatif açıklama koşulları](https://www.no-trouble.caa.go.jp/qa/advertising.html-2), [Tayvan’da](https://law.moj.gov.tw/LawClass/LawAll.aspx?PCODE=J0030086) oyun derecelendirme kaydı, [Endonezya’da](https://jdih.komdigi.go.id/index.php/produk_hukum/view/id/890/t/peraturan%2Bmenteri%2Bkomunikasi%2Bdan%2Binformatika%2Bnomor%2B2%2Btahun%2B2024) yayıncı kaydı ve [Brezilya’da](https://planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm) çocukların erişebileceği hizmetler için yerel temsilci kapsamı bu oyun özelinde doğrulanmadı.
- Türkiye, ABD, Birleşik Krallık, İsviçre, Norveç ve İzlanda seçili. [Apple’ın gizlilik açıklaması](https://developer.apple.com/support/privacy/) yerel hukuka bağlı olarak iletişim bilgilerinin gösterilebileceğini belirtiyor. Taslakta ev adresi girilmedi. Bu kontrol tek tek tüm pazarlarda adresin gizli kalacağının hukuki güvencesini vermez.

## Kişisel deneme ve kalan kontroller

1. [İmzasız derleme](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51822694142) Xcode 26.3 ve iOS 26.2 SDK ile tamamlandı. [iOS kontrol notu](ios.md) cihaz arşivini, simülatörleri ve test sağlayıcısını ayrı ele alıyor.
2. AdMob’da iOS 1.0.0 için [uygulama/sürüm test modu](https://support.google.com/admob/answer/17080939) açık. Kullanıcının 25 Aralık 2026 tarihli ekran görüntüsü ayarı doğruluyor. Avrupa ve ABD için uygulamaya bağlı yayımlanmış UMP mesajı yok. Gerçek birimlerin test trafiği ve ödül akışı fiziksel cihazda kontrol edilmeli. Canlı reklama tıklamayın.
3. [TestFlight sandbox](https://developer.apple.com/documentation/storekit/testing-at-all-stages-of-development-with-xcode-and-the-sandbox) satın alımı, geri yükleme, F1 ve S1, banner kaldırma, erken kapatma ve kazanım sonrası tek ödül akışını [TR/EN yönergeleriyle](ios.md#kişisel-testflight-denemesi-için-metin) aynı binary üzerinde deneyin.
4. Android’de [Play ürünleri ve doğrulama anahtarı](android.md), test hattı, lisans hesabı, gerçek fiyatlar, başarılı satın alma ve geri yükleme bekliyor. Üretim imzası ya da AAB teslim edilmedi. Android debug paketi Google demo reklamlarıyla çalışır.

## Manuel yayın öncesi

Son binary ve SDK davranışına göre App Privacy, yaş, içerik hakları, reklam onayı ve gerekiyorsa Play Data safety tamamlanmalı. [İlk ürün türü](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase) uygulama sürümüyle birlikte incelemeye gitmeli. Bunlar bu çalışmada gönderilmedi. Yayın kararı verildikten sonra etkinleştirilmiş uygulama test modunu kapatın. Mağaza bağlantısı açılınca AdMob doğrulamasını tamamlayın. Yeni bir binary hazırlanırsa TestFlight kabulünü yineleyin.
