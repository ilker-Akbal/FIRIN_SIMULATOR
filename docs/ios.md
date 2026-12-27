# Günışığı Fırını · iOS 1.0.0

## RC6 · 1.0.0 (5)

**27 Aralık 2026, 03.07 TSİ** · [App Review](https://appstoreconnect.apple.com/apps/6851883701/distribution/reviewsubmissions) · [Gönderim kaydı](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52029240454)

Apple, iOS 1.0.0 (5) sürümü ile Reklamları Kaldır, Mahalle Siparişleri, 150, 500 ve 1.200 para paketlerini aynı başvuruda teslim aldı. App Store Connect API’sinde başvuru zamanı `2026-12-27T00:07:32.355Z` olarak kaydedildi. Son okumada uygulama ve beş ürünün her biri `WAITING_FOR_REVIEW` durumundaydı. Yayın seçeneği `MANUAL` olarak doğrulandı. Onaydan sonra uygulamayı yayımlamak için ayrı bir işlem gerekiyor.

[İmzalı kaynak 777371c](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/commit/777371c44c7480031751aa011379eacb14af79f3) · [App Store yüklemesi](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52018678648) · [Apple sürümü](https://appstoreconnect.apple.com/apps/6851883701/distribution/ios/version/inflight)

27 Aralık 2026’da Xcode 27.2 ve iOS 27.2 SDK ile alınan arşiv, Apple’ın geçerli olarak işlediği Build 5’tir. Minimum iOS 15.0, kayıt şeması 12. App Store için imzalanan pakette test tanısı kapalı. Beş AdMob birimi gerçek uygulama kimliğini kullanıyor. AdMob’un sürüm test ayarı ayrıca yönetilir. Simülatör denemeleri yalnız Google örnek birimlerini kullanır.

- [Godot 4.7.2](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52024024279) altı grupta 3.269 kontrolü geçti. Ücretler ve ödüller 266, banner 55, mağaza ve dokunma 313, canlı oyun 238, kurallar 980 ve oynanış akışı 1.417 kontrol içeriyor. Ek iOS masaüstü koşusu hatasız tamamlandı.
- [Yerel StoreKit](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52018219915) iki testi geçti. [Android köprüsü](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52017992515) derlendi. Bu çalışmalar fiziksel cihazda yeni bir satın alma veya canlı reklam gösterimi içermez.
- **Kasa** kartında ücretli açılış ve tek reklamla o günün vardiya maaşlarını karşılama aynı açılış kontrollerini kullanır. Reklamlı açılışta o günkü maaşlar kasadan çıkmaz. Tanıtım ücreti ve işe alım koşulları korunur. **Satın alımları geri yükle** ve gizlilik işlemleri **Duraklatma** menüsüne taşındı.
- Uygulamanın ve beş ürünün 142 pazarı birebir eşleşiyor. Yeni ülkeler kendiliğinden eklenmiyor. Apple’ın bölge kaydında `AVAILABLE_FOR_SALE_UNRELEASED_APP` ile `CANNOT_SELL` birlikte dönüyor. Bu listeden satış onayı veya her ülkede adres gizliliği sonucu çıkarılamaz. Apple arayüzünde 142 bölge için `Available on App Release` yazıyor. Ücretsiz ve ücretli sözleşmeler etkin. Yayın ayarı manuel.

### Cihaz ve mağaza kontrolleri

[iPhone 17 Pro Max](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52018139568/job/160840161913), [iPhone 12](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52018139568/job/160840161858) ve [iPad Pro 13](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52018139568/job/160840161863) simülatörlerinin her birinde 101 kontrol geçti. Kontrollerin bir bölümü deneme sağlayıcısıyla yapıldı. Ürün fiyatları StoreKit’ten geldi. iPhone 12’de ilk banner isteği zaman aşımına uğradı, sonraki denemede Google örnek bannerı göründü. [Satın alma iptali](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52024024321/job/160861771548) 26 kontrolden geçti. [Geri yükleme iptali](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52024024321/job/160854729804) 24 kontrolden geçti. İlk denemelerde simülatörün geç açılması ve iptal dokunuşunun oyun kartı kapandıktan sonra ulaşması nedeniyle zaman aşımı görüldü. Test artık Apple ekranındaki dokunuşun tamamlanmasını da bekliyor. Oyunun imzalı kodu değişmedi.

[Kasa](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52023612399) ve [Mağaza](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52025089931) için iPhone SE simülatöründe Google örnek reklamlarının yükleme, gösterim ve ödül olayları alındı. İlk denemelerde zaman aşımı görüldü. Oyunda otomatik yeniden deneme yok. Kasa hareketi, gün sonu hesabı, kesinti ve tekrar eden ödül davranışı ayrıca oyun testleriyle kontrol edildi.

[Mağaza görselleri](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52022065857/attempts/2) iki dilde, iPhone ve iPad için dörder oyun ekranı içeriyor. Üç para paketine de inceleme görüntüsü eklendi. [Gönderim öncesi son kontrol](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52022880597/attempts/2) gizlilik etiketi yayımlandıktan sonra Build 5 ve beş ürünü aynı taslakta doğruladı. Altı öğe de hazırdı. Türkçe ve İngilizce bilgilerde eksik alan bulunmadı.

### Gizlilik ve reklamlar

[Gizlilik politikası](https://ilker-akbal.github.io/firin/tr/privacy/) ve [destek](https://ilker-akbal.github.io/firin/tr/support/) sayfalarının İngilizce karşılıkları da güncellendi. [Apple beyanı](https://appstoreconnect.apple.com/apps/6851883701/distribution/privacy) için SDK bildirimleri ve [iOS reklam kodu](../native/ios/Advertising.swift) birlikte kontrol edilir. Bu tablo kullanılan SDK’ların veri türlerini ve bu sürümün kullanım amaçlarını özetler.

| Veri türü | Amaç | Kimlikle bağlantı |
| --- | --- | --- |
| Yaklaşık konum, ürün etkileşimi | Üçüncü taraf reklamları, analiz, uygulama işlevselliği | Var |
| Cihaz kimliği, reklam verileri | Üçüncü taraf reklamları, analiz | Var |
| Performans verileri | Üçüncü taraf reklamları, analiz, uygulama işlevselliği | Yok |
| Çökme verileri | Analiz | Yok |
| Diğer tanılama verileri | Üçüncü taraf reklamları, analiz | Yok |

Google SDK bildirimi, cihaz kimliğinin takip için kullanılabildiğini de belirtir. Bu sürüm ATT izni istemez. Kişiselleştirme, yayıncıya ait birinci taraf kimliği ve konum servislerinden yaklaşık konum toplama kapalıdır. IP adresinden yaklaşık konum çıkarılabilir. Reklam isteği UMP kontrolünden geçer ve kişiselleştirilmemiş reklam ister. [Google’ın rehberi](https://developers.google.com/admob/ios/privacy/data-disclosure) ve [Apple’ın tanımları](https://developer.apple.com/app-store/app-privacy-details/) yeni SDK veya reklam ortağı eklenirken tekrar değerlendirilmelidir.

Apple’da yedi veri türünün yer aldığı gizlilik etiketi yayımlandı. AdMob’da Avrupa ve ABD eyaletleri için yayımlanmış izin mesajlarında Fırın’ın iOS ve Android kayıtları seçili. Veri uygulamaları değişirse beyanı da güncelleyin. Türkçe ve İngilizce destek ve gizlilik sayfaları ile [app-ads.txt](https://ilker-akbal.github.io/app-ads.txt) yayında kontrol edildi.

**AdMob iOS 1.0.0** için [sürüme özel test modu](https://admob.google.com/v2/settings/test-apps) kapatıldı ve sayfa yenilenerek doğrulandı. Beş birim imzalı arşivle eşleşiyor. Uygulamaya özel reklam derecesi G (Genel Kitleler). Aynı sürüm numarasını kullanan TestFlight kopyalarında da canlı reklam çıkabilir. Deneme için kayıtlı bir test cihazı kullanın. Canlı reklama tıklamayın.

AdMob uygulama onayı hâlâ “İnceleme gerekli” durumunda. Oyun App Store’dan indirilebilir olduğunda [mağaza bağlantısını](https://support.google.com/admob/answer/9989980) ekleyin ve incelemeyi tamamlayın. Bu aşamaya kadar reklam gösterimi sınırlı kalabilir. Android test ve yayın ayarları değiştirilmedi.

## RC5 · 1.0.0 (4)

Aşağıdaki eski sürüm notları, dönemin test koşullarını anlatır. Güncel reklam ve yayın durumu için bu belgenin başındaki Build 5 bölümünü kullanın.

27 Aralık 2026 · [İmzalı kaynak abb689a](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/commit/abb689a4eccdff2d136d8087c311e77d62c72c5b) · [Arşiv, imza ve yükleme](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52012938361/attempts/2) · [Apple test bilgileri](https://appstoreconnect.apple.com/teams/3fdf1fac-2adf-4d3c-95a1-9ff86fb620f3/apps/6851883701/testflight/ios/5b789c72-3482-4f7d-bf7d-d1435c49caef)

Apple yükleme satırında **Complete**, 1.0.0 (4) satırında **Internal · Testing** gösteriyor. Yalnız [Firin - Personal QA](https://appstoreconnect.apple.com/teams/3fdf1fac-2adf-4d3c-95a1-9ff86fb620f3/apps/6851883701/testflight/groups/6574b0a3-78cf-4d02-9f4e-f8df3c459323/builds) iç grubu seçildi. Grup bir testçi içeriyor. Önceki üç sürüm korundu. Xcode derlemeleri için dağıtım manuel. Yeniden açıldığında hem Türkçe hem İngilizce test notları kayıtlıydı. Teslim kontrolünde fiziksel kurulum görünmüyordu.

GitHub ilk denemeyi 15 dakika içinde Mac atayamadığı için iptal etti. Hiçbir iş adımı çalışmadı. Aynı kaynağın ikinci denemesi ARM64 üzerinde Xcode 27.2 ve iOS 27.2 SDK ile tamamlandı. Minimum iOS 15.0. İmzalı IPA özeti SHA-256 `c1fc5dc9adf770d66aebe4988c4eac4f9c3774e7c01b65c5a6486bddeabf5481`. IPA herkese açık derleme çıktısı olarak paylaşılmadı. İç test tanısı açık.

- [Reklamların, para paketlerinin ve cihaz denemesinin ayrıntıları](monetization-4.md) kayıt şeması 12 için geçerli. Güncelleme için uygulamayı silmeyin. Yeni kaydı Build 3 ile açmayın.
- Ek geçiş kontrolü Godot 4.8 üzerinde, yalıtılmış test dizinlerinde yapıldı. Önceki kaynakla kaydedilen açık vardiya, kapanış ve yeni gün hazırlığı Build 4 koduyla okundu. Her kayıttaki 62 eski alan korundu. Bozuk ana kayıttan geri dönüş ile ikinci açılış dahil 205/205 kontrol geçti. Fiziksel cihazın verileri kullanılmadı.
- AdMob’da iOS 1.0.0 test modu açık. App Store sürümü **Prepare for Submission** durumunda ve manuel yayın seçili. Apple uygulama için 142 bölgede **Available on App Release**, 33 bölgede **Not Available** gösterdi. Bu kontrol ürün satış onayı yerine geçmez. App Review veya dış test başlatılmadı.

### Build 4 için kaydedilen test notları

**Türkçe**

Build 4 · Mağaza, ekip ve hız

Uygulamayı silmeden güncelle. Günü, kasanı, ekipmanlarını ve satın aldığın paketleri kontrol et. Yeni kaydı Build 3 ile açma.

- Mağaza → Para bölümünde üç fiyatı kontrol et. Test ortamında 150’lik paketi iki kez al. Satış veya harcama yokken kasaya toplam 300 para eklenmeli. Oyunu yeniden açıp satın alımları geri yüklediğinde kasaya tekrar para eklenmemeli.
- Hazırlıkta Ekip ekranından işe aldığın kasiyer ve raf çırağı için birer reklam izle. İkisi de görevdeyse o gün maaş toplamı 42’den 0’a inmeli. Ertesi gün normal ücretlerine dönmeliler. Erken kapattığında ödül verilmemeli.
- 2× hızı 10 gerçek dakika kullan. 1× ve duraklatmada kalan süre değişmemeli. Süre bitince bir reklamla 10 dakika daha al.
- İkinci günden itibaren alt bannerı kontrol et. İki yeni gün tamamlayınca geçiş reklamı yalnız yeni güne geçerken çıkabilir. Reklamları kaldırma hakkın varsa sadece isteğe bağlı reklamlar kalmalı.

Yalnız test reklamlarını kullan. Sorun olursa oyun gününü ve ekran görüntüsünü TestFlight geri bildirimine ekle.

**English**

Build 4 · Store, staff and speed

Update without deleting the app. Check your day, cash, gear and purchases. Do not reopen an updated save in Build 3.

- In Store → Coins, check all three prices. In the sandbox, buy the 150 pack twice. With no sales or spending your balance should rise by 300. Restart and restore purchases. No coins should be credited again.
- During prep, open Staff and watch separate test ads for your hired cashier and shelf assistant. With both on duty today's wages should go from 42 to 0. Check the normal rates return tomorrow. Closing early should not grant a reward.
- Use 2× for 10 real minutes. The allowance should stay unchanged at 1× or while paused. Once it runs out, watch an ad to get another 10 minutes.
- From day two, check the banner below the game. After two newly completed days a transition ad may appear only when starting the next day. With ad removal, only optional rewarded ads should remain.

Use test ads only. If something fails, include the day and a screenshot in your TestFlight feedback.

## RC4 · 1.0.0 (3)

26 Aralık 2026 · [İmzasız cihaz arşivi](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52002835902) · [İmzalı arşiv ve yükleme](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52003901896) · [Kaynak](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/commit/0b3f178f69a4e7583ea64432afdf6509fd765a71)

Apple yüklemeyi uyarısız tamamladı (`COMPLETE`). Build 3 `VALID` ve `INTERNAL_ONLY`. **Firin - Personal QA** grubunda `IN_BETA_TESTING` durumunda. Türkçe ve İngilizce test notları kaydedildi. Doğrudan testçi, dış grup, inceleme gönderimi veya halka açık yayın yok. Uygulama ve iki ürün aynı 142 bölgede, yeni bölgelere otomatik erişim kapalı. Uygulama taslakta ve yayın manuel.

Her iki cihaz arşivi aynı kaynaktan Xcode 27.2 ve iOS 27.2 SDK ile üretildi. En düşük iOS sürümü 15.0. IPA SHA-256 değeri `183d258a6f36366ec2b228559b16d7359d7ebd741fc2f48987e1c226ce421a5c`. TestFlight paketinde tanı etkin. Elle reklam deneme düğmesi yalnız iç testte, hata durumunda görünebilir. Genel yapılandırmada ve imzasız cihaz arşivinde bu ayar yok. [Büyük uyarlanabilir banner](https://developers.google.com/admob/ios/banner) sığmazsa 320×50 boyutu denenir. O da sığmazsa reklam alanı kaldırılır.

[8cd1fe8 üzerindeki mevcut iPhone 12 simülatör çalışması](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51998025273) 83/83 geçti. İki ürünün yerel test fiyatları Türkçe ve İngilizce ekranda göründü. İlk demo banner isteği kod 5 ile başarısız oldu, sonraki gösterim başarılıydı. Masaüstü iOS senaryosu aynı kaynakta 61/61 geçti. İmzalı Build 3 henüz fiziksel iPhone’da doğrulanmadı.

## Build 3 için iPhone kontrolü

1. TestFlight’ta 1.0.0 (3) sürümünü güncelleme olarak kurun. Önceki gün, para, ürün hakları ve varsa bekleyen ödülün korunduğunu kontrol edin. Şema 11 kaydıyla Build 2’ye dönmeyin.
2. Telefonda **Görevler** listesini **İncele** üzerinden sürükleyin. Liste kaymalı ve satır açılmamalı. Kısa dokunmayla satırı açıp geri dönün. Kaydırma konumunu, satış sırasında saati ve 2× hızını kontrol edin.
3. **Mağaza → Paketler** içinde yerel fiyatları ve edinilen paketi kontrol edin. **Ekipman** alırken sistem ödeme sayfası açılmamalı. **Diğer** içindeki geri yüklemeyi ve gerektiğinde gizlilik seçeneklerini kontrol edin. Genel dağıtım yapılandırması tanı veya elle reklam deneme düğmesi göstermemeli.
4. Test modunu doğrulayın. İkinci günden itibaren mağazayı açın. İzin akışını tamamlayın. İç testte **Diğer → Reklam tanısı · TEST** son sonuçları gösterir. [UMP istek hatası 4](https://developers.google.com/admob/ios/privacy/api/reference/Enums/UMPRequestErrorCode) bir yapılandırma hatasıdır. `canRequestAds` tek başına bu hatayı geçersiz kılmaz. Eski karar yalnızca güncelleme sırasında ağ hatası oluştuğunda ve UMP bu kararı hâlâ geçerli saydığında kullanılabilir.
5. Banner kaldırma hakkı bulunmayan cihazda test bannerını doğrulayın. Tanı ekranı bannerı gizler. **Ödül** sekmesinde erken kapatmayı ve ardından tamamlamayı deneyin. Aynı teklif bir kez ödenmeli. Banner ürününü geri yükledikten sonra alan kalkmalı. İsteğe bağlı ödül açık kalmalı. Canlı reklamlara tıklamayın.

## RC3 · 1.0.0 (2)

26 Aralık 2026 · [İmzalı kaynak](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/commit/561d3be9f68cfb16c50bfb59daea7d0cb48d5e73) · [Arşiv, imza ve yükleme](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51991228364) · [TestFlight](https://appstoreconnect.apple.com/apps/6851883701/testflight/ios)

Apple yüklemeyi uyarısız `COMPLETE`, Build 2’yi `VALID`, `INTERNAL_ONLY` ve `IN_BETA_TESTING` olarak doğruladı. Türkçe ve İngilizce test notları eklendi. Yalnız mevcut kişisel grup bağlı. Build 1 de geçerli ve aynı grupta. Otomatik dağıtım, harici ve doğrudan testçi ataması yok. Uygulama taslakta, yayın manuel. App Review gönderimi yapılmadı. Build 2’nin fiziksel cihaza kurulması henüz doğrulanmadı.

İmzalı arşiv ve IPA için `DTSDKName=iphoneos27.2`, `DTXcode=2720`, `MinimumOSVersion=15.0`, sürüm 1.0.0 ve build 2 doğrulandı. İç test tanısı IPA’da etkin. İmza, dağıtım profili, paket kimliği ve reklam birimleri denetlendi. İmzalı dosya herkese açık iş akışı çıktısı olarak saklanmadı. IPA SHA-256 değeri `4af9dd94308dc0449cd812c04975ed8e02dbe118de88d8b6f81fcee7bb413987`.

Oyun ve köprü kaynağı `c28ee8c`. [İmzasız ARM64 cihaz arşivi](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51978648586) Xcode 27.2 (27B52) ve Godot 4.7.2 ile geçti. Cihaz arşivinde `DTSDKName=iphoneos27.2`, `DTXcode=2720` ve `MinimumOSVersion=15.0` denetleniyor. Google Mobile Ads 13.13.0, UMP 3.1.0, StoreKit 2 ve GDExtension birlikte derlendi. Simülatör işlerinde kullanılan Xcode 26.3 ile cihaz arşivi üretilmiyor.

| iOS 26.2 simülatörü | Doğrulama |
| --- | --- |
| [iPhone 12](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51982383710) | 83/83. İlk banner denemesi kod 5 ile sonuçlandı. Sonraki istekte 750×78 test bannerı gösterildi. |
| [iPhone 17 Pro Max](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51978653023/job/160712723661) | 83/83. 832×88 test bannerı, iki fiyat, gerçek arka plan ve devam olayı. |
| [iPad Pro 13](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51982102140) | 83/83. 1376×150 test bannerı. Sistem görüntüsü dikey çerçeve içinde yatay 4:3 alanı üst ve alt bantlarla gösterdi. |
| [iPhone SE · ödüllü reklam](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51978653023/job/160712723606) | Google demo biriminden yükleme, gösterim ve kazanma olayları. Reklam bağlantısına dokunulmadı. |
| [iPhone SE · geri yükleme](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51978653023/job/160712723597) | Oturum açmadan sistem penceresi iptal edildi, hak verilmedi, serbest oyuna dönüldü. |
| [iPhone SE · satın alma](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51985060563/job/160744944101) | İlk denemelerde test sürücüsü gecikti. Son denemede XCTest yalnızca tanıdığı İptal düğmesine dokundu. StoreKit `cancelled` döndürdü, hak verilmedi ve oyuna dönüldü. |
| [StoreKit yerel katalog · iptal ve haklar](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51989916669) | İki test geçti. İptal işlemi ayrıca StoreKit’in hata simülasyonuyla doğrulandı. |

İlk çoklu çalışmanın tümü başarılı değildi. Çalıştırıcı beklerken iptal edilen cihazlar için kaynak eşitliği kontrol edilerek aynı simülatör paketi tekrar kullanıldı. Simülatörün yazılımsal çiziminde yalnız geçici kopyada 3B çözünürlük düşürüldü. Masaüstü sağlayıcısı kontrolleri ile Google demo birimlerinden gelen olaylar ayrı tutuldu. [Xcode yerel StoreKit testi](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51979554370) iki ürünü satın aldı, köprüyü yeniden başlattı, `AppStore.sync` ile hakları kontrol etti ve her iki iadenin doğru ürünü kaldırdığını doğruladı. Bu testte yerel ürün dosyası kullanıldı.

**Mağaza → Reklam tanısı · TEST** yalnız simülatör ve iç TestFlight dışa aktarımında etkin. Son StoreKit sorgusu, uygulanan hak, UMP, `canRequestAds`, SDK, banner ve ödül ayrı gösterilir. Kullanıcı tanımlayıcısı, ham hata mesajı ve işlem kimliği tanı kaydına girmez. Son 16 olay uygulama belleğinde kalır. [Google’ın kod 5 açıklaması](https://developers.google.com/admob/ios/api/reference/Enums/GADErrorCode) zaman aşımıdır. Build 1 fiziksel cihazında aynı nedenin geçerli olduğu bilinmiyor.

25 Aralık’ta sağlanan AdMob ekranı iOS 1.0.0 için test modunu doğruladı. İmzalı uygulamanın gerçek birimleri, satın alınan kişisel haklar ve reklam sunumu fiziksel TestFlight cihazında kontrol edilmeli. Sonraki kontrolde Fırın’ın iki platformuna özel Avrupa ve ABD UMP mesajları AdMob’da yayımlanmış olarak doğrulandı. Konsol durumu cihazda gösterim kanıtı sağlamaz. Gizlilik kontrolleri etkin.

---

## RC2 arşivi

## TestFlight · 1.0.0 (1)

26 Aralık 2026 · [İmzalı adayın kaynağı](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/commit/ad3306e6065ae8fa86f82306874c084adf3e88c6) · [Arşiv, imza ve yükleme](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51850384529) · [Kişisel test](https://appstoreconnect.apple.com/apps/6851883701/testflight/ios)

Apple yüklemeyi `COMPLETE`, build’i `VALID`, iç testi `IN_BETA_TESTING` olarak bildirdi. Yalnız **Firin - Personal QA** grubunda, otomatik dağıtım kapalı. Tek hesap sahibinin daveti `INVITED`. TR ve en-US deneme notları bu build’e bağlı. Davetin kabulü ve fiziksel kurulum doğrulanmadı. Uygulama taslakta, yayın seçimi manuel. İnceleme başlatılmadı.

İmzalı IPA özet değeri (SHA-256) `508ad4c4d449786d0e931ea05b04b4bd4ba96faef0fbe735d00f25f5b356713a`. Mevcut dağıtım sertifikası macOS anahtar zinciriyle uyumlu geçici biçimde içe aktarıldı. Xcode profili tam adıyla seçti. IPA’da profil kimliği, takım, Bundle ID, 1.0.0 (1), aday reklam kimlikleri, gizlilik bildirimleri ve QA betiğinin dışlandığı doğrulandı. İmzalı çalışmanın herkese açık dosya çıktısı yok. Yüklemede Apple’ın tek uyarısı `90725` oldu. Nisan 2027’den itibaren yeni yüklemeler için Xcode 27 ve iOS 27 SDK veya daha yenisi isteniyor.

## Doğrulama durumu

[İmzasız arşiv ve karşılaştırma çalışması](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51822694142) `e1dd277` kaynaklarından Xcode 26.3 ve iOS 26.2 SDK ile ARM64 cihaz arşivi ve x86_64 simülatör uygulaması üretti. Arşivde demo reklam kimlikleri, iki ürün kimliği, üç gizlilik bildirimi ve lisanslar kontrol edildi. QA betiği, tanı amaçlı hesap sorgusu, imza malzemesi ve oyuncu kaydı cihaz paketinde bulunmadı.

Yalnız simülatördeki karşılaştırma açılışında `AppTransaction.shared` çağrısının başlamasıyla birlikte Apple hesabı giriş penceresi görüldü. Aynı uygulamanın olağan açılışında bu çağrı yapılmadı. [iPhone görüntüsünde](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51831055461) ilk gün ve oyun kontrolleri açık. Bu ilk denemede otomasyonun beş kare beklemesi yine zaman aşımına uğradı. İş parçacığı örnekleri, `GLRendererFloat` ile işlemcide yapılan çizimin sürdüğünü gösterdi.

[iPhone 17 Pro Max](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51836219802) · iOS 26.2, 68/68. Hesapsız açılış, ilk ücretsiz hazırlık, yatay düzen, Türkçe ve İngilizce ekranlar, 2× plan açıkken Ayarlar’a geçiş, aynı sürece dönüş, 1× ve F1 teslimatı geçti. Mağaza otomasyonu hem StoreKit hem onay yanıtını bekliyor. İlk 35 saniyeden sonra dönen ürünler nedeniyle önceki denemede Türkçe ekran erken yakalanmıştı.

[iPad Pro 13 inç](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51833511368) · iOS 26.2, 68/68. İlk temiz kurulum 141,8 saniye, QA kurulumu 7,8 saniye sürdü. İki PCK da kaynaklarıyla eşleşti. Kurulum `simctl` dönüş kodu, kurulu paket ve sahne kanıtlarıyla doğrulandı. [Tam boyutlu önceki iPad kaydı](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51831055461/job/160239739458) da 68/68 geçti. Türkçe ve İngilizce ekranlarda iki ürünün fiyatı, StoreKit ortamı belirlenmeden önce etkin satın alma düğmeleri ve ayrılmış reklam alanı denetlendi. Bu kaydın sistem görüntüsünde Google demo bannerı göründü.

İki cihazda da gerçek StoreKit 2 ürün sorguları boş hak ortamında sonuç verdi. USD fiyatı mağaza bölgesinden geldi. [Satın alma iptali](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51835310772) denemesinde ilk satın alma gerçekten başladı, XCTest iptale dokundu, `Native buy status=cancelled` ve `Native overlay=false` kaydedildi. Hak verilmedi. Aynı koşunun geri yükleme adımında Apple’ın giriş penceresi açıldı ve XCTest ikinci iptali bulamadı. `AppStore.sync()` yalnız oyuncu geri yüklemeyi başlattığında görülüyor. [Ayrı geri yükleme kontrolü](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51846585886) iPhone SE’de 11/11 geçti. Sistem giriş penceresindeki iptal üzerine StoreKit `cancelled` döndürdü. Duraklatma kalktı, hak verilmedi ve kartlar kapatıldıktan sonra oyun devam etti.

Her ana simülatör koşusunun 48 kontrolü test sağlayıcısı bağlanmadan önce, 20 kontrolü bağlandıktan sonra yapıldı. `TEST PROVIDER ONLY` satırından sonraki çevrimdışı mağaza, bekleyen işlem, hatalı yanıt, geri çekme, tekrar teslimat, S1 erişimi, ödül ve geri yükleme sonuçları test sağlayıcısına aittir. İki aşamalı teslimat ve kayıt denetimleri gerçek oyun kodunu çalıştırır. Başarılı bir sandbox ödemesi denenmedi.

Önceki geniş test dizileri tekrarlanmadı. Yalıtılmış Windows kaydında 44/44 mağaza entegrasyonu ve 48/48 yakalama kontrolü geçti. Fiziksel iOS cihazında satın alma veya reklam gösterimi yapılmadı.

Windows'ta ayrı bir geçici dizinde yapılan kontroller şunlardı.

- Godot 4.7.2, resmi `ios.zip` şablonundan Xcode proje dosyalarını üretti. Statik kitaplık aktarımını sınamak için şablondaki hazır bir XCFramework kullanıldı. Proje başvuruları, SwiftPM kilidi, iOS sürümü, kimlikler, listelenen 50 SKAdNetwork girdisi ve iki sağlayıcı gizlilik bildirimi kontrol edildi. Uygulama paketi ile yalnız simülatör için hazırlanan PCK içinde `ios_capture` betiğinin ayrıldığı görüldü.
- MSVC, godot-cpp ve ayrı bir Windows x64 deneme kitaplığıyla gerçek `FirinBridge.cpp` köprüsünün nesne kaydı ve sinyali çalıştırıldı. Başka bir iş parçacığından gelen üç UTF-8 ileti Godot'a aynı sırada ulaştı. Eski oturum kimlikli iletiler yok sayıldı. Swift sağlayıcısının yerinde yalnızca ileti döndüren bir deneme işlevi kullanıldı. Windows oyununa bu kitaplık eklenmez.
- Google'ın iki ikili SDK arşivi, paketlerindeki SHA-256 değerleriyle doğrulandı. Bildirim ve API başlıkları incelendi. Birleştirilmiş Swift kaynak dosyası Tree-sitter ile ayrıştırıldı. Bu kontrol Swift tür denetimini ya da Apple SDK derlemesini kapsamaz. `actionlint`, Bash ve Python sözdizimi kontrolleri geçti. Test trafiği doğrulaması verilmeden aday yapılandırma oluşturma girişimi reddedildi.

## Yapılandırma

| Bileşen | Değer |
| --- | --- |
| Uygulama | Günışığı Fırını, `com.firinsimulator.bakery`, takım `4WNJT722WH`, Apple ID `6851883701` |
| Sürümler | Kaynak `1.0.0-rc4`, Apple pazarlama sürümü `1.0.0`, aday build numarası açıkça girilir |
| Cihaz | ARM64, yatay iPhone ve iPad, en az iOS 15 |
| Araçlar | Cihaz arşivi için `xcode-27`, Xcode 27.2 ve iOS 27.2 SDK. Intel simülatöründe Xcode 26.3, Python 3.12, SCons 4.9.1 |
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
3. `unsigned` cihaz arşivi `Firin-unsigned-demo.xcarchive.zip` adıyla saklanır. `simulator=true` ile standart macOS çalıştırıcılarında iPhone ve iPad ayrı çalışır. İlk kurulumda yalnız oyun paketi, ikincisinde otomasyon için `QA.pck` kullanılır. `simctl` açılışı ve mağazayı sistem arayüzüyle yakalar, ardından Ayarlar’a geçip aynı sürece döner. Test sağlayıcısı yalnız son aşamada devreye girer.
4. `archive` imzalı arşiv ve IPA üretir. `testflight` ayrıca aynı IPA'yı [App Store Connect'e yükler](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/). Her ikisi de `release/1.0.0-rc2` dalında, doğrulanmış test trafiği ve kullanılmamış pozitif `build_number` ile çalıştırılır. Önayardaki `3` yalnız imzasız deneme için varsayılandır. Yeni yüklemede Apple'da kullanılan son numara kontrol edilip artırılır. İşlem, gruba otomatik dağıtım, inceleme veya genel yayın başlatmaz. Herkese açık iş çıktıları imzasız demo arşivi ve simülatör kanıtlarıyla sınırlıdır. İmzalı IPA ve arşiv GitHub çıktılarında saklanmaz.

Simülatörde `target=devices` iki cihazı, `iphone` veya `ipad` tek cihazı, `probe` oturum istemini yeniden üreten ayrı karşılaştırmayı çalıştırır. `cancel` ile `restore` her seferinde oturum açılmamış yeni bir simülatörde sistem iptalini sınar. Geri yükleme denemesi, standart Apple Silicon çalıştırıcıda iPhone SE kullanır. `reuse_run` yalnız aynı dalın önceki imzasız denemesi için kullanılır. İş akışı üretim kaynaklarını karşılaştırır. Otomasyon değişirse yalnız [QA paketi](../native/ios/repack_qa.sh) yeniden dışa aktarılır. Swift veya oyun kaynakları değişirse tam derleme gerekir.

[Çalıştırıcı](../native/ios/simulator.py) önyüklemeyi, uygulama kaydını, 360 saniye sınırlı kurulumu ve kurulan PCK içeriğini ayrı kontrol eder. Kurulum hatasında en fazla bir temiz cihaz daha dener. 180 saniye yeni aşama görülmezse son aşama, ekran görüntüsü ve süzülmüş günlükler saklanır. CPU ile çizilen simülatör kopyasında 3B çözünürlük ve gölge maliyeti azaltılır. [Otomasyon](../tests/ios_capture.gd) yerleşimden sonra bir kare çizer ve `frame_post_draw` sinyalini bekler. Bu ayarlar fiziksel cihaz paketine girmez.

İmza için GitHub Actions Secrets içinde `IOS_P12_BASE64`, `IOS_P12_PASSWORD` ve `IOS_PROFILE_BASE64` kullanılır. App Store dağıtım profili yalnız bu takıma ve uygulamaya ait olmalıdır. [İmza betiği](../native/ios/sign.sh) geçici anahtar zinciri kullanır. Yükleme için ek olarak App Store Connect takım API anahtarının `ASC_KEY_ID`, `ASC_ISSUER_ID` ve `ASC_KEY_BASE64` değerleri gerekir. Anahtar, profil ve parolalar proje dosyalarına konmaz.

## Satın alma ve kalıcı haklar

| Mantıksal ürün | Apple Non-Consumable kimliği |
| --- | --- |
| Reklamları Kaldır | `com.firinsimulator.bakery.remove_banners` |
| Mahalle Siparişleri | `com.firinsimulator.bakery.neighborhood_orders` |

Yeni tüketilebilir paketlerde `com.firinsimulator.bakery.coins_150`, `com.firinsimulator.bakery.coins_500` ve `com.firinsimulator.bakery.coins_1200` kullanılır. Doğrulanmış işlemde miktar, ürün türü, paket ve ortam kontrol edilir. Bakiye ile işlem özeti aynı kayda yazılır. Yedek de güncellendikten sonra `finish()` çağrılır. Yarım kalan teslim `Transaction.unfinished` ile yeniden denenebilir. Para paketleri kalıcı hak listesine eklenmez.

Bu eşleme App Store Connect'teki fiyatı veya satışa açılma durumunu kanıtlamaz. [FirinNative.swift](../native/ios/FirinNative.swift) yalnız StoreKit'in getirdiği `displayPrice` metnini gönderir. [FirinBridge.cpp](../native/ios/FirinBridge.cpp) oyuna özel bir GDExtension'dır. `FirinStore.request` ile aldığı JSON'u ana UIKit iş parçacığına iletir. Dönüşte kuyruktaki `event` sinyallerini Godot'un kare çağrısında işler. Oyun kartları Swift tarafında tutulmaz.

Başlangıçta `Transaction.updates` dinlenir. Başlangıç ve ön plana dönüşte [currentEntitlements](https://developer.apple.com/documentation/storekit/transaction/currententitlements) ve bitmemiş işlemler kontrol edilir. `AppStore.sync()` yalnız oyuncu geri yüklemeyi seçtiğinde çağrılır. Kalıcı haklar yalnız doğrulanmış, bu uygulamaya ait ve geri çekilmemiş kalıcı ürünlerden oluşur. Godot hak kaydını kalıcı olarak yazıp işlem belirtecini onayladıktan sonra `finish()` çağrılır. İptal veya bekleyen işlem hak vermez. Eksik ya da çevrimdışı sonuçlar tek başına eski hakkı kaldırmaz.

StoreKit geçerli ürün ve yerelleştirilmiş fiyat döndürdüğünde yeni oyuncu satın almayı başlatabilir. Oyun başlangıcında ve ön plana dönüşte uygulama makbuzu için oturum açma isteği başlatılmaz. Yalnız doğrulanmış, beklenen ürüne ve uygulamaya ait StoreKit işlemi hak ortamını belirler. iOS 16 ve sonrasında `transaction.environment`, iOS 15’te doğrulanmış işlemin JSON ortamı kullanılır. Bilinmeyen ortamda hak verilmez. [TestFlight işlemleri](https://developer.apple.com/documentation/storekit/testing-at-all-stages-of-development-with-xcode-and-the-sandbox) `apple_sandbox`, gerçek mağaza işlemleri `apple` kapsamındadır. Boş ya da eksik yanıt kayıtlı hakları silmez. Doğrulanmış geri çekme yalnız ilgili ürünü etkiler.

## Reklamlar, onay ve gizlilik

[Advertising.swift](../native/ios/Advertising.swift) ilk oyun gününde reklam yüklemez. İkinci günden itibaren ilk uygun ekranda [UMP bilgisi](https://developers.google.com/admob/ios/privacy) yenilenir. İzin ekranı oyun alanında da açılabilir. Gerekli formun ardından `canRequestAds` kontrol edilir. Gerekli olduğunda **Duraklatma → Gizlilik tercihleri** ile onay formu yeniden açılabilir.

- [Uyarlanabilir banner](https://developers.google.com/admob/ios/banner) yalnız ayrılan güvenli alana sığdığında gösterilir. Büyük boyut sığmazsa standart 320×50 banner, yalnızca ayrılan alan yeterliyse gösterilir. Oyun ekranında alt şerit için alan ayrılır. İstasyon kartları, arka plan ve tam ekran işlemler sırasında banner gizlenir. Önceki banner kaldırma hakkı bütün bannerları ve gün geçişi reklamını kapsar.
- [Ödüllü reklam](https://developers.google.com/admob/ios/rewarded) yalnız kullanıcının seçtiği deneme kimliğiyle yüklenir. Yalnız SDK'nın kazanım olayı oyun katmanına iletilen `earned` sonucunu üretir. Kapatma ve odak değişikliği ödeme üretmez. İşletim sistemi sinyal oyuna ulaşıp kaydedilmeden süreci kapatırsa yalnız istemci tarafındaki bu yöntem ödemenin korunacağını garanti etmez.
- `unsigned` yapılandırmasında [Google demo kimlikleri](https://developers.google.com/admob/ios/test-ads) kullanılır. İmzalı adayda iOS uygulaması `ca-app-pub-6107626869594815~9084780266`, banner `ca-app-pub-6107626869594815/3783663769` ve mağaza ödülü `ca-app-pub-6107626869594815/1129580260` kullanılır. [Gün geçişi, vardiya ve hız kimlikleri](monetization-4.md) ayrıca doğrulanır. `test_ads_verified` yalnız AdMob'da [iOS 1.0.0 için test modu](https://support.google.com/admob/answer/17080939) veya katılacak cihazların kaydı doğrulanınca seçilir. Bu giriş konsol ayarını değiştirmez. Test modunda gelir oluşmaz. 27 Aralık 2026’da iOS 1.0.0 için test modu kapatıldı. Aynı sürümü yeniden denemeden önce bir test cihazı kaydedin. İki platform için de Avrupa mesajı Türkçe ve İngilizce olarak her yerde, İngilizce ABD mesajı seçilen 24 eyalette etkin. Fiziksel cihazda test reklamı, kazanım ve onay akışları ayrıca denenmeli.
- Reklam kişiselleştirmesi, yayıncı birinci taraf kimliği ve SDK'nın yaklaşık konum toplama seçeneği kapatılır. Konum izni veya ATT istemi eklenmez. UMP onayı, IDFA izni vermez. Konsolda IDFA mesajı ve kullanıcı yaşıyla ilgili ayarlar ayrıca doğrulanmalıdır. [Google'ın gizlilik kılavuzundaki](https://developers.google.com/admob/ios/privacy/strategies) SKAdNetwork girdileri uygulamanın Info.plist dosyasına yazılır.
- SDK gizlilik bildirimleri değişmeden kaynak paketi olarak eklenir. Google Mobile Ads bildirimi cihaz kimliği, yaklaşık konum, reklam verisi, ürün etkileşimi, performans ve tanılama kategorilerini içerir. Cihaz kimliği kaydında sağlayıcı izleme kullanımını da bildirir. UMP bildiriminde yaklaşık konum, performans ve ürün etkileşimi bulunur. [App Privacy yanıtları](https://developers.google.com/admob/ios/privacy/data-disclosure) gerçek imzalı arşivin Xcode gizlilik raporu, konsol yapılandırması ve uygulamanın fiilî davranışıyla karşılaştırılmalıdır.

## Kişisel TestFlight denemesi için metin

**TR** · İlk günün giriş istemeden açıldığını ve arka plandan dönünce oyunun sürdüğünü kontrol et. İkinci gün mağazadaki iki kalıcı ürünün ve üç para paketinin fiyatını kontrol et. Para paketlerinden birini iki kez al. Yeniden açınca ve geri yükleyince fazladan para eklenmemeli. İki günlük geçiş reklamını, maaş muafiyetini ve 2× süresini dene. Satın almayı ve geri yüklemeyi iptal edip oyuna dön. Sandbox'ta Mahalle Siparişleri paketini al, 12 normal satıştan sonra F1’i, simit açılınca S1’i ayrı bir günde dene. Reklamları kaldır, yeniden başlat ve geri yükle. Banner ve geçiş reklamı çıkmamalı. İsteğe bağlı test reklamını önce erken kapat, sonra tamamla. Ödül yalnız tamamlandığında bir kez verilmeli. Canlı reklama dokunma.

**EN** · Check that day one starts without a sign-in prompt and resumes after backgrounding. On day two check the five local prices. Buy one coin pack twice. Reopen and restore to check that no extra coins appear. Test the two-day transition, a covered wage and the 2× timer. Cancel a purchase and a restore, then return to the game. Buy Neighborhood Orders in the sandbox. Try F1 after 12 regular sales and S1 on another day with simit unlocked. Remove ads, restart and restore. Check that neither banners nor transition ads appear. Close an optional test ad early, then complete one. Only completion should pay once. Do not tap live ads.
