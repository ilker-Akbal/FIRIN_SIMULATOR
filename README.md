# Günışığı Fırını · iOS 1.0.0 (5)

**27 Aralık 2026 · [Build 5](https://appstoreconnect.apple.com/apps/6851883701/testflight/ios/de0f586a-007f-4a6b-a2bc-b3b8f4798d82/metadata)** ve beş satın alma ürünü Apple inceleme sırasına alındı. Türkiye saatiyle 03.07’de altı öğenin tamamı için `WAITING_FOR_REVIEW` doğrulandı. Manuel yayın seçili. Oyun henüz yayımlanmadı.

[App Review](https://appstoreconnect.apple.com/apps/6851883701/distribution/reviewsubmissions) · [Gönderim kaydı](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/52029240454) · [İmzalı kaynak](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/commit/777371c44c7480031751aa011379eacb14af79f3) · [iOS doğrulaması](docs/ios.md) · [Önceki Build 4 testleri](docs/monetization-4.md)

Dükkânı açarken **Kasa** kartından ekibin ücretini ödeyebilir veya bir ödüllü reklamla o vardiyanın maaşlarını karşılayabilirsiniz. **Mağaza** dört sekmeye indi. Geri yükleme ve gizlilik işlemleri **Duraklatma** menüsünde.

Kaynak sürümü 1.0.0-rc6. Build 4 ve Build 5 aynı kayıt şemasını kullanır. Uygulamayı silmeden güncelleyin. Şema 12 kaydını Build 3 ile açmayın. Android için versionCode 18 ayrıldı. Daha önce üretilen RC4 paketleri bu değişiklikleri içermez. Yerel deneme için Godot 4.7.2’de `project.godot` dosyasını açıp F5’e basın.

## İlk günler

1. İlk oyunda 72 para ve iki tepsi somun için un ve maya hazırdır. Kısa rehber tezgâh, fırın, raf ve kasa sırasını gösterir. İlk tepsiyi rafa koyduğunuzda dükkân açılır. İlk müşterileri karşılarken ikinci tepsiyi hazırlayın.
2. **Tarifler** ekranında kalan siparişleri ve kilitli tariflerin koşullarını kontrol edin. Açık tarifler sonraki hazırlıkta otomatik olarak talebe girer. Tarifin üzerine dokunarak tezgâha geçin. Bir vardiya açıldıktan sonra müşteri listesi sabit kalır.
3. **Görevler** üzerinden mahalle siparişlerini inceleyin. Listeyi düğmelerin üzerinden de kaydırabilirsiniz. Bir siparişin ayrıntısından dönünce aynı satırda kalırsınız. 12 normal satıştan sonraki hazırlıkta İlk Komşu açılır. Her gün bir dış iş alabilirsiniz. Kafe teklifi kasadadır. İlk üç mahalle görevi ücretsizdir. Okul, Atölye ve Buluşma için kalıcı paket gerekir.
4. **Depo** içinde mahalle bakkalı tek tepsinin eksiklerini tamamlar. Değirmen üç tam tepsilik malzemeyi toplam 6 para indirimle satar. Un ve maya tüm tariflerde ortaktır. Fırıncı aldığı malzemeyi kasayla taşır.
5. **Satış rafı → Üretim planı** açık sipariş, raf ve başlamış üretim miktarlarını gösterir. Küçük rafta üç ürün varsa müşteriler ikmal için yer açacak sırayla gelir. Tezgâh, yanlış tepsinin ikmali engelleyeceği durumda önce gereken tarifi gösterir. Üç ürünlü dengeli yoğun günde 24 sipariş küçük rafta 9/9/6, büyük rafta 8/8/8 dağılır. Beklenen kâr, tam tepsilerden artacak ürünlerin maliyetini de içerir.
6. Gün sonunda rafta, fırında veya taşınırken kalan pişmiş ürünler imha edilir. Malzemeler ve henüz pişmemiş üretim ertesi güne kalır. Fire, ürün maliyetiyle kârdan düşer. Kasadan ikinci kez para alınmaz. Tedarikçi indirimi alım gününde ayrı görünür.

Oyun içi bilgi kartları, görevler, mağaza ve yönetim ekranları açıkken zaman geçer. Duraklatma düğmesiyle süreyi durdurabilirsiniz. Uygulama odağı kaybettiğinde, arka plana geçtiğinde ve sistem satın alma, onay veya reklam pencerelerinde otomatik koruma devam eder.

## İşletme ve ekip

| Seçenek | Açılma koşulu | Tek seferlik bedel | Etki |
| --- | --- | ---: | --- |
| Simit | 12 somun | 0 | Ertesi gün karışık siparişler |
| Fırıncı ayakkabısı | 12 normal satış | 65 | Yürüme ve taşıma hızı %25 artar |
| Paketleme seti | 18 normal satış | 90 | Fırıncının kasadaki işi 0,8 → 0,6 saniye, kasiyerin servisi 2 → 1,5 saniye |
| Mikser | 24 normal satış | 110 | Tezgâh süresi %25 kısalır |
| Büyük raf | 6 simit | 160 | Kapasite 12’den 18’e çıkar |
| Kasiyer | 36 normal satış | 125 | Çalıştığı vardiyada 18 maaşla satışları yapar |
| Tepsi arabası | 48 normal satış | 150 | Fırıncı ve çırağın fırından rafa taşıma süresi %25 kısalır |
| Poğaça | 60 normal satış | 0 | Ertesi gün normal siparişlere katılır |
| Fırın | 72 normal satış | 240 | Tepsi başına 6 saniye kazandırır |
| Raf çırağı | 108 normal satış ve kasiyer | 300 | Çalıştığı vardiyada 24 maaşla uygun tepsileri rafa taşır |
| Dükkân görünümü | 180 normal satış | 240 | İlk ücretli dekorla müşteri sabrı kalıcı olarak 5 saniye uzar. İkinci alım süreyi tekrar artırmaz |

İşe alım ve vardiya seçimi **Ekip** ekranındadır. Hazırlıkta izin verebilirsiniz. Maaşlar sadece açılış gerçekleştiğinde, çalışan başına bir kez kesilir. Yoğun gün seçeneği 180 normal satıştan sonraki hazırlıkta Tarifler ekranına gelir. Ustalık ve Mahalle Defteri, açıldıklarında Görevler ekranındadır.

## Mağaza ve reklamlar

Ana ekrandaki **Mağaza** dört sekmeyle açılır.

- **Paketler** kalıcı Mahalle Siparişleri paketini ve Reklamları Kaldır ürününü cihaz mağazasından alınan yerel fiyatlarla gösterir. Paketin sahibi okul görevlerine doğrudan geçebilir.
- **Para** sekmesinden 150, 500 ve 1.200 oyun parası alabilirsiniz. Paketler tekrarlanabilir. Kasa artışı faaliyet kârını etkilemez. Para bu kayıtta kalır. Kalıcı ürünleri geri yüklemek harcanmış veya önceki kayıttaki parayı yeniden vermez.
- **Ekipman** içindeki paketleme seti ve tepsi arabası hazırlıkta bir kez oyun parasıyla alınır. Harcama yatırıma yazılır. Ekipmanlar kayıtla birlikte kalır.
- **Ödül** ikinci günden itibaren satışlı bir kapanışın ardından satış başına bir para, en fazla 24 para sunar. İsteğe bağlı reklamın kazanım sinyali aynı teklif için bir kez ödeme yapar. Erken kapatma ödeme sağlamaz. Teklif alınana kadar korunur.

**Duraklatma** menüsünde gizlilik politikasına ulaşabilir, gerekli bölgelerde gizlilik tercihlerini değiştirebilir ve mobilde kalıcı satın alımları geri yükleyebilirsiniz.

İkinci günden itibaren reklam isteği yapılabildiğinde oyun ekranının altında, mağazada ve kapanışta banner için yer ayrılır. Banner kaldırma hakkı varsa veya yükleme başarısız olursa boşluk kalmaz. Bir sonraki ziyarette yeniden denenebilir. Banner kaldırıldığında isteğe bağlı ödüllü reklam kullanılabilir.

İki oyun günü tamamlandığında **Yeni güne başla** düğmesi hazır bir geçiş reklamını bir kez gösterebilir. Oyun yüklemeyi beklemez. Kapanışta ödüllü reklam izlediyseniz ikinci bir reklam çıkmaz. Mevcut banner kaldırma hakkınız geçiş reklamını da kapatır.

Mobilde **Ekip** ekranından vardiyaya katılacak çalışanları seçin. **Kasa** kartında maaş ödemesi varsa iki seçenek görürsünüz. **Dükkânı aç** gösterilen tutarı öder. **Reklam izle** seçeneğinde ödül kazanılınca dükkân açılır. O gün kasiyerin 18 ve raf çırağının 24 para tutarındaki ücretlerinden yalnızca vardiyaya seçilenlerin ücreti karşılanır. İkisi birlikte çalışıyorsa tek reklam 42 para karşılar. Yoğun gün seçtiyseniz iki yöntemde de 12 para tanıtım gideri ödersiniz. Ödül kazanılmazsa dükkân açılmaz ve ücret kesilmez. İşe alım ve ertesi günün maaşları değişmez.

Mobilde ikinci günden itibaren 2× hız için ilk 10 gerçek dakika ücretsizdir. Sayaç yalnızca 2× açıkken ve oyun ilerlerken çalışır. Süre bitince oyun 1× hızına döner. Hız düğmesine dokunup reklamı tamamlarsanız 10 dakika daha 2× kullanabilirsiniz. Gün değişiminde ve yeniden açılışta kalan süre korunur. Reklam köprüsü bulunmayan masaüstü sürümünde hız sınırlaması yoktur.

İç test sürümünde **Duraklatma → Reklam tanısı · TEST** üzerinden StoreKit sorgusunu ve uygulanan hakkı ayrı inceleyebilirsiniz. Tanı ile hata sonrasında gösterilen elle reklam deneme düğmesi yalnız iç test sinyali alan sürümlerde açılır.

Tanı ekranı UMP yanıtı, `canRequestAds`, SDK başlangıcı, banner ve ödüllü reklamın son durumunu gösterir. Ekrana geçince banner gizlenir. Yeni istek gönderilmez. Son 16 olay yalnızca bellekte tutulur. Hesap, cihaz, makbuz ve işlem kimliği kaydedilmez. Bu ekrandan oyun parası veya ürün hakkı verilmez.

## Kayıt ve kontrol

Şema 12, önceki kayda bir kez 600 saniye verir ve gün geçişi sayacını sıfırdan başlatır. Alışveriş hakkını, ekipmanları, vardiyayı ve bekleyen ödülü korur. Şema 12’yi Build 3 veya daha eski bir sürümle açmayın.

Şema 11, şema 10 kaydına iki ekipmanı satın alınmamış olarak ekler. Ürün hakları, bekleyen ödül ve vardiya sayaçları korunur. Şema 11 kaydını Build 2 ile açmayın.

Şema 10, şema 9’daki ürün haklarını, beceri rozetini, görünümleri ve açılmış vardiyanın siparişlerini korur. Eski kapanıştaki stok geçmişe dönük imha edilmez. Önceki kayıtta seçilmiş kasiyer için yeniden işe alım ödemesi istenmez. Eski kaydı bu sürümle ilk kez açmadan önce ayrı bir test kopyası alın. Şema 10’u Build 1’e geri yazmayın.

```sh
godot --headless --import
godot --headless --resolution 1280x720 --script tests/build2.gd
godot --headless --resolution 1560x720 --script tests/ios_headless.gd
godot --headless --script tests/rc3_rules.gd
godot --headless --resolution 960x720 --script tests/rc3_live.gd
godot --headless --resolution 1560x720 --script tests/store_touch.gd
godot --headless --resolution 1560x720 --script tests/monetization.gd
godot --headless --resolution 1560x720 --script tests/mobile_banner.gd
```

İlk komut kaynakları içe aktarır. İlk test 13 günlük oyun akışını, küçük rafı, fireyi, ücretleri, kartları, yerleşimi, eski kayıtları ve 24 satışla 6 kafe tesliminin aynı gün yapılmasını sınar. İkinci test iOS deneme akışını masaüstünde taklit sağlayıcıyla çalıştırır. Önceki sürüm testleri eski menü, bekleme ve stok kurallarının tarihsel örnekleridir.

RC4 için Godot 4.7.2’de `store_touch.gd` 330/330 ve `rc3_live.gd` 236/236 geçti. Dokunma ve sürükleme, geri yüklemeden sonra ilk görev ve liste konumuna dönüş, eski sekmeden kalan düğmeler, ekipman bedelleri ve süreleri, reklam izni, banner kaldırma ve ödül tekrarları sınandı. Satın alma ve ödül olaylarını test sağlayıcısı üretti.

Build 2 kodunun oluşturduğu yalıtılmış şema 10 kayıtlarıyla şema 11 geçişi, hasarlı kayıttan yedeğe dönüş ve yeniden yükleme 24/24 geçti. Windows EXE ayrı bir profilde 300 kare çalışıp hatasız kapandı. Oyuncu kaydı ve yedeğinin SHA-256 değerleri değişmedi.

RC3 kontrollerinde oyun ve arayüz 1.381/1.381, masaüstü iOS senaryosu 61/61, küçük raf ve kapanış 980/980, canlı kartlar ve deneme sağlayıcısı 236/236 geçti. İlk yedi günlük otomatik rotada kasada sırasıyla 144, 210, 258, 146, 224, 268 ve 177 kaldı. Dördüncü gün büyük raf, yedinci gün kasiyer alındı. Ustalık gününde 24 satış ve 6 kafe teslimiyle 282 gelir, 48 fire maliyeti ve 66 faaliyet kârı doğrulandı. Bu sonuçlar insan oyuncu denemesi içermez.

## iOS doğrulama sırası

- [Apple’ın uygulama gönderme koşulları](https://developer.apple.com/app-store/submitting/) uyarınca cihaz arşivi için Xcode 27 ve iOS SDK 27 veya üzeri gerekir. Bu dal [xcode-27 çalıştırıcısında](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md) Xcode 27.2 seçer. Hedef iOS 15.0 olarak kalır. Önce imzasız cihaz arşiviyle deneyin. İş akışında `mode=unsigned` ve `simulator=false` seçin.
- Intel simülatör paketi yalnız uyumluluk testi için eski 26.x araç zincirini kullanır. İmzalı arşiv ve IPA ayrı denetlenir. Simülatör testi Xcode 27 cihaz testinin yerini tutmaz. İmzalı çalışma sadece önceden yetkilendirilmiş sürüm dalında mümkündür.
- Kişisel TestFlight öncesi doğru AdMob test uygulaması veya test cihazı ayarını doğrulayın. Canlı reklam tıklamayın. Hem banner sahibi olmayan testçide gösterimi hem banner kaldırma hakkı olan kullanıcıda gizlenmesini, erken kapatma ile kazanılmış ödülü ve StoreKit geri yüklemeyi kontrol edin. App Store için hazırlanan Build 5’te test araçları kapalıdır. Apple’da manuel yayın seçilidir.

---

<details>
<summary>Build 1 ve daha eski sürümlerin arşivi. Aşağıdaki menü, kayıt ve test kuralları RC3 öncesine aittir.</summary>

# Fırın Simülatörü · 1.0.0-rc2

Günışığı Fırını’nda bir tepsi somun hazırlayıp satışa çıkarın. Normal satışlarda toplam 24 somuna ulaştığınızda simit açılır. Altı simit sattıktan sonra hazırlık aşamasında rafı genişletebilirsiniz. Dördüncü günden itibaren talebe göre menünüzü planlayabilir, toplam 60 satıştan sonra kasayı bir vardiyalığına kasiyere bırakabilirsiniz. **90 normal satıştan sonra** komşu kafeye altı poğaça hazırlamak için kasadaki günlük teklifi inceleyebilirsiniz. **120 normal satışta** kalıcı fırın geliştirmesi açılır. **150 normal satıştan sonraki ilk hazırlıkta** poğaçayı günlük menüye kendiniz ekleyebilirsiniz. **180 normal satıştan sonraki ilk hazırlıkta** mahalleye duyuru yaparak Yoğun gün seçebilirsiniz.

## Windows’ta başlatma

1. `C:\Dev\FIRIN_SIMULATOR\artifacts\builds\Firin-1.0.0-rc2.exe` dosyasına çift tıklayın. Oyun dosyaları EXE içinde.
2. Fareyle hamur tezgâhına veya sarı etiketine tıklayın. **6 somun hazırla** düğmesine basın.
3. Tepsi hazır olduğunda **Fırın** üzerinden pişirmeyi başlatın. Pişen tepsiyi **Satış rafı** üzerinden yerleştirin. İlk gün müşteri hemen gelir. Sipariş balonu müşteriyi takip eder. Sarı okun gösterdiği kasaya veya **Kasa** etiketine dokunup **Sat +7** düğmesine basın. İlk satıştan sonra simit hedefini görebilirsiniz.
4. Her işlem kartı açıldığında saat durur. **Esc** veya **Android geri** önce kartı kapatır. Oyun ekranında aynı tuşla duraklatma menüsünü açabilirsiniz. Ses, dil, yardım ve öğreticiyi atlama seçenekleri bu menüdedir.

Hazırlık veya pişirme sürerken tezgâha ya da fırına dokunduğunuzda kart, işlem süresinin durduğunu açıkça belirtir. **Oyuna dön** yalnızca kartı kapatır. Manuel duraklatma veya arka plan duraklatması yoksa işlem kaldığı süreden devam eder.

Godot ile açmak için proje yöneticisinde **İçe aktar** ile `C:\Dev\FIRIN_SIMULATOR\project.godot` dosyasını seçin. Projeyi açıp **F5** tuşuna basın. Aynı projeyi doğrudan PowerShell’den de çalıştırabilirsiniz.

```powershell
Set-Location -LiteralPath 'C:\Dev\FIRIN_SIMULATOR'
& 'C:\Dev\Godot\Godot_v4.7.2-stable_win64.exe' --path .
```

## Oyun hızı

İlk gün ve ilk öğretici **1×** hızda başlar. İkinci günün hazırlığından itibaren sağ üstte, duraklatma düğmesinin solunda **1× / 2×** düğmesi görünür. Hazırlıkta veya açık vardiyada tek dokunuşla hız değişir. Düğmedeki sayı seçili hızı gösterir.

- **2×** seçtiğinizde bir gerçek saniyede iki oyun saniyesi geçer. Hamur hazırlama, pişirme, yürüyüş ve taşıma, satış ve kasiyer servisi, müşteri gelişi, sabır ve vardiya saati birlikte hızlanır.
- Sayaçlar **aktif oyun süresini** gösterir. Geliştirilmiş fırında somun 18 oyun saniyesinde pişer. Kesintisiz 2× hızda bu yaklaşık 9 gerçek saniyedir. Hız değişimi yalnızca bundan sonra geçecek zamanı etkiler.
- Açık işlem kartı, manuel duraklatma veya arka plan oyunu durdurur. Son duraklatma nedeni kalkınca seçilen hızla devam edilir. Arka planda veya kapalıyken geçen süre eklenmez. Bildirimlerin okunma süresi, dokunma koruması, sesler ve otomatik kayıt aralığı hızdan etkilenmez.
- Hız oturum boyunca geçici olarak tutulur. Kayıt yazmak ve aynı oturumda arka plandan dönmek hızı korur. Kapanışta, yeni günde ve kayıt yüklenince hız **1×** olur. Yoğun gün seçimi kayıtta korunur.

## Sonraki günler

- İlk günden sonra hazırlıkta en az bir menü ürününü rafa koyup kasadan dükkânı açın. Simit açılınca **Günün menüsü** üzerinden önce yeni ürünü ekleyip isterseniz somunu çıkarın. Her zaman en az bir ürün seçili kalır. Simit açıldıktan sonra hazırlıkta **Kasa** kartı, seçili menüye göre ürün başına beklenen siparişleri gösterir.
- Hamur tezgâhı ile fırın aynı anda birer parti alır. Pişen tepsi alınana kadar ısıtma durur. Tepsiyi satış rafına aktarmak için rafta en az altı boş yer gerekir. Yer yoksa ürünler tepside bekler.
- Depo, seçtiğiniz tarifin bir tepsilik eksiklerini gösterir. Nakit ve stok tükenirse aynı yerde müşteri malzemesiyle yapılan bir işçilik siparişi çıkar. Siparişi kabul edin, somun hazırlayın, pişirin ve raftan teslim edin. Ödeme 24’tür. İptal etmek için depoya dönün.
- Vardiya en fazla 240 aktif saniye sürer. Normal talebin tamamı satılır ve kabul edilmiş bir toplu sipariş beklemiyorsa gün erken kapanır. Kapanışta yarım kalan üretim ertesi güne devreder. Raporu kapatırsanız **Gün sonu raporu** düğmesiyle tekrar açıp **Yeni güne başla** seçeneğini kullanın.
- Raf geliştirmesi bir kereye mahsus 160 tutar. Hazırlıkta **Satış rafı** üzerinden satın alabilirsiniz.

## Üretim planı

İkinci günün hazırlığından itibaren **Satış rafı → Üretim planı** yoluyla kalan ihtiyacı görebilirsiniz. Bu ayrıntı hazırlıkta ve açık vardiyada isteğe bağlıdır. Tepsiyi doğrudan rafa koyabilir veya rafı eskisi gibi geliştirebilirsiniz. **Rafa dön**, çarpı veya geri tuşu raf kartına döner. İki kart arasında oyun saati durur. Rafı kapatınca başka bir duraklatma nedeni yoksa seçili 1× veya 2× hızla devam edersiniz.

Her ürün ayrı hesaplanır. Menüdeki ürünler, kabul edilmiş dış iş, menü dışındaki mevcut stok ve üretim gösterilir.

- **Mahalle** işi kabul edilince bekleyen aşamalardaki ürünler toplanır. Üstte sıradaki teslimat görünür. Servisteki ürünü dış işe veremezsiniz. Teslim, iptal ve süre sonunda kalan ihtiyaç yeniden hesaplanır.

- **Kalan sipariş** hazırlıkta o anki menü, profil ve Normal / Yoğun gün önizlemesini kullanır. Vardiyada henüz gelmeyenler ile kuyruktakiler sayılır. Servisteki müşteri satış bitene kadar kuyrukta, ürünü de rafta sayılır. Satış tamamlandığında ikisi birlikte düşer. Ayrılan müşterilerin siparişleri çıkarılır.
- **Kafe** işi kabul edildiğinde kalan poğaça siparişine 6 eklenir. Normal siparişler ve kafe aynı stoğu paylaşır. Teslimde stok ve yükümlülük birlikte azalır. İptalde stok korunur. Teklif, teslim edilmiş veya süresi dolmuş iş ek talep oluşturmaz. Poğaça menüdeyken bekleyen kafe işi varsa kasa açılışı yine engeller.
- **Rafta** o anda satış rafında duran ürünleri gösterir. **Üretimde** size ait hamur, fırındaki tepsi ve taşınan ürünleri kapsar. Pişmiş tepsi de rafa bırakılana kadar üretimde sayılır. Taşınan tepsi bir kez sayılır. Kullanılmamış malzemeler ve müşterinin malzemesiyle yapılan işçilik siparişi hesaba girmez.
- **Ek tepsi** için kalan siparişten raftaki ve üretimdeki miktar çıkarılır. Eksik varsa altıya bölünür ve yukarı yuvarlanır. Örneğin 9 somun siparişi, rafta 3 ve üretimde 6 somun varsa ek tepsi gerekmez. Altı somunu yine de tamamlayıp rafa taşımanız gerekir.

Planı görüntülemek alışveriş, ödeme, sipariş kabulü veya üretim başlatmaz. Müşteri sırasını kesinleştirmez ve stok ayırmaz. Menü veya gün türü değişince tekrar açarak güncel miktarları görebilirsiniz. Bu hesap malzeme bütçesi, üretim sırası veya yetişme süresi önermez.

Standart rafın iki çeşit sınırı menüde nötr bir bilgi olarak gösterilir. Bekleme anında **Sıradaki müşteri bekleniyor** yazısı görünür. Devam eden iş ve hazır tepsiyi taşıma yönlendirmeleri önceliğini korur.

## Kalıcı fırın geliştirmesi

**Hazırlıkta Fırın → Fırını geliştir** yolunu izleyin. Geliştirme, normal satışların toplamı 120’ye ulaşınca kalıcı olarak açılır. Kasiyerin satışları da sayılır. Kafe teslimleri ve işçilik siparişleri sayacı artırmaz. Raf satın almanız, kasiyer çalıştırmanız veya toplu sipariş tamamlamanız gerekmez.

- Fiyat bir defaya mahsus **240**. Kartta ödeme sonrası kalan para görünür. Nakit yetersizse eksik tutarı görebilirsiniz. Kartı kapatmak ödeme yapmaz.
- Fırın boş olmalı. Pişmekte olan, pişmiş ve bekleyen ya da fırına veya rafa taşınan tepsi varken satın alamazsınız. Tezgâhta hamurun hazırlanıyor veya hazır olması satın almayı engellemez.
- Tam 240 ile satın alabilirsiniz. Kasada para kalmazsa elinizdeki malzemelerle devam edebilir, mevcut koşullarda depodan işçilik siparişi alabilirsiniz.
- Satın alma tepsiyi kendiliğinden fırına vermez. Hazır hamur dahil sonraki her tepsi **6 aktif saniye daha kısa sürede** pişer. Fırın bir tepsi, tepsi 6 ürün alır. Hazırlık, malzeme, satış fiyatı ve günlük gider değişmez.

| Tarif | Hazırlık | Standart pişirme | Geliştirilmiş pişirme |
|---|---:|---:|---:|
| Somun | 12 sn | 24 sn | 18 sn |
| Simit | 16 sn | 30 sn | 24 sn |
| Poğaça | 22 sn | 36 sn | 30 sn |

Geliştirilen fırının kemerinde yeşil kaplama, pirinç detaylar ve sıcaklık göstergesi belirir. Etiketteki sayaç kalan süreyi, çubuk tamamlanan kısmı gösterir. Fırın kartından toplam ve kalan süreyi birlikte görebilirsiniz. Kart açıkken, manuel duraklatmada ve uygulama arka plandayken pişirme ilerlemez.

### Nakit ve faaliyet kârı

Fırın için ödenen 240 nakitten bir kez düşer. **Gün sonu raporu → Maliyet ve kâr → Yatırım harcamaları** satırında o günün yatırımları toplanır. Raf ve fırın aynı gün alınırsa toplam 160 + 240 = **400** olur. Yatırım, satılan ürün maliyetine veya işletme giderine eklenmez. Aynı sayıda ve aynı fiyattan satış yapıldığında faaliyet kârı değişmez.

## Dükkân görünümü

Yoğun gün erişimi açıldığında **Duraklatma → Dükkân görünümü** de açılır. Hazırlıkta bu menüden görünüm seçebilirsiniz. Açık vardiyada seçenek pasiftir. İlk uygun hazırlıkta bir defalık kısa bildirim görünür.

| Görünüm | Tek seferlik bedel | Dekor |
|---|---:|---|
| Günışığı / Sunshine | Ücretsiz | İlk dükkândaki kırmızı ve krem tente, turkuaz ahşap, toprak saksılar |
| Adaçayı / Sage | 240 | Krem ve yeşil tente, sıcak yeşil kaplama ve pencere ayrıntıları, yeşil kenarlı saksılar |
| Mavi Çini / Blue Tile | 240 | Krem ve mavi tente, mavi ahşap ve pencere çerçeveleri, açık şeritli mavi saksılar |

- **Önizleme** için bir görünüme dokunun. Kasanız yetmese de dükkânı bu renklerde görebilirsiniz. Panelde fiyat ve alım sonrası kasa veya eksik tutar gösterilir. Çarpı ya da geri tuşu son kalıcı görünümü geri getirir ve duraklatma menüsüne döner. **Oyuna dön** ile kaldığınız hızda devam edersiniz.
- **Satın al ve kullan** seçilen görünümü 240 oyun parası karşılığında kalıcı olarak açar ve uygular. Tam 240 yeterlidir. **Kullan** ile sahip olduğunuz görünümler arasında ücretsiz geçiş yapabilirsiniz. Günışığı her zaman sizindir. Geçiş için ücret alınmaz ve iade yapılmaz.
- Her satın alma **Gün sonu raporu → Maliyet ve kâr → Yatırım harcamaları** toplamına bir defa eklenir. Raf ve bir görünüm aynı gün alındığında yatırım 400 olur. Raf, fırın ve iki görünüm birlikte 880 tutar. Yeni gün başladığında günlük yatırım sıfırlanır. Seçiminiz ve sahipliğiniz korunur.
- Görünümler yalnızca dekoru değiştirir. Faaliyet kârı, satış fiyatları, talep, stok, süreler ve ekipman aynı kalır. Görünüm kimlikleri, adları, renkleri ve fiyatları `scripts/looks.gd` içinde tanımlanır.

## Ustalık hedefi

**Duraklatma → Ustalık hedefi** seçeneği Yoğun günle birlikte, 180. normal satıştan sonraki ilk hazırlıkta açılır. Hedef isteğe bağlıdır. Kartı açmadan da kazanabilirsiniz. Hazırlıkta o anki seçimleri, vardiyada açılışta kesinleşen planı görürsünüz. Kapanıştan sonra raporu geri tuşuyla kapatıp duraklatma menüsünden aynı günün sonucuna bakabilirsiniz.

**Usta Fırıncı / Master Baker** rozetini kazanmak için aynı gün şu iki işi tamamlayın.

1. Büyük rafı edindikten sonra menüye somun, simit ve poğaçayı ekleyin. Kafeden sipariş alıp **6 poğaçayı hazırlıkta teslim edin**. Poğaça menüdeyken kabul edilmiş kafe siparişi açılıştan önce tamamlanmalıdır. İptal ederseniz dükkânı açabilir, hedefi ertesi gün tekrar deneyebilirsiniz.
2. **Yoğun gün** seçerek dükkânı açın. Açılışta kesinleşen **24 normal siparişin tamamını** karşılayın. Somun, simit ve poğaça sırasıyla 8/8/8, 14/5/5, 5/14/5 veya 5/5/14 olabilir. Kafe teslimi ve işçilik siparişleri normal satışa eklenmez. 18 normal satış ve 6 kafe poğaçasıyla hedef tamamlanmaz.

Oyun son satışı ve işletme giderini işledikten sonra **kapanışta** sonucu otomatik değerlendirir. İlk başarıda raporda rozet, buğdaylı duvar süsünde altın yıldız belirir. Kazanılan gün hedef kartında kalır. Yeni güne aynı kayıt, para, ekipman, devreden stok ve görünümle devam edersiniz. Sonraki günlerde daha az satış yapsanız da rozet sizindir.

Manuel servis, kasiyer, hız, fırın türü, önceki günden kalan ürünler ve dükkân görünümü sonucu değiştirmez. Ücretli görünüm gerekmez. Rozetin nakde, kâra, talebe, kapasiteye veya sürelere etkisi yoktur.

## Kurulum ve çıktılar

| Öğe | Değer |
|---|---|
| Proje kökü | `C:\Dev\FIRIN_SIMULATOR` |
| Motor | Godot 4.7.2.stable.official.ed1daf0bf, GDScript, GL Compatibility |
| Şablonlar | `C:\Users\HP\AppData\Roaming\Godot\export_templates\4.7.2.stable` |
| Windows x86-64 release | `C:\Dev\FIRIN_SIMULATOR\artifacts\builds\Firin-1.0.0-rc2.exe` |
| Android debug | `C:\Dev\FIRIN_SIMULATOR\artifacts\builds\Firin-1.0.0-rc2-debug.apk` |
| Android hedefi | ARM64 ve x86-64, paket `com.firinsimulator.bakery`, versionCode 14, minimum API 24, hedef API 36 |
| Araçlar | JDK 17.0.21, Android SDK Build Tools 36.1.0, imza v2/v3 doğrulandı |
| iOS | [TestFlight 1.0.0 (1)](docs/ios.md) · ARM64 · yalnız Firin - Personal QA. Apple `VALID` ve `IN_BETA_TESTING` bildirdi. Hesap sahibinin daveti `INVITED`. |

Android’de USB hata ayıklaması açık, yetkilendirilmiş bir test cihazına kurmak için proje kökünden çalıştırın.

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r '.\artifacts\builds\Firin-1.0.0-rc2-debug.apk'
```

Temel oyun çevrimdışı çalışır. Satın alma, geri yükleme ve reklam hizmetleri bağlantı gerektirebilir. Modeller, arayüz simgeleri ve sesler proje içinde üretilir. Nunito yazı tipinin lisansı `assets/OFL.txt` içindedir.

## Kayıt ve denge

Windows’ta kayıt `%APPDATA%\Godot\app_userdata\FIRIN_SIMULATOR\bakery.json` dosyasına yazılır. Ayarlar aynı sürümlü kayıttadır. Ekonomik işlemlerde, arka plana geçişte ve aktif işlerde beş gerçek saniyelik aralıklarla kayıt alınır. Yazılan dosya doğrulandıktan sonra son sağlam sürüm `.bak` olarak saklanır. Geçerli kayıt bulunamazsa bozuk dosyalar korunur ve ekranda uyarı gösterilir. Tüm kopyalar okunamıyorsa otomatik yazma devre dışı kalır.

Başlangıçta kasada 100, depoda ikişer tepsilik un ve maya bulunur. Standart raf 12, büyük raf 18 ürün alır. Standart fırında altılı somun tepsisinin malzeme bedeli 18, hazırlık süresi 12 sn ve pişirme süresi 24 sn’dir. Simitte bu değerler 24, 16 sn ve 30 sn olur. Bir somun 7, bir simit 9 getirir. Denge ayarları `scripts/balance.gd` içindedir.

| Gün | Müşteri | Geliş aralığı | Kuyruk sınırı | Sabır |
|---|---:|---:|---:|---|
| 1 | 12 | 11 sn | 2 | Sınırsız |
| 2 | 12 | 15 sn | 3 | 45 sn |
| 3 ve sonrası · Normal gün | Profil öncesi 18, sonra 6–18 | 12 sn | 3 | 45 sn |
| Yoğun gün | 8–24 | 9 sn | 3 | 45 sn |

## Günün talebini planlama

**Normal poğaça satışı açılmadan önce** günlük profiller en erken 4. günde, simit tarifi açıkken ve en az 6 normal simit satılmışken **yeni bir hazırlığa geçince** başlar. O zamana kadar iki ürünlü menüde siparişler somun ve simit olarak sırayla gelir. İlk uygun gün dengelidir. Sonra somun ağırlıklı, simit ağırlıklı ve tekrar dengeli gün gelir. O günün profili kayıtla birlikte saklanır.

| Profil | Yalnız somun | İki ürün | Yalnız simit |
|---|---:|---:|---:|
| Dengeli | 12 somun | 9 somun + 9 simit | 12 simit |
| Somun ağırlıklı | 18 somun | 14 somun + 4 simit | 6 simit |
| Simit ağırlıklı | 6 somun | 4 somun + 14 simit | 18 simit |

- **Günün menüsü** kartında en az bir ürün seçin. Menü değiştikçe sipariş sayısı ve tahmini kâr güncellenir. Örneğin simit ağırlıklı bir günde yalnız somun sunarsanız 6 sipariş alırsınız. Menü dışı ürün istenmez.
- **Kasa** kartı aynı planı gösterir. Açılışta sıra kesinleşir. Az istenen üründen 4 adet varsa bunlar 3., 7., 12. ve 16. müşteriye dağılır. Kaydı yüklemek bu sırayı değiştirmez.
- **Hepsi satılırsa tahmini kâr** tüm siparişlerin gelirinden satılacak ürünlerin birim maliyetlerini (somun 3, simit 4), 12 işletme giderini ve seçilmişse 18 kasiyer ücretini düşer. Örneğin 6 somun ve kasiyer seçimi 6 zarar gösterir. Seçiminiz korunur.
- Açık vardiyanın 240 saniyesi dükkânı açınca başlar. Hazırlık ve duraklatmalar bu süreye girmez. Gün sonunda işletme giderinin kasanın karşılayabildiği kısmı alınır. Karşılanamayan tutar borç olarak devretmez.

### Poğaçalı günlük menü

Somun, simit ve poğaçanın **normal** satışları aynı ilerleme sayacına eklenir. Kafe teslimi ve işçilik ödemesi bu sayacı artırmaz. 150. satış o günün sırasını değiştirmez. Sonraki hazırlıkta kısa bir bildirim görünür ve dört profilli döngü **Dengeli** ile başlar. Sırayla somun, simit ve poğaça ağırlıklı günler gelir, ardından döngü tekrar eder. Menüyü düzenlemek veya kaydı yüklemek profili değiştirmez.

- **Günün menüsü** kartında ürüne dokunarak ekleyin ya da çıkarın. Poğaça başlangıçta seçili değildir. 12 ürünlük standart rafta en fazla **iki**, 18 ürünlük büyük rafta **üç** çeşit seçebilirsiniz. En az bir ürün seçili kalır. Üçüncü çeşidi eklemek için önce bir ürünü çıkarın veya **Satış rafı** üzerinden rafı 160 karşılığında genişletin. Menü sınırı fiziksel stoğu etkilemez. Standart rafta 3 somun, 3 simit ve 6 kafe poğaçası birlikte durabilir.
- **Kasa** kartından açılış için rafta seçili ürünlerden en az bir adet olması yeterlidir. Günün tüm siparişlerini önceden hazırlamanız gerekmez. Açılışta müşteri sırası sabitlenir. Vardiya sırasında menü değiştirilemez.
- Her normal poğaça satışı raftan bir ürün düşürür, kasaya 11 ekler, satılan ürün maliyetine 5 ve normal satış sayısına 1 yazar. **Sat +11** ve kasiyer aynı satış işlemini kullanır. Normal satış açıldıktan sonra aynı tarifle birden fazla altılı tepsi üretebilirsiniz.

Aşağıdaki **Normal gün** tablosunda sipariş adetleri **somun / simit / poğaça** sırasındadır. Menüde gösterilen tahmin ve açılışta belirlenen müşteri sırası aynı plandan gelir.

| Menü | Dengeli | Somun ağırlıklı | Simit ağırlıklı | Poğaça ağırlıklı |
|---|---:|---:|---:|---:|
| Somun | 12 / 0 / 0 | 18 / 0 / 0 | 6 / 0 / 0 | 6 / 0 / 0 |
| Simit | 0 / 12 / 0 | 0 / 6 / 0 | 0 / 18 / 0 | 0 / 6 / 0 |
| Poğaça | 0 / 0 / 12 | 0 / 0 / 6 | 0 / 0 / 6 | 0 / 0 / 18 |
| Somun + simit | 9 / 9 / 0 | 14 / 4 / 0 | 4 / 14 / 0 | 6 / 6 / 0 |
| Somun + poğaça | 9 / 0 / 9 | 14 / 0 / 4 | 6 / 0 / 6 | 4 / 0 / 14 |
| Simit + poğaça | 0 / 9 / 9 | 0 / 6 / 6 | 0 / 14 / 4 | 0 / 4 / 14 |
| Üç ürün (büyük raf) | 6 / 6 / 6 | 11 / 4 / 3 | 4 / 11 / 3 | 4 / 3 / 11 |

Normal günde **tahmini normal satış kârı** normal sipariş gelirinden satılan ürün maliyetini, 12 işletme giderini ve seçilmişse 18 kasiyer ücretini düşer. Dengeli üçlü menüde kasiyerle 162 − 72 − 12 − 18 = **60** beklenir. Kafe teslimi ayrıca 36 kazandırır. Gün sonu raporu toplam adedi, **Maliyet ve kâr** kartı normal ve toplu satışları ayrı ayrı gösterir.

## Yoğun gün ve mahalle duyurusu

**180 normal satıştan sonraki ilk hazırlıkta** kısa bir bildirim gelir. Kasiyerin ve sizin sattığınız somun, simit ve poğaçalar birlikte sayılır. Kafe teslimleri ve kurtarma işleri sayılmaz. Erişim kalıcıdır. Rafı veya fırını geliştirmeniz, kasiyer çalıştırmanız ya da kafeye teslimat yapmanız gerekmez. 180. satışın yapıldığı günün planı ve masrafları değişmez.

**Günün menüsü** kartında her yeni hazırlık **Normal gün** ile başlar. **Yoğun gün · 12** seçeneğiyle mahalleye duyuru yapabilirsiniz. Hazırlıkta iki seçenek arasında ücretsiz geçiş yapın ve değişen siparişlerle kâr tahminini karşılaştırın. Aynı hazırlığı tekrar açtığınızda seçiminiz korunur. Günlük profil ve dört günlük döngü seçimden etkilenmez. Dükkân açıldığında gün seçimi, ürün adetleri, müşteri sırası ve geliş aralığı kesinleşir.

| Özellik | Normal gün (dört profil açıldığında) | Yoğun gün |
|---|---:|---:|
| Menüye ve profile göre müşteri | 6–18 | 8–24 |
| Geliş aralığı | 12 oyun sn | 9 oyun sn |
| Manuel serviste açılış bedeli | 0 | 12 |
| Kasiyerle açılış bedeli | 18 | 30 |

İlk müşteri açılışta gelir. Her müşteri bir ürün ister. Kuyruk en fazla üç kişidir. Sabır 45, kasiyer servisi 2 ve vardiya sınırı 240 aktif oyun saniyesidir. **1× / 2×** seçimi gün tercihinden bağımsızdır. Yoğun günde kesintisiz 2× hızda müşteri geliş aralığı yaklaşık 4,5 gerçek saniyedir.

### Yoğun gün talebi

Rakamlar **somun / simit / poğaça** sırasındadır. Yalnız seçilen ürünlerin potansiyeli hesaba katılır. Dengeli profilde her ürünün potansiyeli 16’dır. Diğer profillerde öne çıkan ürünün potansiyeli 24, kalan iki ürünün her birininki 8’dir. Toplam 24’ü aşarsa her ürünün payı 24 ile çarpılıp toplam potansiyele bölünür. Tam kısımlar ayrıldıktan sonra kalan siparişler en büyük kesirden başlayarak dağıtılır. Eşitlikte öncelik somun, simit, poğaça sırasındadır. Normal günün yuvarlanmış adetleri bu hesapta kullanılmaz.

| Menü | Dengeli | Somun ağırlıklı | Simit ağırlıklı | Poğaça ağırlıklı |
|---|---:|---:|---:|---:|
| Somun | 16 / 0 / 0 | 24 / 0 / 0 | 8 / 0 / 0 | 8 / 0 / 0 |
| Simit | 0 / 16 / 0 | 0 / 8 / 0 | 0 / 24 / 0 | 0 / 8 / 0 |
| Poğaça | 0 / 0 / 16 | 0 / 0 / 8 | 0 / 0 / 8 | 0 / 0 / 24 |
| Somun + simit | 12 / 12 / 0 | 18 / 6 / 0 | 6 / 18 / 0 | 8 / 8 / 0 |
| Somun + poğaça | 12 / 0 / 12 | 18 / 0 / 6 | 8 / 0 / 8 | 6 / 0 / 18 |
| Simit + poğaça | 0 / 12 / 12 | 0 / 8 / 8 | 0 / 18 / 6 | 0 / 6 / 18 |
| Üç ürün (büyük raf) | 8 / 8 / 8 | 14 / 5 / 5 | 5 / 14 / 5 | 5 / 5 / 14 |

Dengeli ikilide ürünler dönüşümlü gelir. Dengeli üçlüde sıra somun, simit, poğaça şeklinde tekrarlar. Diğer dağılımlarda daha az istenen ürünler vardiyaya yayılır. Açılış için rafta seçili ürünlerden bir adet yeterlidir. Vardiyada rafı doldurmanız gerekebilir. Altı yer açılana kadar pişmiş tepsiyi fırında, sonraki hazır hamuru tezgahta bekletebilirsiniz.

### Açılış ödemesi ve tahmin

Kasa önce tüm açılış koşullarını ve toplam nakdi kontrol eder. Menüye uygun stok yoksa, poğaça menüdeyken kabul edilmiş kafe işi bekliyorsa veya para yetmiyorsa hiçbir kalem alınmaz. Örneğin kasiyerli yoğun günde 29 yetmez. Diğer koşullar sağlanmışsa 30 ile açabilirsiniz. **Tanıtım gideri 12**, başarılı açılışta bir kez alınır. Erken kapanışta iade edilmez, borç oluşturmaz. Raporda ayrı bir faaliyet gideridir. Kayıt yüklemek veya raporu tekrar açmak yeni ödeme yaratmaz.

**Hepsi satılırsa kâr** hesabında normal sipariş gelirinden satılacak ürün maliyeti, 12 işletme gideri, varsa 18 kasiyer ve 12 tanıtım düşülür. Zarar beklenen bir menüyü yine de seçebilirsiniz. Dengeli yoğun günde 12 somun ve 12 poğaça için kasiyerle tahmin 216 − 96 − 12 − 18 − 12 = **78** olur. Kafe siparişi tahminin dışındadır. Teslimatın 66 − 30 = **36** katkısıyla toplam faaliyet kârı **114** olur.

## Kasiyer

Toplam **60 normal ürün satışında** kasiyer kalıcı olarak açılır. Manuel ve kasiyerli satışlar aynı sayaçlara işlenir. İşçilik siparişi ve raf taşıma sayılmaz. Büyük raf satın almak gerekmez. Talep ve kasiyer ilk açıldıklarında kısa birer yönlendirme görünür. 60. satış günü kapatırsa haber kapanış raporunda yer alır.

1. Her gün manuel servisle başlar. Hazırlıkta **Kasa** kartından **Kasiyer çalışsın** seçilebilir. O hazırlık içinde kayıt yüklendiğinde seçim korunur.
2. Seçim ücretsizdir. **Dükkânı aç** işlemi rafta menüye uygun ürün ve kasada yeterli para olup olmadığını yeniden kontrol eder. Kasiyer seçiliyse yalnız açılışta 18 alınır. Nakit yetmezse manuel servise dönülebilir. Erken kapanışta iade veya sonraki güne borç yoktur.
3. Kasiyer öndeki müşterinin istediği ürün raftaysa 2 aktif saniyede satış yapar. Ürün yoksa kasada eksik ürün görünür. Arkadaki müşterilere geçmez. Servis alanın sabrı durur, diğerlerinin süresi işler. Satış tamamlanana kadar ürün rafta yer kaplar.
4. Kasiyer çalışırken kasa kartı sipariş ve görev durumunu gösterir. Fırıncı üretime ve stoklamaya devam edebilir. Kapanışta yarım servis iptal edilir, ürün rafta kalır. Kapanış raporunda ücret ayrı satırdadır. **Maliyet ve kâr** ayrıntılarında faaliyet kârı görülebilir.

## Mahalle Siparişleri ve defter

İkinci günden itibaren **Duraklat → Mağaza** veya **Gün sonu raporu → Mağaza** üzerinden dört bölümü inceleyin. Fiyatlar cihazdaki mağazadan gelir. Windows’ta ücretsiz görevler, defter ve temel oyun çalışır. Satın alma ve reklam hizmetleri desteklenmediğinde ücretli bir işlem gösterilmez.

- **Kasa → Mahalle Siparişleri** ilk uygun hazırlıkta 90 normal satış ve kafe erişimiyle açılır. Tek bir dış iş seçin. Kabul, teslim, iptal veya süre sonundan sonra aynı gün kafe ile mahalle arasında geçiş yapılamaz.
- Ücretsiz İlk Komşu için açmadan önce 6 somun teslim edin. Kahvaltı Sepeti için en az 6 normal satıştan sonra 3 somun ve 3 simidi birlikte verin. İki Durak’ta 6 satıştan sonra 3 somun, 12 satıştan sonra 3 simit teslim edin. Bu üç iş tekrar oynanabilir.
- **Okul**, **Atölye** ve **Buluşma** dörder işten oluşur. Her bölüm kendi içinde sırayla ilerler. Atölye ve Buluşma normal poğaça satışı ister. Buluşma için büyük raf ve üç ürünlü menü, son iki işte ayrıca Yoğun gün gerekir. Satın alma bu koşulları değiştirmez. [Adetler, satış eşikleri ve görev tanımları](scripts/neighborhood.gd) kartlarda iki dilde gösterilir.
- **Satış rafı → Üretim planı** kalan tüm aşamaları sayar ve sıradaki aşamayı gösterir. Teslimatı kasadan yapın. Normal satış eşiğini geçtikten sonra vardiya bitene kadar teslim edebilirsiniz. Hazırlık teslimatları açılıştan önce yapılır. Eksik ürün varsa ödeme ve kısmi teslim yapılmaz. İptal veya süre sonu daha önceki teslimatların ödemesini geri almaz.
- Bir bölüm finalinde dış teslimatlara ek olarak tüm normal müşterileri karşılayın. Kapanışta alınan okul zili, atölye kupası veya şenlik fenerini hazırlıkta **Duraklat → Hatıralar** ile kasanın yanına yerleştirin. Ustalık rozeti duvarda kalır.
- **Ustalık sonrası → Duraklat → Mahalle Defteri** ücretsizdir. Hazırlıkta bir hedef seçin. Ücretsiz teslimat, İki Durak, iki farklı günün favorisini satma, dengeli üç ürün, vardiyada ikmal ve 24 satış hedefleri için koşullar ve ilerleme kartta görünür. Başarılar tek seferlik damga verir. Önceki günler için tahmin yapılmaz.

### Mağaza, reklam ve ödeme

| Kalıcı hak | Apple ürün kimliği ve kayıt numarası | Play için önerilen kimlik | ABD baz fiyatı |
|---|---|---|---|
| Banner Reklamlarını Kaldır | `com.firinsimulator.bakery.remove_banners` · 6851885257 | `remove_banners` | 1,99 USD |
| Mahalle Siparişleri | `com.firinsimulator.bakery.neighborhood_orders` · 6851900716 | `neighborhood_orders` | 3,99 USD |

Uygulama ücretsizdir. Mahalle paketi 12 görev ve kazanılabilir üç hatıra içerir. Banner kaldırma ayrı bir üründür. Adaçayı ve Mavi Çini hâlâ 240 oyun parasıdır. **Satın alımları geri yükle** aynı platformun mağaza hesabına aittir. Oyun kaydı yereldir. İade yeni ücretli işlerin kabulünü kapatır, geçmiş, stok ve devam eden teslimatlar korunur.

Bannerlar sadece ikinci günden itibaren mağaza ve raporda ayrılan alana yüklenir. Ödüllü reklam oyuncunun seçimiyle başlar ve banner kaldırıldıktan sonra da isteğe bağlı kalır. Gerekli olduğunda UMP gizlilik tercihleri mağazadan açılır. Hizmet kullanılamazsa oyuna dönebilirsiniz.

İkinci günden itibaren normal satışla kapanan her uygun oyun günü, bekleyen başka teklif yoksa satış adedi kadar, en fazla **24** para teklif eder. Kaynak gün ve tutar kalıcıdır. Yeni kapanışlar teklifi değiştirmez. Ödeme yalnızca ilgili denemenin SDK kazanım olayıyla yapılır. Kapanış nakdi ve kâr sabit kalır. Sonraki gün alınırsa kaynağıyla birlikte maliyet ve kâr kartında ayrı nakit hareketi görünür. Reklam geliri, mahalle teslimatı ve mağaza hakları normal satış sayacını artırmaz. Mahalle geliri ve ürün maliyeti faaliyet kârına girer.

[Android derlemesi ve lisanslar](docs/android.md) Godot 4.7.2 eklentisiyle Play Billing 9.2.1, Google Mobile Ads Legacy 25.6.0 ve UMP 4.0.0 kullanır. [iOS kaynağı ve macOS iş akışı](docs/ios.md) StoreKit 2, Google Mobile Ads 13.13.0 ve UMP 3.1.0 ile derlendi. Apple pazarlama sürümü 1.0.0, en düşük cihaz sürümü iOS 15. İmzasız arşiv Xcode 26.3 ve iOS 26.2 SDK ile üretildi.

[TR destek](https://ilker-akbal.github.io/firin/tr/support/) · [TR gizlilik](https://ilker-akbal.github.io/firin/tr/privacy/) · [EN support](https://ilker-akbal.github.io/firin/en/support/) · [EN privacy](https://ilker-akbal.github.io/firin/en/privacy/)

## Komşu kafeden sipariş

Erişim, manuel ve kasiyerli **normal satışlar 90’a ulaşınca** kalıcı açılır. İşçilik siparişleri ve kafeye satılan ürünler bu sayaca girmez. Büyük raf veya kasiyer kullanımı gerekmez. Vardiya sırasında eşiği geçtiyseniz ilk teklif sonraki hazırlıkta görünür.

1. Hazırlıkta **Kasa → Toplu sipariş** kartını açın. Komşu kafe, o gün kapanışa kadar teslim edilecek 6 poğaça için toplam 66 öder. Kabul ücretsizdir. Kartı kapatırsanız teklif hazırlık boyunca kalır. İsterseniz kabul etmeden dükkânı açabilirsiniz.
2. **Depo → Poğaça** üzerinden eksik malzemeleri alın. Kendi stoklarınızı kullanırsınız. Bir tepside birer pay un, maya ve tereyağı tüketilir. Pay fiyatları sırasıyla 15, 3 ve 12'dir. Tepsi 30, tek poğaça 5 maliyetlidir. Müşteri malzemeleri sadece kurtarma işinde kullanılır.
3. **Hamur tezgâhı → Poğaça** ile 6 adet hazırlayın. Hazırlık 22 aktif saniyedir. Pişirme standart fırında 36, geliştirilmiş fırında 30 aktif saniye sürer. Tepsiyi satış rafına alın. Normal satış erişimi açılana kadar yalnızca kabul edilmiş bir kafe işi için bir tepsi üretebilirsiniz. Rafta, tezgâhta veya fırında altı poğaça varken bu dönemde ikinci parti başlatılamaz.
4. **Kasa → Toplu sipariş → 6 poğaçayı teslim et** ile hazırlıkta veya açık vardiyada teslim edin. 6 poğaça raftan çıkar, tek seferde 66 gelir ve 30 satılan ürün maliyeti yazılır. Açılış, hazırlıktaki teslimi sıfırlamaz. Kasiyerin servisi kart açıkken durur, ardından aynı müşteriyle kalan süreden devam eder.
5. **Siparişten vazgeç** seçeneği onay ister. Teslim veya iptal sonrasında o gün başka teklif gelmez. Normal satışlar bittiğinde kabul edilmiş sipariş bekliyorsa dükkân açık kalır. Teslimle veya vazgeçmeyle gün kapanabilir. 240 aktif saniyede bekleyen sipariş ödeme veya ceza olmadan sona erer. Tezgâh, fırın, raf ve alınmış malzemeler korunur. Ertesi günün teklifini kabul ederek kalan poğaçaları kullanabilirsiniz.

**Açılış kuralı** — Poğaça menüdeyse ve kabul edilmiş kafe siparişi bekliyorsa dükkân açılamaz. **Kasa → Toplu sipariş** üzerinden hazırlıkta teslim edin ya da siparişten vazgeçin. Bir diğer seçenek **Günün menüsü** kartından poğaçayı çıkarmak ve kafe işini vardiyada sürdürmektir. Açılış engellendiğinde ücret alınmaz, müşteri planı kesinleşmez ve stok değişmez. Kabul edilmemiş, teslim edilmiş veya iptal edilmiş teklif açılışı engellemez. Sipariş kabulü yalnızca hazırlıkta yapılabilir.

Normal satış ve kafe teslimi aynı raftaki poğaçaları kullanır. Kasiyerin veya fırıncının servise ayırdığı ürün rafta görünür ve dış işe verilemez. Sipariş iptal edilirse ürünler rafta kalır ve erişim açıksa normal menüde satılabilir.

**Nakit biterse** kabul edilmiş siparişin 6 poğaçasını dükkânı açmadan teslim ederek 66 alabilirsiniz. İptalden sonra yarım tepsiyi ek malzeme harcamadan pişirip rafa koyabilirsiniz. Normal satış erişiminiz varsa yalnızca poğaça stoğuyla da uygun menüyü seçip açabilirsiniz. Normal üretime para kalmadıysa ve hazır bir toplu teslim yoksa depodaki işçilik siparişi mevcut koşullarla açılır.

## Kayıt geçişi

**1.0.0-rc2 şema 9 kullanır.** Şema 8’den geçerken gün, kasa, üretim, müşteri sırası, görünüm, kafe işi ve ustalık korunur. Kafenin mevcut durumu günlük dış iş hakkını belirler. Eski kapanışlara ödül yazılmaz. Yeni kayıtta görev, aşama, damgalar, hatıralar, defter, teklif, ödenen gün, kapanış nakdi ve reklam hareketleri saklanır. Haklar Apple, Apple sandbox, Play ve Play test ortamları için ayrıdır. Test sağlayıcısı yalnız yalıtılmış otomasyon senaryolarında kullanılır. Yükleme ve gün başlangıcı 1× hızdadır.

Ödül ve tüketim bilgisi aynı doğrulanmış kayıt gövdesindedir. Yarım yazımda son sağlam kayıt yüklenir. Kazanım olayı cihaza ulaşmadan veya kalıcı kayıt tamamlanmadan süreç sonlanırsa önceki teklif bekleyebilir. Yerel yedeğin geri alınması ve mağaza olayının hiç gelmemesi için uçtan uca tek ödeme garantisi verilmez.

1.0.0-rc1, 0.10.0 ile aynı **şema 8** kayıtlarını ve aynı dizini kullanır. Ustalığın kazanıldığı gün (henüz kazanılmadıysa 0) ve kısa tanıtımın gösterilme durumu saklanır. Kart günlük ilerlemeyi satış defterinden okur. Yeni güne geçişte günlük satış, kafe ve plan alanları sıfırlanır. Rozetin ilk kazanıldığı gün korunur. Kayıt 1× hızda açılır.

Şema 1–7 geçişinde oyun kaldığı günden sürer. Şema 6 veya 7’de kayıt hâlâ **kapanış raporundaysa** aynı günün Yoğun gün seçimi, kesinleşmiş 24 kişilik üç ürünlü planı, müşteri gelişleri, ürün başına normal satışları, teslim edilmiş 6 poğaçalık kafe siparişi ve kapanış muhasebesi birbiriyle tutarlıysa rozet rapordaki gün numarasıyla sessizce tanınır. Açık vardiya kendi kapanışında değerlendirilir. Yeni hazırlık başlamışsa önceki günün planı artık kayıtta yoktur. Toplam satıştan veya stoktan geçmiş başarı çıkarılmaz.

Şema 7’den itibaren sahip olunan görünüm kimlikleri, kullanılan görünüm ve bir defalık görünüm bildiriminin durumu tutulur. Önizleme kaydedilmez. Önizleme sırasında uygulama kapanırsa son kalıcı seçim 1× hızda yüklenir.

Şema 1–6 kayıtları ücretsiz Günışığı ile açılır. Geçişte ücret alınmaz veya yatırım eklenmez. 0.8.0 kaydında Yoğun gün erişimi açıksa hazırlıkta menü hemen kullanılabilir. Açık vardiya yüklenirse bildirim sonraki hazırlığa kalır. Seçili kimlik geçersizse veya oyuncu o görünüme sahip değilse Günışığı kullanılır. Tanınan diğer sahiplikler korunur. Eski sürümlerdeki yedekten kurtarma ve oyun verisi doğrulama kuralları sürer.

Üretim planı ayrı bir alan olarak saklanmaz. Her açılışta mevcut sipariş, stok ve işlerden hesaplanır. 0.6.0 kaydındaki mevcut gün, hazırlıkta bile olsa, **Normal gün** olarak sürer. Tanıtım gideri sıfırdır. Satış geçmişi ve yatırımlar korunur. Eşik önceden geçildiyse Yoğun gün sonraki hazırlıkta açılır.

Şema 6 ile gelen Yoğun gün alanları erişimi, kısa bildirimin gösterilip gösterilmediğini, hazırlık seçimini, açılan günün modunu, kesinleşen sipariş sırasını ve geliş aralığını saklar. Günlük tanıtım tutarı hem ödeme kaydı hem faaliyet gideridir. Açık yoğun vardiya yüklenince aynı müşteri sırası, kalan süreler ve ödenen ücretlerle **1×** hızda devam eder.

0.4.1 ve önceki sürümlerin kayıtlarında poğaça için şema 5 ile gelen alanlar da tamamlanır. Eski kayıtta gün hazırlık aşamasında olsa bile aynı menü ve talep kurallarıyla tamamlanır. Normal poğaça sayacı sıfırdan başlar. Eski kafe teslimleri normal satışa dönüştürülmez. Önceki somun ve simit satışları 150’ye ulaşmışsa sonraki hazırlıkta erişim açılır. Poğaça kendiliğinden menüye eklenmez. Yeni kayıt erişimi, tanıtımın gösterilip gösterilmediğini, ürün başına normal satışları, profili, menüyü ve kesinleşen sipariş sırasını saklar.

Gün, para, tarifler, raf, stok, tezgâh ve fırın işleri, profil, müşteri planı ve kuyruk, kasiyer seçimi ve ücreti, devam eden servis, toplu sipariş ve ayarlar korunur. Devam eden standart pişirme kendi kalan süresiyle sürer. Yeni kayıtta fırın sahipliği ve açılış bildirimi saklanır. Yükleme fırının görünümünü geri getirir, pişirmeyi yeniden başlatmaz. Uygulama kapalıyken üretim ilerlemez.

## 1.0.0-rc2 doğrulaması

[Yayın kontrol notu](docs/release-rc2.md) Apple taslağını, konsol engellerini ve TestFlight adımlarını özetler. Aşağıdaki yerel bağlantılar `artifacts` dizinindeki kanıtları açar. Bu dizin sürüm kontrolüne ve oyun paketlerine dahil edilmez.

Önceki ölçümlerde 611 simülasyon kontrolü `385133c` kaynaklarına, 754 mağaza, 123 kısa yolculuk ve 20 kayıt kontrolü `b51d0d2` içinde kaydedilen RC2 oyun ve test koduna aittir. `ecf5b51` yalnız belgeleri değiştirdi. Bu iOS çalışmasında Windows ve Android serileri tekrarlanmadı.

| Kontrol | Sonuç ve kapsam |
|---|---|
| [Simülasyon](artifacts/logic-rc2.log) | 611/611. Normal komutlarla 300 nakitli hazırlığa ulaşıldı. 15 görev, 3 hatıra, 6 ücretsiz defter hedefi, tek dış iş, aşamalar, rezervasyon, süre sonu, yükleme ve şema 8 geçişi. Katalog değişmedi. Ulaşılabilirlik büyük raf, geliştirilmiş fırın ve kasiyerle doğrulandı. |
| [Mağaza ve kartlar](artifacts/commerce-rc2.log) | 754/754. Test sağlayıcısıyla iki ürün, iptal, bekleme, geri çekme, bozuk bağlantı, geç ve yinelenen olaylar, dar/geniş TR/EN düzenleri, banner alanı ve bağımsız duraklatmalar. |
| [Kısa yolculuk](artifacts/journey-rc2.log) | 123/123. [40,25 sn oyun kaydı](artifacts/Firin-1.0.0-rc2-oynanis.mp4) gerçek Godot görüntüsüdür. Ayrı kayıtta hızlandırılmış oyun, test mağazası ve reklam olayları kullanıldı. F1, paket, S1, kapanış, ödül, banner kaldırma, yeniden başlatma ve geri yükleme tamamlandı. Test fiyatları yalnız bu koşuda kullanıldı. |
| [Kayıt kesintisi](artifacts/recovery-rc2.log) | 20/20. Ayrı süreçlerde önceki ve yeni kayıt, başarısız yazma, geçici dosya, bozuk içerik ve yedek denendi. Teklif ve nakit aynı kuşaktan okundu. |
| [Windows](artifacts/windows-rc2.log) | EXE iki kez açıldı. RC1 gün 16 kaydı ayrı dizinde şema 9’a geçti. Yarım poğaça hazırlığı, Mavi Çini, rozet ve stok korundu. [Paket içerikleri ve SHA-256](artifacts/packages-rc2.log) denetlendi. |
| [iPhone](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51836219802) ve [iPad](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51833511368) | iOS 26.2 simülatörlerinde ayrı ayrı 68/68. Hesapsız ilk gün, TR/EN, güvenli alanlar, StoreKit fiyatları, UMP yanıtı, arka plandan dönüş, F1 ve kayıt denetlendi. S1 erişimi, bekleyen işlem, geri yüklenen haklar ve ödül test sağlayıcısıyla sınandı. [Ayrıntılar](docs/ios.md) |
| [Android](artifacts/android-rc2.log) | Aynı imzalı RC1 üzerine güncelleme, sıfır baytlık test dosyasından yedeğe dönüş, UMP, 2268×162 uyarlanabilir Google demo banner, ödüllü test reklamı, erken kapatma ve 2× arka plan senaryosu denendi. İlk RC2 derlemelerinde görülen kart yenileme hataları düzeltildi. Son APK’da kazanım sonrası tam ekran kapanmadan süreç durduruldu. Yeniden açılışta 390 kasa, 366 kapanış ve tüketilmiş teklif korundu. Play Billing çağrıları yapıldı. Gerçek ürün ve lisans testi bekliyor. |
| [Performans](artifacts/performance-rc2.log) | Pixel 8 API 36 x86-64 emülatörü, 2400×1080, son debug APK, aynı 15. gün 1× üç ürünlü Yoğun vardiya. 100 sunum sonrası [2.142 kare aralığı](artifacts/frames-rc2.csv), 36,008 sn, 59,49 FPS. RC1’de 58,96 FPS. p95 20,67’den 23,76 ms’ye yükseldi. p99 31,94’ten 29,29 ms’ye, 33,33 ms üzeri kare sayısı 15’ten 10’a indi. Tek örnekte p95 daha kötü, ortalama ve p99 daha iyi. |

Normal üç ürün + kafe kontrolünde 228 gelir, 102 ürün maliyeti, 12 işletme ve 18 kasiyer gideriyle 96 kâr ve **300 → 396** kasa doğrulandı. Yoğun örnekte 282 gelir, 126 ürün maliyeti, 174 malzeme alımı, 12 işletme, 18 kasiyer ve 12 tanıtım gideriyle **114 kâr**, **300 → 366** kasa ve 4+4+4 devir doğrulandı. Sonraki +24 ile [güncel kasa 390](artifacts/screens/rc2-366-390.png) oldu. RC1’in farklı başlangıçlı 528 kapanışı ayrı bir yolculuktur.

[Windows mağazası](artifacts/screens/rc2-store-windows.png) · [Ücretsiz](artifacts/screens/rc2-catalog-F.png) · [Okul](artifacts/screens/rc2-catalog-S.png) · [Atölye](artifacts/screens/rc2-catalog-W.png) · [Buluşma](artifacts/screens/rc2-catalog-G.png) · [Aşamalı plan](artifacts/screens/rc2-plan-order.png) · [Maliyetler](artifacts/screens/rc2-costs.png) · [Hatıralar](artifacts/screens/rc2-memories.png) · [Zil](artifacts/screens/rc2-keepsake-S.png) · [Kupa](artifacts/screens/rc2-keepsake-W.png) · [Fener](artifacts/screens/rc2-keepsake-G.png) · [Defter](artifacts/screens/rc2-journal.png)

[iPhone açılışı](artifacts/ios/51836219802/ios-simulator-iphone-51836219802-1/iphone-launch.png) · [iPhone kontrolleri](artifacts/ios/51836219802/ios-simulator-iphone-51836219802-1/iphone-ios-checks.txt) · [iPad kontrolleri](artifacts/ios/51833511368/ios-simulator-ipad-51833511368-1/ipad-ios-checks.txt) · [iPad demo bannerı](artifacts/ios/51831055461/ios-simulator-ipad-51831055461-1/ipad-ios-native-en-store.png) · [StoreKit satın alma iptali](artifacts/ios/51835310772/ios-simulator-cancel-51835310772-1/cancel-ios-after-buy.png) · [StoreKit geri yükleme iptali](artifacts/ios/51846585886/ios-simulator-restore-51846585886-1/restore-ios-checks.txt)

[Android banner](artifacts/screens/rc2-android-banner.png) · [Reklamsız oyun alanı](artifacts/screens/rc2-android-no-banner.png) · [Ödül](artifacts/screens/rc2-android-reward.png) · [Google test reklamı](artifacts/screens/rc2-android-google-test.png) · [Android geri yükleme denemesi](artifacts/screens/rc2-android-restore.png) · [Test sağlayıcısıyla geri yükleme](artifacts/screens/rc2-restore-mock.png)

Gerçek oyuncu kaydı ve yedeğinin içerik özetleri değişmedi. Fiziksel ARM64 cihaz, insan oyuncu ve başarılı Play satın alma testi yapılmadı. [İmzalı IPA](https://github.com/ilker-Akbal/FIRIN_SIMULATOR/actions/runs/51850384529) Apple’a yüklendi. [Kişisel test erişimi](artifacts/ios/rc2-apple-status.txt) açıldı. Fiziksel kurulum, başarılı sandbox satın alması ve gerçek reklam birimlerinin test trafiği ayrıca doğrulanmalı.

## 1.0.0-rc1 durumu

- [Tek otomatik yolculuk](artifacts/journey-rc1.log) temiz bir test kaydında, normal oyun komutları ve kontrollü saat adımlarıyla 132/132 kontrolden geçti. [İlk satıştan](artifacts/screens/rc1-first-sale.png) sonra simit, büyük raf, kasiyer, kafe, fırın geliştirmesi, normal poğaça ve Yoğun gün aynı kayıtta açılıp kullanıldı. Mavi Çini satın alındı. 15. gün 2× hızda alınan kayıt 1× hızda, 16,5 sn pişirme ve 1,75 sn kasiyer servisiyle açıldı. [Üretim planı](artifacts/screens/rc1-progress.png) ek tepsi ihtiyacını doğru gösterdi. [Kapanışta](artifacts/screens/rc1-mastery.png) 24 normal satış ve 6 kafe poğaçasıyla ustalık kazanıldı. 16. güne 204 normal satış, 528 nakit, 12 ürün, rozet ve aynı ekipmanla geçildi.
- [Türkçe ve İngilizce kart kontrolleri](artifacts/cards-rc1.log) ayrı örneklerle yapıldı. Raf geliştirmesinden geri dönüş, kart açıkken duran işlem ve servis mesajları, son müşteriden sonraki yönlendirme, sıfır tutarlı alışveriş etiketi, dil değişiminde kalan bildirim ve İngilizce tekil satış sayısı düzeltildi. 1024×768 görünümde [menü](artifacts/screens/rc1-menu-tr.png), [kasa](artifacts/screens/rc1-counter-en.png) ve kafe kartları büyük dokunma düğmeleriyle kontrol edildi.
- [Windows release](artifacts/windows-rc1.log) yolculuğun 16. gün kaydının ayrı kopyasıyla iki kez açıldı. Poğaça hazırlığı 20,11 → 18,52 → 17,05 sn olarak sürdü. Rozet, ücretli görünüm ve yedek korundu. [İki paketin içeriği ve dosya özetleri](artifacts/packages-rc1.log) doğrulandı. Testler, kayıtlar ve kanıtlar paketlerin dışında.
- [Android debug APK](artifacts/android-rc1.log) iki ayrı Pixel 8 API 36 emülatöründe sınandı. Temiz kurulum 1. günde açıldı. 0.10.0 üzerine güncellemede paket kimliği, imza, şema 8, [Mavi Çini, ustalık ve yarım pişirme](artifacts/screens/rc1-android.png) korundu. Arka planda pişirme ve servis durdu. Dönüşte kasiyer aynı satışı tek kez tamamladı. 2× hız oturumda korundu, yeniden açılışta 1× oldu. Önceki açılış kesintisi tekrarlanmadı.
- [Performans ölçümü](artifacts/performance-rc1.log) yalnızca Android debug paketinde, 2400×1080 Pixel 8 emülatöründe yapıldı. Yolculuğun 15. günündeki üç ürünlü Yoğun vardiyada kasiyer ve fırın çalışırken 1× hızda **36,007 sn, ortalama 58,96 FPS, p95 kare aralığı 20,67 ms** ölçüldü. İlk denemenin 23,6 sn kullanılabilir verisi dışarıda bırakıldı. Sonuç, ısınma sonrası SurfaceFlinger’ın [2.123 kare aralığına](artifacts/frames-rc1.csv) dayanıyor.

Gerçek oyuncu kaydı ve yedeği değişmedi. Fiziksel cihaz ve insan oyuncu testi yapılmadı. Windows ve editör için performans ölçülmedi. Önceki sürümlerin bütün testleri yeniden çalıştırılmadı.

## 0.10.0 doğrulaması

[Hazırlıkta hedef](artifacts/screens/0100-prep.png) · [Açık vardiyada ilerleme](artifacts/screens/0100-open.png) · [Başarılı kapanış](artifacts/screens/0100-report.png) · [Kazanılan rozet](artifacts/screens/0100-complete.png) · [Dar Türkçe](artifacts/screens/0100-narrow-tr.png) · [Dar İngilizce](artifacts/screens/0100-narrow-en.png)

**Kontrollü referans günü** ayrı bir 12. gün kaydıyla, 300 nakit, boş depo, boş büyük raf ve geliştirilmiş fırınla başladı. Dengeli Yoğun günde malzeme alımı, hazırlama, pişirme, taşıma, teslimat ve kasiyer satışı normal oyun komutlarıyla yürütüldü. Simülasyon saati kontrollü adımlarla ilerletildi. Son satış vardiyayı 209 aktif oyun saniyesinde kapattı ve Usta Fırıncı rozeti kazanıldı.

| Ölçüm | Sonuç |
|---|---|
| Üretim | 12 somun, 12 simit, 18 poğaça |
| Normal satış ve kafe | 8 somun, 8 simit, 8 poğaça ve ayrıca kafeye 6 poğaça |
| Normal ilerleme | 180 → 204 (+24) |
| Gelir | 216 normal + 66 kafe = 282 |
| Malzeme alımı / satılan ürün maliyeti | 174 / 126 |
| İşletme / kasiyer / tanıtım / yeni yatırım | 12 / 18 / 12 / 0 |
| Faaliyet kârı / kapanış nakdi | 114 / 366 |
| Yeni güne devreden raf | 4 somun, 4 simit, 4 poğaça |

- [Kapanış ve kayıt kontrolleri](artifacts/logic-0100.log) dört geçerli dağılımda geçti. Manuel ve kasiyerli servis, 1× ve 2×, standart fırın ve devreden stok örnekleri denendi. 23 veya 18 normal satışla kafeye 6 poğaça teslimi, kafe teslimi olmadan 24 satış, iki ürünlü Yoğun gün ve Normal gün rozet kazandırmadı. Yinelenen kapanışın ikinci kez gider düşmesini ve rozet vermesini önleyen kontrol sınandı. Sonraki düşük satışlı günde rozet korundu.
- Şema 1–5 örneklerinde oyun açık günden sürdü. Şema 6 ve 7’de kanıtlı kapanışlar sessizce tanındı. Çelişkili rapor ve tek başına yüksek toplam satış rozet kazandırmadı. Eski açık vardiyada son satışla ustalık kazanıldı. Şema 7’den geçerken Adaçayı, yatırım, stok, kuyruk, hazırlık, pişirme, kafe ve devam eden kasiyer servisi korundu. Şema 8’de bozuk ana dosyadan sonra sağlam yedek yüklendi.
- [Görüntülü kontroller](artifacts/flow-0100.log) 303/303 geçti. Hazırlık, açık vardiya ve kapanış kartı, bildirim sırası, iptal, kafe açılış kuralı, raporu tekrar açma ve ertesi güne geçiş sınandı. Kartlar arası geçişte aktif süre ilerlemedi. Manuel ve arka plan duraklatmaları korundu, oyun 2× hızla sürdü. 1024×768 pencerede iki dilde 108 mantıksal piksel yüksekliğindeki düğmeler, kapanış özeti ve ayrıntılar kontrol edildi.
- Kazanılmış rozet aynı kamera, ekipman ve stokla [Günışığı](artifacts/screens/0100-sunshine.png), [Adaçayı](artifacts/screens/0100-sage.png) ve [Mavi Çini](artifacts/screens/0100-blue_tile.png) görünümlerinde incelendi. Görsel karşılaştırma için test kaydında üç görünümün sahipliği tanımlandı. Rozet normal kapanışla kazanıldı.
- [Windows](artifacts/windows-0100.log) release paketi ayrı uygulama dizininde 0.9.0 test kaydıyla 100 kare çalıştı ve hatasız kapandı. Şema 7’den 8’e geçerken eski alanlar, ayarlar ve yedek korundu. [Paket denetimi](artifacts/packages-0100.log) her iki paketin içinde oyun sürümünü 0.10.0 olarak doğruladı. Testler, kayıtlar ve görsel kanıtlar paketlere girmedi. Windows dosya özelliklerinde motor sürümü 4.7.2 görünür.
- [Android güncellemesi](artifacts/android-0100.log) ayrı Pixel 8 API 36 x86-64 emülatöründe sınandı. Emülatör başlarken 0.9.0 ilk denemede oyun ekranına ulaşmadan kapandı. Açılış tekrarlandı ve eski kayıt doğrulandı. 0.9.0 üzerine 0.10.0 aynı paket kimliği ve imzayla kuruldu. versionCode 11’den 12’ye çıktı. Kurulum sırasında kayıt dosyasının özeti değişmedi. Mavi Çini seçimi, 60 nakit ve 400 yatırım korundu. 1× hızda poğaça hazırlığının kalan süresi 10,999 saniyeden 9,038 saniyeye indi.
- Android’de ayrı bir 22. gün test kaydı 23 normal satış ve 6 kafe poğaçasıyla açıldı. Son müşteri geldi, kasiyer satışı tamamladı ve gün erken kapandı. [Yeniden başlatma sonrasında](artifacts/screens/0100-android.png) Usta Fırıncı rozeti, kazanılan gün, 24/24 normal satış ve 6/6 kafe teslimi korundu. Kapanış bildirimi tekrarlanmadı. Şema 8 kayıt alanları aynı kaldı.

Testlerde ayrı kayıtlar ve otomatik girdiler kullanıldı. Gerçek oyuncu kaydı ile yedeğinin SHA-256 değerleri değişmedi. Fiziksel cihazda veya insan oyuncuyla kullanılabilirlik testi yapılmadı.

## 0.9.0 doğrulaması

### Aynı kamera ve stokla görünüm karşılaştırması

Her satır aynı hazırlık durumunu gösterir. Gün 12, kasa 300, rafta 6 somun, 3 simit ve 3 poğaça, tezgahta poğaça hamuru ve fırında pişmiş somun bulunur. Görüntüler Godot oyun penceresinden alındı.

| Ekipman | Günışığı | Adaçayı | Mavi Çini |
|---|---|---|---|
| Geliştirilmiş fırın ve büyük raf | [Günışığı](artifacts/screens/090-sunshine.png) | [Adaçayı](artifacts/screens/090-sage.png) | [Mavi Çini](artifacts/screens/090-blue_tile.png) |
| Standart fırın ve raf | [Günışığı](artifacts/screens/090-standard-sunshine.png) | [Adaçayı](artifacts/screens/090-standard-sage.png) | [Mavi Çini](artifacts/screens/090-standard-blue_tile.png) |

[Satın alma ve kalan kasa](artifacts/screens/090-purchase.png) · [Dar Türkçe](artifacts/screens/090-narrow-tr.png) · [Dar İngilizce](artifacts/screens/090-narrow-en.png)

### Hedefli kontroller

- [Satın alma ve kayıt](artifacts/logic-090.log) · 239 nakitte işlem reddedildi. Tam 240 ile kasa sıfıra indi. Yinelenen komut yeniden ücret almadı. İkinci görünüm bağımsız satın alındı. Ücretsiz geçişler, açık vardiya engeli, 400 ve 880 yatırım toplamları, değişmeyen faaliyet kârı ve yeni günde yatırımın sıfırlanması doğrulandı. Şema 1–6 örnekleri yüklendi. Şema 6’daki 29,25 saniyelik kalan pişirme ve 1,25 saniyelik kasiyer servisi korundu. Şema 7’de geçersiz veya sahip olunmayan seçimler Günışığı’na döndü. Geçerli sahiplikler ve yedekten geri yükleme kontrol edildi.
- [Önizleme ve etkileşim](artifacts/flow-090.log) · İlk gün, eski açık vardiya, sonraki hazırlığın bildirimi, satın almadan geri dönme ve satın aldıktan sonra başka renk deneme sınandı. Önizleme sırasında kayıt alınıp ayrı bir simülasyonda açıldı. Kalıcı seçim değişmedi. Kartlar arasında geçen aktif süre sıfırdı. Manuel ve arka plan duraklatmaları bağımsız kaldı. Oyuna dönüldüğünde aynı üretim 2× hızla sürdü. 1024×768 pencerede iki dilde 108 mantıksal piksel yüksekliğindeki düğmeler ve metinler panele sığdı.
- [Görsel karşılaştırma](artifacts/visual-090.log) · Fırın, fırıncı, kasa, hamur ve pişmiş ürünlerden örneklenen alanlar iki ekipman düzeninde de üç görünüm arasında aynı kaldı. Günışığı ile [dekor yüzeyleri ayrılmadan önceki görüntü](artifacts/screens/090-baseline.png) karşılaştırıldığında 921.600 pikselin 17’sinde kanal başına en fazla 1/255 fark ölçüldü.
- [Windows](artifacts/windows-090.log) · Release EXE ayrı dizindeki 0.8.0 test kaydıyla 100 kare çalışıp hatasız kapandı. Eski alanlar, ayarlar ve yedek korundu. [Paket denetimi](artifacts/packages-090.log) EXE ve APK içinde oyun sürümünü 0.9.0 olarak doğruladı. Testler, kayıtlar, ekran görüntüleri ve geçici video kareleri paketlere alınmadı. Windows dosya özellikleri motor sürümü 4.7.2’yi gösterir.
- [Android](artifacts/android-090.log) · Ayrı Pixel 8 API 36 x86-64 emülatöründe 0.8.0 üzerine aynı kimlik ve imzayla güncelleme yapıldı. versionCode 10’dan 11’e çıktı. 2× hızda Mavi Çini önizlemesi açıkken uygulama arka plana alındı. Kayda yalnız Günışığı geçti. Kasa 300, yatırım 160, poğaça hamurunun kalan süresi 16,186 saniyeydi. Uygulamaya dönüp Mavi Çini satın alındığında kasa 60, yatırım 400 oldu ve hamur süresi değişmedi. [Yeniden başlatılan oyunda](artifacts/screens/090-android.png) Mavi Çini seçimi ve sahipliği korundu. Kasa ile yatırım aynı kaldı. Hız 1× oldu ve devam eden hamur işinde 14,474 saniye kaldığı ölçüldü.

Testlerde ayrı kayıtlar ve otomatik girdiler kullanıldı. Gerçek oyuncu kaydı ile yedeğinin SHA-256 değerleri değişmedi. Fiziksel cihaz ve insan oyuncuyla kullanılabilirlik testi yapılmadı. Talep tablolarının tamamı ve tam referans vardiyası tekrar çalıştırılmadı.

## 0.8.0 doğrulaması

- [Üretim planı hesabı](artifacts/logic-080.log) kontrollü oyun adımlarıyla sınandı. Dengeli yoğun günde rafta altışar somun ve poğaça varken ürün başına birer tepsi eksikti. Üçer satıştan sonra her üründen 9 sipariş, rafta 3 ve üretimde 6 kaldı. İki ürün için de ek tepsi ihtiyacı sıfıra indi. Üçlü menüde 8 sipariş ve 6 stok için her üründen birer ek tepsi gerekti.
- Aynı kontrolde 12 normal ve 6 kafe poğaçası için raftaki 6 ürün bir kez sayıldı. Ek ihtiyaç teslimden önce ve sonra 2 tepsi, iptal dalında 1 tepsiydi. Süresi dolan iş, 149 satışta iptalden kalan hamur, kasiyerin ayırdığı ürün, ayrılan müşteriler, kapanış ve ertesi gün de kontrol edildi. Tezgâhtan fırına ve fırından rafa taşıma boyunca aynı tepsi 6 ürün sayıldı. Müşteri malzemesiyle yapılan iş stoktan ayrı tutuldu.
- [Görüntülü arayüz kontrolü](artifacts/flow-080.log) otomatik fare ve geri tuşu girdileriyle yapıldı. İlk gün düğme gizliydi. İkinci gün 1× hızda plandan rafa dönüldü ve tepsi doğrudan yerleştirildi. 2× vardiyada planı açıp geri dönmek ve yeniden görüntülemek, saati ve simülasyon durumunu değiştirmedi. Kart kapanınca manuel ve arka plan duraklatmaları korundu. Son neden kalkınca 2× sürdü. Standart raftaki 2/2 bilgisi, müşteri bekleme metni ve Türkçe ile İngilizce dar kartlar kontrol edildi. Üç ürün ve kafe ayrıntısı 1024×768’de, 108 mantıksal piksel yüksekliğindeki düğmelerle kaydırmadan sığdı.
- [Windows](artifacts/windows-080.log) release paketi ayrı uygulama dizinindeki 0.7.0 test kaydıyla 100 kare çalıştı ve hatasız kapandı. Şema 6, tüm kayıt alanları, ayarlar ve yedek korundu. [Paket denetimi](artifacts/packages-080.log) her iki paketin oyun sürümünü 0.8.0 olarak doğruladı. Windows dosya özelliklerinde Godot motor sürümü 4.7.2 görünür.
- [Android](artifacts/android-080.log) kontrolünde ayrı Pixel 8 API 36 x86-64 emülatörüne 0.7.0 üzerine aynı paket kimliği ve imzayla 0.8.0 yüklendi. Android versionCode 9’dan 10’a çıktı. Kurulum sonunda ADB bağlantısı kesildiği için kurulu APK’nın SHA-256 değeri teslim paketiyle, ilk kurulum zamanı ve kayıt alanları ise önceki durumla karşılaştırıldı. Tümü eşleşti. Güncelleme öncesi ve sonrasında poğaça hamurunun 18,417 saniyesi kalmıştı. 2× hızda plan kartı açıkken arka plana gidip dönüldüğünde kalan süre 15,193 saniyede sabit kaldı. [Uygulama yeniden başlatılınca](artifacts/screens/080-android.png) hız 1× oldu. Plan yeniden açılana kadar hamurun süresi 13,668 saniyeye indi. Her iki planda da altışar somun ve poğaça rafta, altışar ürün üretimdeydi. Kalan 12 somun için ek tepsi gerekmedi. 12 normal ve 6 kafe poğaçası için bir ek tepsi gerekti.

[Satış rafı](artifacts/screens/080-shelf.png) · [Ek tepsi gereken durum](artifacts/screens/080-needed.png) · [Üretimin yettiği durum](artifacts/screens/080-in-production.png) · [Dar Türkçe görünüm](artifacts/screens/080-narrow-tr.png) · [Dar İngilizce görünüm](artifacts/screens/080-narrow-en.png) · [Normal ve kafe siparişleri](artifacts/screens/080-cafe-en.png)

Kontroller ayrı test kayıtlarında yapıldı. Gerçek oyuncu kaydının ve yedeğinin SHA-256 değerleri değişmedi. Fiziksel cihaz veya insan oyuncuyla kullanılabilirlik testi yapılmadı. Simülasyonun satış, üretim ve zaman kuralları değişmedi. Eski talep tablolarının tamamı ve uzun referans vardiyası tekrar çalıştırılmadı.

## 0.7.0 doğrulaması

### Standart rafla tek gerçek zamanlı 2× gün

[Ölçüm günlüğü](artifacts/realtime-070.log) · [13,35 saniyelik raf ikmali videosu](artifacts/Firin-0.7.0-ikmal.mp4)

**Planlama beklentisi.** İlk müşteri açılışta gelir. Kesintisiz servisle 6. ve 12. satışlar yaklaşık 47 ve 101 oyun saniyesinde yer açar. 24. satış için 23 × 9 + 2 = 209 oyun saniyesi, kesintisiz 2× için yaklaşık 104,5 gerçek saniye beklenir.

**Ölçüm.** Oyunun penceresine otomatik fare girdileri gönderildi. Ayrı hazırlık kaydında nakit 300, normal satış sayacı 180, depo, raf, tezgâh ve fırın boştu. Geliştirilmiş fırın önceden alınmıştı. Dengeli yoğun günde kasiyer ve kabul edilmiş kafe işiyle başlandı. Önce 6 poğaça kafeye teslim edildi. Ardından 6 somun ve 6 poğaçayla standart raf 12/12 doldu. Açılışta tezgâh ve fırın boştu. Kasa 288’den 258’e indi. Tüm tepsiler oyun içindeki malzeme alımı, hazırlık, pişirme ve taşıma işlemlerinden geçti.

| Aşama | Aktif oyun süresi | Geçen gerçek süre | Kartlarda geçen gerçek süre | Kartlar çıkarılınca |
|---|---:|---:|---:|---:|
| Hazırlık | 141,302 sn | 72,704 sn | 1,835 sn | 70,869 sn |
| Açık vardiya | 209,000 sn | 108,971 sn | 3,892 sn | 105,079 sn |

Ölçüm 2× seçildikten sonra başladı. Açılış ve kapanış olayları vardiyanın sınırlarını belirledi. Gerçek süre monoton saatten, vardiyanın aktif süresi oyun sayacından alındı. Kart duraklamaları kare sınırlarında örneklendi. Videoda işlemlerin görülebilmesi için raf ve fırın kartları kısa süre açık tutuldu. Kartlardan dönüşte atlanan güncelleme ve kare zamanlaması da gerçek süreye yansır. Kartlar çıkarıldığında ölçüm, kesintisiz 2× hesabından 0,579 sn uzundu.

Vardiya başladıktan sonra ikinci somun partisinin hazırlık komutu 3,718’de verildi ve yürüyüş dahil 17,851’de bitti. Tepsi 18,617’de fırındaydı. Somun pişerken ikinci poğaça hamuruna başlandı. Bu işlem 21,817–45,949 arasında sürdü. Somunlar rafa yerleştirildikten sonra poğaça tepsisi 49,964–52,264 arasında fırına taşındı. Aşağıdaki anlar vardiya başından itibaren aktif oyun saniyesidir.

| Tepsi | Altı yer açıldı | O anda somun / poğaça | Tepsi elde | Rafa bırakıldı | Taşıma süresi | Yeni stok |
|---|---:|---:|---:|---:|---:|---:|
| Somun | 47,000 | 3 / 3 | 48,536 | 49,929 | 1,393 | 9 / 3 |
| Poğaça | 101,000 | 6 / 0 | 101,029 | 102,422 | 1,393 | 6 / 6 |

### Ölçülen muhasebe ve üçlü menü

[Üç ürünlü kontrol](artifacts/logic-070.log) büyük raf ve geliştirilmiş fırınla, 300 nakit ve boş stoktan başladı. Süre kontrollü adımlarla ilerletildi. Tezgâh, fırın ve tam tepsi kuralları korundu. İki senaryoda da son servis 209 aktif saniyede bitti ve hesaplar beklenen değerlerle eşleşti.

| Kalem | İki ürün, gerçek zamanlı | Üç ürün, kontrollü simülasyon |
|---|---:|---:|
| Üretim (somun / simit / poğaça) | 12 / 0 / 18 | 12 / 12 / 18 |
| Normal satış | 12 / 0 / 12 | 8 / 8 / 8 |
| Kafe teslimi / günlük toplam satış | 6 / 30 | 6 / 30 |
| Normal satış sayacı | 180 → 204 | 180 → 204 |
| Normal + kafe geliri | 216 + 66 = 282 | 216 + 66 = 282 |
| Malzeme alımı / satılan ürün maliyeti | 126 / 126 | 174 / 126 |
| İşletme / kasiyer / tanıtım / yatırım | 12 / 18 / 12 / 0 | 12 / 18 / 12 / 0 |
| Faaliyet kârı | **114** | **114** |
| Kasa | 300 → **414** (+114) | 300 → **366** (+66) |
| Devreden ürün | 0 | 4 / 4 / 4 |

Üçlü menüde nakit artışıyla kâr arasındaki **114 − 66 = 48** fark, ertesi güne kalan ürünlerin maliyetidir. Dört somun, dört simit ve dört poğaça için 4 × 3 + 4 × 4 + 4 × 5 = **48** eder.

### Hedefli kontroller ve sınırlar

- [Mantık kontrolleri](artifacts/logic-070.log) · 124/124 geçti. 179–180 eşiği, kafe ve işçiliğin hariç tutulması, geliştirmesiz erişim, eski şemalar, 28 yoğun talep dağılımı, normal sıra örnekleri ve açılış koşulları denendi. Manuel serviste 11/12, kasiyerle 29/30 sınırları, çift açılış ve yükleme kontrol edildi. Eksik stoklu senaryo 240 aktif saniyede kapandı. Bir poğaça ve hazırlığının bitmesine 9,113 saniye kalan parti devretti.
- [Arayüz kontrolleri](artifacts/flow-070.log) · 731/731 geçti. 1280×720, 1024×768 ve 1600×720 pencerelerde Türkçe ve İngilizce seçim, tahmin, açılış ödemesi, kafe engeli, rapor ve tekrar açma denendi. Kontrollü saat girdileriyle ikinci müşteri 1× hızda 9, 2× hızda 4,5 saniyede geldi. Her iki durumda da oyunda 9 saniye geçti.
- [Windows](artifacts/windows-070.log) · Release EXE 100 kare çalışıp hatasız kapandı. Ayrı dizindeki 0.6.0 test kaydı şema 6’ya geçti. Önceki alanlar, ayarlar ve eski kayıt yedeği korundu.
- [Paketler](artifacts/packages-070.log) · EXE ve APK içinde proje sürümü 0.7.0 doğrulandı. Windows dosya özelliklerinde Godot motor sürümü 4.7.2 görünür. Testler, video, ekran görüntüleri ve oyuncu kayıtları paketlere dahil edilmedi.
- [Android](artifacts/android-070.log) · Ayrı Pixel 8 API 36 x86-64 emülatöründe 0.6.0 üzerine aynı paket kimliği ve imzayla güncellendi. versionCode 8’den 9’a çıktı. Mevcut gün Normal kaldı. Yeni hazırlıkta Yoğun gün seçildikten sonra uygulama yeniden başlatıldı. Seçim ve 396 nakit korundu. Kasiyerli 2× açılışta 30 alındı ve ilk somun satışıyla kasa 373 oldu. [Açık vardiya yeniden yüklenince](artifacts/screens/070-android.png) hız 1× oldu. Kasa 373 kaldı. 14 / 5 / 5 siparişin sırası ve 9 saniyelik aralık korundu.

[Normal gün](artifacts/screens/070-normal.png) · [Yoğun gün ve tahmin](artifacts/screens/070-menu.png) · [Kasada toplam ödeme](artifacts/screens/070-opening.png) · [Dar ekranda kafe engeli](artifacts/screens/070-conflict-tr.png) · [İngilizce kasa](artifacts/screens/070-conflict-en.png) · [Tepsi taşıma](artifacts/screens/070-carrying.png) · [Dolu raf](artifacts/screens/070-refill.png) · [Kapanış raporu](artifacts/screens/070-report.png) · [Maliyet ve kâr](artifacts/screens/070-profit.png)

Tüm kontroller otomatik girdilerle veya kontrollü simülasyonla, ayrı test kayıtlarında yapıldı. Gerçek oyuncu kaydının ve yedeğinin SHA-256 değerleri değişmedi. Fiziksel Android cihazı ve insan oyuncuyla zorluk veya kullanılabilirlik denenmedi. Önceki uzun oynanış ve arayüz testlerinin tamamı tekrarlanmadı.

## 0.6.0 doğrulaması

### Gerçek zamanlı 2× referans günü

[Ölçüm günlüğü](artifacts/realtime-060.log) · Tek koşuda, ayrı bir hazırlık kaydı ve oyun penceresine gönderilen otomatik fare girdileri kullanıldı. Başlangıçta 300 nakit, boş depo, boş raf, boş tezgâh ve boş fırın vardı. Büyük raf ve geliştirilmiş fırın önceki günlerden alınmıştı. Dengeli profilde üç ürün, kasiyer ve kabul edilmiş kafe siparişiyle başlandı. Önce 6 poğaça hazırlanıp kafeye teslim edildi. Ardından altışar somun, simit ve poğaça üretilerek raf 18/18 dolduruldu. Vardiya 2× hızda açıldı. Kapanışa kadar kart açılmadı.

| Aşama | Aktif oyun süresi | Geçen gerçek süre | Bunun içinde duraklatılan süre |
|---|---:|---:|---:|
| Hazırlık | 167,867 sn | 86,304 sn | Yaklaşık 2,090 sn |
| Açık vardiya | 206,000 sn | 102,996 sn | 0 sn |

Hazırlık ölçümü 2× seçimi tamamlandıktan sonra başladı. Vardiyanın sınırları oyunun açılış ve kapanış olaylarıydı. Gerçek süre monoton saatle, aktif vardiya süresi 240 saniyelik sayaçtaki farkla ölçüldü. Duraklamalar kare sınırlarında örneklendi. Karttan dönüşte atlanan ilk güncelleme ve kare sınırları nedeniyle hazırlığın gerçek süresi, oyun süresinin yarısıyla panel sürelerinin toplamından yaklaşık 0,28 sn fazla. Ölçümde simülasyon adımı atlatılmadı. [0.5.0’daki 1× koşusunun](artifacts/realtime-050.log) 206 aktif saniyelik sonucu önceki sürüme aittir. Bu fazda tam 1× günü tekrarlanmadı.

| Kalem | 2× sonucu |
|---|---:|
| Normal satış | 6 somun + 6 simit + 6 poğaça = 18 ürün |
| Kafe teslimi | 6 poğaça |
| Normal gelir + kafe geliri | 162 + 66 = 228 |
| Malzeme alımı / satılan ürün maliyeti | 102 / 102 |
| İşletme gideri / kasiyer ücreti / yatırım | 12 / 18 / 0 |
| Faaliyet kârı | 96 |
| Nakit | 300 → 396 (+96) |
| Devreden ürün | 0 |
| Normal ilerleme | 150 → 168 (+18) |

[Gün sonu özeti](artifacts/screens/060-report.png) ve [maliyet dökümü](artifacts/screens/060-profit.png) aynı koşudan alındı. İki hızda aynı siparişler karşılandığında ekonomi tutarlıydı. Müşteri sabrı da hızlandığından farklı zamanlarda yapılan oyuncu hamleleri satış sonucunu değiştirebilir.

### Hedefli kontroller ve teslimler

- [Saat ve işlemler](artifacts/clock-060.log) · Kontrollü kare süreleriyle hazırlık, pişirme, müşteri gelişi ve sabrı, taşıma, manuel satış ve kasiyer servisi denendi. Hızlı geçişlerde tek satış gerçekleşti. Aynı adımda biten kasiyer servisi kapanıştan önce bir kez işlendi. Bekleyen kafe işi sona erdi. Bildirim ve otomatik kayıt aralıkları değişmedi.
- [Duraklatma ve kayıt](artifacts/clock-060.log) · Kart, manuel duraklatma ve arka plan birlikteyken ilerleme durdu. Son neden kalkınca 2× sürdü. Şema 5 kaydı 1× hızda yüklendi. Fırında 10 sn, kasiyerde 1,5 sn, bekleyen müşteride 41 sn ve vardiyada 239,5 sn kaldı.
- [Arayüz](artifacts/flow-060.log) · 1280×720, 1024×768 ve 1600×720 pencerelerde Türkçe ve İngilizce yardım, dokunma alanı, üst göstergelerin yerleşimi, ilk günün gizli düğmesi, ikinci gün erişimi, kartlar ve gün geçişi kontrol edildi. [Türkçe yardım](artifacts/screens/060-help-tr.png) · [İngilizce yardım](artifacts/screens/060-help-en.png)
- [Windows](artifacts/windows-060.log) · EXE ayrı uygulama verisi dizininde 0.5.0 test kaydının kopyasıyla açıldı ve 100 kare sonra hatasız kapandı. Ayarlar, kayıt alanları ve yedek korundu. Gerçek oyuncu kaydı ile yedeğinin dosya özetleri değişmedi.
- [Android](artifacts/android-060.log) · İzole Pixel 8 API 36 x86-64 emülatöründe 0.5.0 üzerine aynı imzayla 0.6.0 kuruldu. Şema 5 kayıt dosyasının özeti kurulum sırasında değişmedi. [2× hızdaki hazırlık](artifacts/screens/060-android.png) kartı açıkken arka plana geçilip aynı oturuma dönüldü. Seçili hız 2× kaldı. İki kayıtta da 22 saniyelik işin 20,554 saniyesi kalmıştı. **Oyuna dön** ile süre ilerledi. 15,716 saniye kalmışken kaydedilen işi uygulama yeniden başlatıldığında 1× hızda sürdürdü. İlk görüntüde 15 sn, daha sonra açılan kartta 14 sn kaldığı görüldü. Bu kontrol fiziksel cihaz performansını ölçmez.
- [Paket denetimi](artifacts/packages-060.log) · EXE ve APK içinde oyun sürümü 0.6.0. Testler, kayıtlar ve görsel kanıtlar paketlerin dışında tutuldu. Windows dosya özelliklerinde motor sürümü 4.7.2 görünür.

[1× görüntüsü](artifacts/screens/060-1x.png) · [2× görüntüsü](artifacts/screens/060-2x.png) · [Kısa oyun videosu](artifacts/Firin-0.6.0-hiz.mp4) · [Video zaman günlüğü](artifacts/clip-060.log)

Ayrı test kaydı ve otomatik fare girdileriyle alınan sessiz video 17,6 saniye, 1280×720 ve 20 kare/sn. Devam eden somun pişirmesinde 1× → 2× → 1× geçişini ve kart açıkken duran sayaçları gösteriyor. Tam vardiya kaydedilmedi. İnsan oyuncuyla kullanılabilirlik testi, fiziksel Android cihazı, iOS ve uzun performans ölçümü yapılmadı.

Aşağıdaki komutlar proje kökünden çalışır. Referans testi ve klip ilgili kanıt dosyalarını yeniler. Klip ham kareleri geçici dizinde `firin-060-speed.mjpeg` dosyasına yazar.

```powershell
$motor = 'C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $motor --headless --path . --script res://tests/speed_clock.gd
& $motor --path . --resolution 1280x720 --script res://tests/flow_060.gd
& $motor --path . --resolution 1280x720 --max-fps 60 --script res://tests/pastry_realtime.gd -- --speed-2
& $motor --path . --resolution 1280x720 --max-fps 60 --script res://tests/speed_clip.gd
```

## 0.5.0 doğrulaması

### Tek normal hızlı referans günü

[Ayrı test kaydındaki oyun günlüğü](artifacts/realtime-050.log) · Hazırlık 300 nakit, boş depo, boş raf ve boş üretim istasyonlarıyla başladı. Büyük raf ve geliştirilmiş fırın önceki günlerden alınmıştı. Dengeli profilde üç ürün ve kasiyer seçiliydi. Otomatik fare girdileriyle önce 6 poğaça hazırlanıp kafeye teslim edildi. Ardından 6 somun, 6 simit ve 6 poğaça üretildi. Raf 18/18 doluyken dükkân açıldı. Kasiyer 18 siparişi 206 aktif saniyede tamamladı.

| Ölçüm | Sonuç |
|---|---:|
| Normal satış | 6 somun + 6 simit + 6 poğaça = 18 ürün, 162 gelir |
| Kafe teslimi | 6 poğaça, 66 gelir |
| Günlük toplam | 24 ürün, 228 gelir |
| Normal ilerleme | 150 → 168 |
| Malzeme alımı / satılan ürün maliyeti | 102 / 102 |
| İşletme ödemesi / kasiyer ücreti / yatırım | 12 / 18 / 0 |
| Tahmini normal satış kârı / gerçekleşen toplam faaliyet kârı | 60 / 96 |
| Kasa | 300 → 396 (+96) |
| Devreden ürün | 0 |

### Hedefli kontroller

- [Mantık](artifacts/logic-050.log) · 210/210 geçti. 149 ve 150 satış eşiği, 28 yeni ve 9 eski talep sonucu, gerçek müşteri sırası, raf sınırları, kafe siparişiyle çakışmanın üç çözümü, çift komut, işçilik malzemesi, kayıt geçişi ve yedekten yükleme denendi. Standart raftaki hızlandırılmış günde 9 somun ve 9 poğaça satıldı. Kasa 300’den 336’ya çıktı, faaliyet kârı 60 oldu. Üçer ürün devretti.
- [Arayüz](artifacts/flow-050.log) · 734/734 geçti. Türkçe ve İngilizce kartlar 1280×720, 1024×768 ve 1600×720 pencerelerde kontrol edildi. Kasiyerin poğaça servisinde kart, arka plan ve kayıt yükleme boyunca kalan süre 1,25 saniyede kaldı. Satış toplam 2 aktif saniyede tamamlandı. [Üretim kartları](artifacts/progress-050.log) 960×720’de iki dilde yalnız poğaçalı menüyle ayrıca denendi.
- [Windows](artifacts/windows-050.log) · Release EXE, 0.4.1 test kaydının kopyasını ayrı bir dizinde açtı. Şema 5’e geçişte eski alanlar, ayarlar ve şema 4 yedeği korundu. Gerçek oyuncu kaydı ve yedeğinin dosya özetleri değişmedi.
- [Android](artifacts/android-050.log) · İzole Pixel 8 API 36 x86-64 emülatöründe aynı paket ve imzayla 0.4.1 üzerine 0.5.0 kuruldu. 150 normal satışı olan örnek kaydın önceki günü ve kafe teslimi korundu. Yeni hazırlıkta Dengeli profil geldi. Poğaça elle seçildi. Yeniden başlatma sonrasında üçlü menü, profil, tanıtım durumu ve ayarlar korundu.
- [Paket içerikleri ve SHA-256 değerleri](artifacts/packages-050.log) · Her iki pakette de proje sürümü 0.5.0. Testler, kayıtlar, ekran görüntüleri ve video pakete girmedi. Windows dosya özelliklerinde Godot motor sürümü 4.7.2 görünür.
- Tüm kontroller ayrı kayıtlarla ve otomatik girdilerle yapıldı. Fiziksel Android cihazında, ARM64 donanımda ve iOS’ta deneme yapılmadı. İnsan oyuncuyla kullanılabilirlik testi veya uzun performans ölçümü yapılmadı.

### Görüntüler ve kısa video

[Normal poğaça satışı](artifacts/Firin-0.5.0-pogaca.mp4) · Oyun penceresinden normal hızda alınan 16,7 saniyelik sessiz video 1280×720 ve 20 kare/sn. [Otomatik satış kaydında](artifacts/sale-050.log) kasa 300’den 311’e çıktı ve raftaki poğaça 6’dan 5’e indi. Birim maliyet 5 oldu. Tam gün videosu kaydedilmedi.

- [Standart raf](artifacts/screens/050-standard.png) · [Büyük raf](artifacts/screens/050-large.png) · [Kafe beklerken açılış](artifacts/screens/050-conflict.png) · [Android menüsü](artifacts/screens/050-android.png)
- [Hamur tezgâhı](artifacts/screens/050-pastry.png) · [Poğaça isteyen müşteri](artifacts/screens/050-customer.png) · [Sat +11](artifacts/screens/050-sale.png) · [Satış sonrası](artifacts/screens/050-sold.png) · [Kasiyer](artifacts/screens/050-cashier.png)
- [Gün sonu özeti](artifacts/screens/050-report.png) · [Normal ve toplu satış gelirleri](artifacts/screens/050-profit.png)

Hedefli testler için proje kökünden aşağıdaki komutlar kullanılabilir. Görüntülü kontroller ilgili ekran görüntülerini yeniler. Son komut geçici dizine `firin-050-sale.mjpeg` yazar.

```powershell
$motor = 'C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $motor --headless --path . --script res://tests/phase5_logic.gd
& $motor --path . --resolution 1280x720 --script res://tests/flow_050.gd
& $motor --path . --resolution 1280x720 --max-fps 60 --script res://tests/pastry_realtime.gd
& $motor --path . --resolution 1280x720 --max-fps 60 --script res://tests/pastry_sale.gd
```

## 0.4.1 kısa kontrolleri

- [Arayüz](artifacts/flow-041.log) · 960×720’de Türkçe ve İngilizce hazırlık ve pişirme kartları taşmadan görüntülendi. Sayaçlar kart açıkken durdu ve kart kapatılınca kaldığı yerden ilerledi. Manuel ve arka plan duraklatmaları korundu. Otomatik tıklamalarla bir tepsi hazırlandı, fırına verildi, rafa taşındı ve bir somun satıldı.
- [Windows](artifacts/windows-041.log) · EXE ayrı bir test dizininde açıldı ve 100 kare sonra hatasız kapandı. Oyuncu kaydı ile yedeğinin dosya özetleri değişmedi.
- [Android](artifacts/android-041.log) · Pixel 8 API 36 emülatöründe 0.4.0 üzerine aynı imzayla 0.4.1 kuruldu. [Pişirme kartı](artifacts/screens/041-android.png) açıkken 13,4 saniye arayla alınan iki görüntüde de kalan süre 17 saniyeydi. Otomatik dokunuşla **Oyuna dön** seçildiğinde sayaç ilerledi.

## 0.4.0 doğrulaması

### Hızlandırılmış muhasebe kontrolü

[Ayrı test kaydında](artifacts/logic-040.log) 500 nakit, boş stok ve üretim, 12 ürünlük raf ve dengeli talep ile başlandı. Fırın alındı, hazırlıkta 6 poğaça teslim edildi ve kasiyer 9 somun ile 9 simit sattı. Normal üretim ve satış komutları kullanıldı. Simülasyon saati adımlarla ilerletildi. Açık vardiya 206 aktif saniyede kapandı.

| Kalem | Sonuç |
|---|---:|
| Satış geliri | 144 + 66 = **210** |
| Malzeme alımı | 114 |
| Satılan ürün maliyeti | 93 |
| İşletme ödemesi | 12 |
| Kasiyer ücreti | 18 |
| Fırın yatırımı | 240 |
| Nakit değişimi | 210 − 114 − 12 − 18 − 240 = **−174** |
| Kapanış nakdi | 500 − 174 = **326** |
| Faaliyet kârı | 210 − 93 − 12 − 18 = **87** |
| Devreden stok | 3 somun ve 3 simit, maliyet değeri **21** |

### Normal hızdaki kısa pişirme

[Oynanış videosu](artifacts/Firin-0.4.0-firin.mp4) ve [zaman günlüğü](artifacts/realtime-040.log) ayrı bir hazır somun hamuru kaydından alındı. Oyun penceresine otomatik fare girdileri gönderildi. Standart önizleme 24 sn, satın alma sonrası önizleme 18 sn gösterdi. Tepsi fırına girdiğinde sayaç 18 sn ile başladı. Hazır durumu ilk kez 18,0166 aktif saniyede gözlendi. İkinci hamur hazırlanırken pişirme devam etti. Kart açıkken sayaç durduğu için videonun toplam süresi pişirmeden uzundur. Video 29,15 sn, 1280×720, 20 kare/sn ve sessizdir. Tam gün videosu üretilmedi.

### Hedefli kontroller ve sınırlar

- [Mantık](artifacts/logic-040.log) · 99/99 kontrol geçti. 119 ve 120 satış sınırı, ek satışların dışarıda kalması, dolu fırın ve taşıma engelleri, tek ödeme, üç tarifin süreleri, sıfır nakitte stok ve kurtarma, her iki sırada 400 yatırım, eski kayıt ve yedekten dönüş sınandı. Eski kayıttaki 23,25 sn standart pişirme ve 1,25 sn kasiyer servisi korundu.
- [Arayüz](artifacts/flow-040.log) · 181/181 kontrol geçti. 1280×720 ve 1024×768 Türkçe, 1600×720 İngilizce pencerelerde yeni kart, süreler, model, fırın etiketi, tıklama alanı ve tepsi görünümü denendi. Geliştirilmiş somun pişirmesi kart, manuel duraklatma, arka plan ve kayıt yükleme sırasında 12,25 sn’de kaldı. Sonraki 0,25 aktif saniyede 12 sn’ye indi. Açılış bildirimi testinde yalnız vardiya saati için JSON dönüşümündeki 10⁻⁹ saniyeden küçük yuvarlama farkına izin verildi.
- [Windows](artifacts/windows-040.log) · Release EXE ayrı uygulama verisi dizininde açıldı. Önceki sürümün test kaydı kopyası şema 4’e geçirildi. Eski alanlar ve yedek doğrulandı. Gerçek oyuncu kaydı ve yedeğinin SHA-256 değerleri değişmedi.
- [Android](artifacts/android-040.log) · İzole Pixel 8 API 36 x86-64 emülatöründe aynı paket ve imzayla 0.3.0 üzerine 0.4.0 kuruldu. Kurulumda dosya özeti değişmedi. Eski ayarlar ve oyun alanları korundu. 120 satışlı örnek kayıtta fırın satın alındı, nakit 500’den 260’a indi. Önceden hazırlanmış hamur 18 sn ile pişmeye başladı. Uygulama arka plana alınıp kapatıldı. Yeniden başlatma öncesinde kalan süre hâlâ 12,94 sn idi. Açılıştan sonra fırın kartına dokunulduğunda 11,34 sn kalmıştı. Sahiplik ve tek ödeme korundu.
- [Paketlerin dosya listesi kontrolleri ve SHA-256 değerleri](artifacts/packages-040.log) · Windows EXE içindeki PCK ve Android APK incelendi. Testler, ekran görüntüleri ve video kareleri paketlere girmedi.
- Otomatik girdiler ve ayrı test kayıtları kullanıldı. Fiziksel Android cihazı, iOS ve insan oyuncularla kullanılabilirlik doğrulanmadı. Uzun performans çalışması yapılmadı.

### Görsel kanıtlar

- [Standart fırın](artifacts/screens/040-standard.png) · [Satın alma kartı](artifacts/screens/040-upgrade.png) · [Aynı tezgâh ve rafla geliştirilmiş fırın](artifacts/screens/040-improved.png)
- [Yeni süre](artifacts/screens/040-duration.png) · [Pişirme ilerlemesi](artifacts/screens/040-progress.png) · [Hazır tepsi](artifacts/screens/040-ready-1280.png) · [Yatırım raporu](artifacts/screens/040-report.png)
- [20:9 İngilizce kart](artifacts/screens/040-upgrade-1600.png) · [4:3 Türkçe kart](artifacts/screens/040-upgrade-1024.png) · [4:3 hazır tepsi](artifacts/screens/040-ready-1024.png) · [Android emülatörü](artifacts/screens/040-android.png)

### 0.4.0 sürümünde yeniden çalıştırma

PowerShell komutlarını proje kökünden çalıştırın. Görüntülü testler aynı adlı görselleri yeniler. Kısa pişirme testi geçici dizinde `firin-040-oven.mjpeg` akışı oluşturur.

```powershell
$motor = 'C:\Dev\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $motor --headless --path . --script res://tests/phase4_logic.gd
& $motor --path . --resolution 1280x720 --script res://tests/flow_040.gd
& $motor --path . --resolution 1280x720 --max-fps 60 --script res://tests/oven_realtime.gd
& $motor --headless --path . --export-release "Windows Desktop"
& $motor --headless --path . --export-debug Android
```

</details>
