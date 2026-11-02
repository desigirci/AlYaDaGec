# Al ya da Geç — Tasarım Belgesi (Spec)

Tarih: 2026-11-01
Durum: Kullanıcı onayı bekliyor

## 1. Amaç ve bağlam

- **Amaç:** App Store'dan abonelik geliri elde eden bir iOS uygulaması.
- **Kitle:** Kanada'daki perakende arbitraj satıcıları. Bunlar Costco, Walmart gibi mağazalardan ürün alıp Amazon.ca, eBay, Facebook Marketplace veya Kijiji'de satan kişiler.
- **Çözülen sorun:** Satıcı mağazada rafın önündeyken "bu ürünü alırsam vergi, komisyon ve kargodan sonra gerçekten kâr eder miyim?" sorusuna saniyeler içinde cevap alır.
- **Farklılaşma:** Genel stok ve kâr takip uygulamaları çok sayıda var ve çoğu ABD odaklı. Bu uygulama alım anındaki karara ve Kanada'ya özel kurallara odaklanıyor: CAD, eyalete göre GST/HST ve GST/HST kayıt durumu.
- **Kısıtlar:**
  - Geliştirici kodlamaya yeni başlıyor ve elinde Xcode ile gerçek bir iPhone var.
  - Sunucu yok, aylık işletme maliyeti yok.
  - Yayın için ücretli Apple Developer hesabı gerekiyor (yıllık 99 USD).
- **Başarı ölçütü:** Uygulama App Store'da yayınlanmış olur, hesaplamalar testlerle doğrulanmış olur ve Pro abonelik satın alınabilir durumda olur.

## 2. Kapsam

### 1. sürümde olacaklar
1. **Hesapla ekranı:** Barkod okutma, girdiler, anlık sonuç kartı ve AL/GEÇ kararı, kaydet düğmesi.
2. **Kayıtlı ürünler ekranı:** Kayıtların listesi, detay görünümü, kaydırarak silme.
3. **Ayarlar ekranı:** Eyalet, GST/HST kayıt anahtarı, kâr eşikleri, platform ücretleri.
4. **Pro ekranı:** Aylık ve yıllık abonelik, satın alma geri yükleme.

### 1. sürümde olmayacaklar
- Otomatik fiyat çekme (Amazon veya Keepa API'si). Bu, 2. sürüm adayıdır.
- Hesap ve giriş sistemi
- Bulut senkronizasyonu
- Satış takibi
- ABD desteği

### Arayüz dili
- Uygulama arayüzü İngilizce (en-CA) olur. Para birimi `$13.90`, yüzde `61.50%` biçiminde gösterilir.
- Bu belgedeki Türkçe ekran adları sadece açıklama içindir.
- Fransızca arayüz çevirisi 1. sürümün kapsamı dışındadır. Mağaza açıklaması ise İngilizce ve Fransızca olur.

## 3. Ekranlar

### 3.1 Hesapla (ana ekran)
- **Ürün:**
  - "Barkod okut" düğmesi. Okunan değer barkod alanına yazılır.
  - İsteğe bağlı ürün adı alanı.
- **Girdiler (CAD):**
  - Alış fiyatı
  - Tahmini satış fiyatı
  - Platform seçimi: Amazon.ca, eBay, Facebook Marketplace, Kijiji
  - Kargo maliyeti (varsayılan 0)
  - Adet (varsayılan 1)
- **Sonuç kartı:** Her girdi değiştiğinde anında güncellenir ve şunları gösterir:
  - Ürün başı net kâr
  - Kâr marjı
  - ROI
  - Toplam kâr (net kâr × adet)
  - Büyük AL (yeşil) veya GEÇ (kırmızı) etiketi
- **Kaydet düğmesi:** Ürünü kayıtlı ürünlere ekler. Ücretsiz kullanıcı 15 kayda ulaştıysa bunun yerine Pro ekranını açar.

### 3.2 Kayıtlı ürünler
- **Liste:** Her satırda ad (yoksa barkod, o da yoksa "İsimsiz ürün"), net kâr, karar ve tarih yer alır. En yeni kayıt en üstte görünür.
- **Detay:** Satıra dokununca kayıt anındaki tüm girdi ve sonuçlar gösterilir.
- **Silme:** Satır kaydırılarak silinir.

### 3.3 Ayarlar
- **Eyalet/bölge seçimi:** Her eyalet için uygulamada iki oran sabit tablo olarak bulunur:
  - Toplam alış vergisi oranı
  - Geri alınamayan kısmın oranı (BC, MB ve SK'deki PST gibi)
- **"GST/HST kayıtlıyım" anahtarı:** Varsayılan kapalıdır.
  - Açıkken alışta sadece geri alınamayan vergi maliyete eklenir.
  - Québec'te QST de geri alınabilir kabul edilir.
- **Minimum ROI:** Varsayılan %30.
- **Minimum net kâr:** Varsayılan 5 $.
- **Platform ücretleri:** Her platform için komisyon oranı (%) ve ürün başı sabit ücret ($). Kullanıcı bunları düzenleyebilir ve "Varsayılana dön" düğmesiyle sıfırlayabilir.
  - Ücretsiz kullanıcı sadece Amazon.ca'nın ürün başı sabit ücretini (FBA ücreti) düzenleyebilir.
  - Diğer tüm ücret alanlarını düzenlemek Pro özelliğidir.

### 3.4 Pro
| | Ücretsiz | Pro |
|---|---|---|
| Hesaplama | Sınırsız | Sınırsız |
| Kayıtlı ürün | En fazla 15 | Sınırsız |
| CSV dışa aktarma | Yok | Var |
| Tüm ücret alanlarını özelleştirme | Yok | Var |

- **Ürünler:** Aylık ve yıllık otomatik yenilenen abonelik, aynı abonelik grubunda.
- **Ekran içeriği:** Fiyatlar App Store'dan çekilir. "Satın almaları geri yükle" düğmesi, kullanım şartları ve gizlilik politikası bağlantıları bulunur.

## 4. Hesaplama mantığı

Tüm tutarlar CAD cinsindendir ve `Decimal` tipiyle hesaplanır. Görüntülenen değerler kuruşa yuvarlanır (yarım değerler yukarı yuvarlanır). Hesaplama ürün başına yapılır.

```
alisVergiOrani = gstHstKayitli ? eyaletGeriAlinamayanOran : eyaletToplamOran
alisVergisi    = alisFiyati × alisVergiOrani
gercekMaliyet  = alisFiyati + alisVergisi
platformUcreti = satisFiyati × komisyonOrani + sabitUcret
netKar         = satisFiyati − platformUcreti − kargo − gercekMaliyet
karMarji       = netKar ÷ satisFiyati
roi            = netKar ÷ gercekMaliyet
toplamKar      = netKar × adet
karar          = (roi ≥ minROI ve netKar ≥ minKar) ? AL : GEÇ
```

**Kurallar:**
- **Eksik girdi:** Alış veya satış fiyatı boşsa ya da ≤ 0 ise sonuç `nil` döner. Arayüz "—" gösterir ve karar etiketi çıkmaz.
- **Geçersiz değer:** Kargo boşsa 0 kabul edilir. Adet boşsa veya < 1 ise 1 kabul edilir.
- **Negatif kâr:** Net kâr < 0 ise değer kırmızı gösterilir ve karar her zaman GEÇ olur. Bu kural zaten eşik kuralından da çıkar.
- **Satış tarafındaki vergi:** Hesaba katılmaz. Satış fiyatı vergisiz kabul edilir, çünkü bu vergiyi pazar yeri toplar ve devlete öder.

**Referans örnek** (test olarak kullanılacak):

Girdiler: Ontario (%13), kayıtsız satıcı, alış 20,00 $, satış 50,00 $, komisyon %15, sabit ücret 6,00 $, kargo 0, adet 6, eşikler %30 ROI ve 10 $.

| Kalem | Beklenen sonuç |
|---|---|
| Gerçek maliyet | 22,60 $ |
| Platform ücreti | 13,50 $ |
| Net kâr | 13,90 $ |
| ROI | %61,50 |
| Kâr marjı | %27,80 |
| Toplam kâr | 83,40 $ |
| Karar | AL |

**Varsayılan oranlar:**
- Eyalet vergi oranları ve platformların varsayılan komisyon ve sabit ücretleri, uygulama planının ilk görevinde güncel resmi kaynaklardan doğrulanır.
- Bu kaynaklar `FeeDefaults.swift` dosyasında kaynak bağlantısı ve doğrulama tarihiyle birlikte yorum satırı olarak tutulur.
- Amazon.ca'nın varsayılan sabit ücreti 0 $ olur. Kullanıcı kendi FBA ücretini Amazon'un hesaplayıcısından alıp girer.

## 5. Kod yapısı

Proje SwiftUI ile yazılır ve iOS 17 ve üzerini hedefler. Hedef sürümün iOS 17 olmasının sebebi SwiftData kullanılmasıdır.

| Birim | Görevi | Bağımlılığı |
|---|---|---|
| `ProfitCalculator` | Saf fonksiyon: `CalculationInput` alır, `CalculationResult?` döndürür. | Yok |
| `FeeDefaults` | Eyalet vergi oranları ve platform varsayılanları (sabit veri). | Yok |
| `FeeSettings` | Kullanıcının ayarları. `UserDefaults` içinde saklanır. | `FeeDefaults` |
| `SavedItem` | Kayıt modeli (SwiftData). | Yok |
| `SaveLimitPolicy` | "Kaydedilebilir mi?" kararı: Pro ise her zaman evet, değilse kayıt sayısı < 15 ise evet. | Yok |
| `BarcodeScannerView` | `DataScannerViewController` sarmalayıcısı. Okunan barkodu geri bildirir. | VisionKit |
| `ProStore` | StoreKit 2 ile ürünleri yükler, satın alma ve geri yükleme yapar, `isPro` durumunu tutar. | StoreKit |
| `SavedRecord` | `SavedItem`'ın SwiftData'dan bağımsız düz kopyası. Linux'ta da test edilebilir. | Yok |
| `CSVExporter` | `SavedRecord` listesini CSV metnine çevirir. | `SavedRecord` |
| `DecimalParser` / `QuantityParser` | Kullanıcının yazdığı metni sayıya çevirir. `12.99`, `12,99`, `$12.99` ve `1,234.50` biçimlerini kabul eder. | Yok |
| Ekranlar | `CalculateView`, `SavedListView`, `SavedDetailView`, `SettingsView`, `PaywallView`. Hesap yapmazlar, sadece gösterirler. | Yukarıdakiler |

**`SavedItem` alanları:**

| Grup | Alanlar |
|---|---|
| Ürün | `id`, `barcode?`, `name?` |
| Girdiler | `buyPrice`, `sellPrice`, `platform`, `shipping`, `quantity` |
| Sonuçlar | `netProfit`, `roi`, `margin`, `decision` |
| Kayıt anındaki ayarlar | `taxRateUsed`, `gstRegisteredUsed` |
| Zaman | `createdAt` |

Sonuçlar kayıt anında hesaplanıp saklanır. Bu yüzden ayarlar sonradan değişse bile eski kayıtların değerleri değişmez.

## 6. Hata durumları

| Durum | Davranış |
|---|---|
| Kamera izni reddedildi | "Ayarlardan kamera iznini açın" mesajı ve Ayarlar'a giden bağlantı gösterilir. Elle giriş çalışmaya devam eder. |
| Cihaz tarayıcıyı desteklemiyor (simülatör dahil) | `DataScannerViewController.isSupported` false döner ve barkod düğmesi gizlenir. |
| Satın alma başarısız oldu veya iptal edildi | Anlaşılır bir mesaj gösterilir. Uygulama ücretsiz modda devam eder. |
| Ücretsiz kayıt sınırına ulaşıldı | Kaydet düğmesi Pro ekranını açar. Hesaplama her zaman serbesttir. |
| Ayarlarda geçersiz oran girildi (< 0 veya > 100) | Kaydedilmez ve alan kırmızı çerçeveyle işaretlenir. |

## 7. Testler

- **Birim testleri (XCTest):**
  - `ProfitCalculator`:
    - Referans örnek
    - GST/HST kayıtlı durum
    - Negatif kâr
    - Boş ve sıfır girdiler
    - Adet değeri
    - Eşik sınırları (ROI tam %30; net kâr tam minimum kâr)
    - Yuvarlama
  - `SaveLimitPolicy`: 14, 15 ve 16 kayıt; Pro ve ücretsiz durumlar.
  - `CSVExporter`: Başlık satırı ve virgül içeren ürün adlarının doğru kaçış karakteriyle yazılması.
  - `FeeSettings`: Geçersiz oranların reddedilmesi ve "Varsayılana dön".
- **StoreKit testi:** Xcode'un StoreKit yapılandırma dosyasıyla satın alma ve geri yükleme simülatörde denenir. Gerçek para harcanmaz.
- **Elle test:** Gerçek iPhone'da barkod okuma ve kamera izni reddi senaryosu denenir.
- **Geliştirme ortamı notu:** Bulut ortamında Swift kurulamıyor. Tüm derleme ve testler kullanıcının Mac'inde yapılır:
  - Saf mantık birimleri ayrı bir Swift paketinde (`Core`) bulunur ve `swift test` ile test edilir.
  - Uygulama `xcodebuild test` ile iOS simülatöründe test edilir.

## 8. Yayın için gerekenler (kapsam içi, son aşama)

- Ücretli Apple Developer hesabı
- App Store Connect'te aylık ve yıllık abonelik ürünlerinin tanımlanması
- Gizlilik politikası sayfası (uygulama veri toplamıyor)
- Uygulama simgesi
- Ekran görüntüleri
- Mağaza açıklaması (İngilizce ve Fransızca)

## 9. Sonraki sürüm adayları (bu belgenin kapsamı dışında)

- Barkoddan otomatik Amazon fiyatı çekme (Pro+)
- ABD desteği
- iCloud senkronizasyonu
