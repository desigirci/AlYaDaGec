# Al ya da Geç — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Hedef:** Kanada'daki perakende arbitraj satıcıları için mağazada "AL / GEÇ" kararı veren, Pro aboneliği olan bir iOS uygulaması.

**Mimari:**
- Saf mantık (vergi ve ücret tabloları, hesaplama, metin→sayı çevirme, ayarlar, kayıt sınırı, CSV) `Core` adlı ayrı bir Swift paketinde durur ve `swift test` ile test edilir.
- iOS uygulaması (`App/`) XcodeGen ile üretilir. SwiftUI ekranları, SwiftData kaydı, VisionKit barkod okuyucu ve StoreKit 2 aboneliğini içerir ve sadece `Core`'u çağırır.

**Teknoloji:** Swift 5.9+, SwiftUI, SwiftData, VisionKit, StoreKit 2, XCTest, XcodeGen.

**Spec:** `docs/superpowers/specs/2026-11-01-al-ya-da-gec-design.md`

## Global Kısıtlar

- iOS dağıtım hedefi: **iOS 17.0**. `Core` paketinin platformları: `.iOS(.v17), .macOS(.v14)`.
- Sunucu yok, ağ isteği yok (StoreKit hariç). Kullanıcı verisi sadece cihazda saklanır.
- Arayüz dili İngilizce (en-CA). Para `$13.90`, yüzde `61.50%` biçiminde gösterilir. Yuvarlama kuruşa, yarım değerler yukarı.
- Tüm para hesapları `Decimal` ile yapılır. `Double` kullanılmaz.
- Ücretsiz kayıt sınırı: **15**.
- Varsayılan eşikler: **minimum ROI 0.30**, **minimum net kâr 5 $**.
- Amazon.ca varsayılan sabit ücreti: **0 $**.
- Platformlar: Amazon.ca, eBay, Facebook Marketplace, Kijiji.
- Pro özellikleri: sınırsız kayıt, CSV dışa aktarma, tüm ücret alanlarını özelleştirme. Ücretsiz kullanıcı sadece Amazon.ca sabit ücretini düzenleyebilir.
- Abonelik ürün kimlikleri: `pro.monthly`, `pro.yearly`. İkisi de aynı abonelik grubunda (`pro`).
- Geliştirme bundle id'si `com.alyadagec.app`. Yayın öncesi Görev 12'de gerçek hesaba göre değiştirilir.
- Tüm komutlar kullanıcının Mac'inde, proje kök klasöründe çalıştırılır (bağlı bilgisayarın kabuğu üzerinden). Simülatör adı `xcrun simctl list devices available` çıktısından seçilir ve `$SIM` değişkenine atanır. Örnek: `SIM="iPhone 16"`.

## İnceleme Odağı

Spec'in ima ettiği ama ayrı bir testi olmayan, kullanıcıyı en çok etkileyebilecek beş durum. Her birinin testi, ilgili görevin içine eklenmiştir.

1. **Kullanıcı fiyatı virgülle, `$` işaretiyle ya da boşlukla yazar** (`12,99`, `$12.99`, ` 12.99 `). Doğru sayıya çevrilmeli, `abc` ise boş sayılmalı. → Görev 2
2. **Adet alanına `2.5`, `0` ya da `-3` yazılır.** 1 kabul edilmeli, uygulama çökmemeli. → Görev 2
3. **Hesapla ekranında platform ya da Ayarlar'daki eyalet değişir.** Sonuç kartı yeni değerlerle hemen yeniden hesaplanmalı. → Görev 7
4. **Ayarlar sonradan değişir.** Daha önce kaydedilen ürünlerin kâr ve karar değerleri değişmemeli. → Görev 6
5. **Komisyon %100 ya da çok büyük adet (10 000) girilir.** Taşma ya da çökme olmamalı. Kâr negatifse karar GEÇ olmalı. → Görev 3

---

### Görev 1: Core paketi ve doğrulanmış varsayılan oranlar

**Dosyalar:**
- Oluştur: `Core/Package.swift`
- Oluştur: `Core/Sources/AlYaDaGecCore/Platform.swift`
- Oluştur: `Core/Sources/AlYaDaGecCore/FeeDefaults.swift`
- Test: `Core/Tests/AlYaDaGecCoreTests/FeeDefaultsTests.swift`
- Oluştur: `.gitignore` (`.build/`, `*.xcodeproj/`, `DerivedData/`, `.DS_Store`)

**Arayüzler:**
- Üretir:
  - `public enum Platform: String, CaseIterable, Codable, Sendable { case amazonCA, ebay, facebookMarketplace, kijiji }` ve `var displayName: String` (`"Amazon.ca"`, `"eBay"`, `"Facebook Marketplace"`, `"Kijiji"`)
  - `public enum Province: String, CaseIterable, Codable, Sendable { case ab, bc, mb, nb, nl, ns, nt, nu, on, pe, qc, sk, yt }` ve `var displayName: String` (`"Ontario"` vb.)
  - `public struct PlatformFee: Equatable, Codable, Sendable { public var commissionRate: Decimal; public var fixedFee: Decimal }`
  - `public struct ProvinceTax: Equatable, Sendable { public let total: Decimal; public let nonRecoverable: Decimal }`
  - `public enum FeeDefaults`:
    - `static func tax(for: Province) -> ProvinceTax`
    - `static func fee(for: Platform) -> PlatformFee`
    - `static let minROI: Decimal = 0.30`
    - `static let minProfit: Decimal = 5`

- [ ] **Adım 1: Oranları güncel resmi kaynaklardan doğrula**
  - Her eyalet için alışta ödenen toplam vergiyi ve bunun GST/HST (QC'de QST dahil) kaydıyla geri alınamayan kısmını bul. Kaynak: Canada Revenue Agency GST/HST oran sayfası ve eyaletlerin PST sayfaları.
    - HST eyaletlerinde, AB'de ve bölgelerde (territories) `nonRecoverable = 0` olur.
    - BC, MB ve SK'de `nonRecoverable` = PST oranı olur.
    - QC'de `nonRecoverable = 0` olur.
  - Platformların Kanada için varsayılan satış komisyonu ve sipariş başı sabit ücretini bul:
    - eBay.ca: final value fee yüzdesi ve sipariş başı ücret
    - Facebook Marketplace: kargolu satış ücreti
    - Kijiji: 0
    - Amazon.ca: en yaygın referral oranı; sabit ücret 0
  - Her değeri, kaynak bağlantısı ve `Verified 2026-11-xx` notu ile birlikte `FeeDefaults.swift` içinde yorum satırı olarak yaz.

- [ ] **Adım 2: Başarısız testi yaz**

```swift
func test_ontarioIsHST13_fullyRecoverable() {
    XCTAssertEqual(FeeDefaults.tax(for: .on), ProvinceTax(total: Decimal(string: "0.13")!, nonRecoverable: 0))
}
func test_everyProvinceRateIsSane() {
    for p in Province.allCases {
        let t = FeeDefaults.tax(for: p)
        XCTAssertTrue(t.total >= Decimal(string: "0.05")! && t.total <= Decimal(string: "0.15")!, "\(p)")
        XCTAssertTrue(t.nonRecoverable >= 0 && t.nonRecoverable < t.total, "\(p)")
    }
}
func test_pstProvincesHaveNonRecoverablePart() {
    for p in [Province.bc, .mb, .sk] { XCTAssertGreaterThan(FeeDefaults.tax(for: p).nonRecoverable, 0) }
}
func test_amazonFixedFeeDefaultsToZero() { XCTAssertEqual(FeeDefaults.fee(for: .amazonCA).fixedFee, 0) }
func test_kijijiIsFree() { XCTAssertEqual(FeeDefaults.fee(for: .kijiji), PlatformFee(commissionRate: 0, fixedFee: 0)) }
func test_thresholdDefaults() {
    XCTAssertEqual(FeeDefaults.minROI, Decimal(string: "0.30")!)
    XCTAssertEqual(FeeDefaults.minProfit, 5)
}
```

- [ ] **Adım 3:** `cd Core && swift test` komutunu çalıştır. Beklenen: derleme hatası (tipler tanımlı değil).
- [ ] **Adım 4:** `Package.swift` dosyasını (swift-tools-version 5.9, library `AlYaDaGecCore`, test target `AlYaDaGecCoreTests`) ve Adım 1'deki doğrulanmış değerlerle `Platform.swift` ile `FeeDefaults.swift` dosyalarını yaz. Decimal değerler `Decimal(string:)` ile oluşturulur, float literal kullanılmaz.
- [ ] **Adım 5:** `cd Core && swift test` komutunu çalıştır. Beklenen: tüm testler geçer.
- [ ] **Adım 6:** Commit at: `feat(core): platform/eyalet tipleri ve doğrulanmış varsayılan oranlar`

---

### Görev 2: Metin→sayı çevirme ve para biçimlendirme

**Dosyalar:**
- Oluştur: `Core/Sources/AlYaDaGecCore/NumberInput.swift`
- Oluştur: `Core/Sources/AlYaDaGecCore/MoneyFormat.swift`
- Test: `Core/Tests/AlYaDaGecCoreTests/NumberInputTests.swift`
- Test: `Core/Tests/AlYaDaGecCoreTests/MoneyFormatTests.swift`

**Arayüzler:**
- Üretir:
  - `public enum DecimalParser { static func parse(_ text: String) -> Decimal? }`
  - `public enum QuantityParser { static func parse(_ text: String) -> Int }`. Her zaman ≥ 1 döner.
  - `public enum MoneyFormat`:
    - `static func rounded(_ value: Decimal, scale: Int = 2) -> Decimal`
    - `static func currency(_ value: Decimal) -> String`
    - `static func percent(_ ratio: Decimal) -> String`

- [ ] **Adım 1: Başarısız testleri yaz**

```swift
func test_decimalParser() {
    XCTAssertEqual(DecimalParser.parse("12.99"), Decimal(string: "12.99"))
    XCTAssertEqual(DecimalParser.parse("12,99"), Decimal(string: "12.99"))      // tek virgül = ondalık
    XCTAssertEqual(DecimalParser.parse("$12.99"), Decimal(string: "12.99"))
    XCTAssertEqual(DecimalParser.parse(" 12.99 "), Decimal(string: "12.99"))
    XCTAssertEqual(DecimalParser.parse("1,234.50"), Decimal(string: "1234.50")) // virgül + nokta = binlik
    XCTAssertNil(DecimalParser.parse(""))
    XCTAssertNil(DecimalParser.parse("abc"))
    XCTAssertNil(DecimalParser.parse("1.2.3"))
}
func test_quantityParser() {
    XCTAssertEqual(QuantityParser.parse("6"), 6)
    XCTAssertEqual(QuantityParser.parse(""), 1)
    XCTAssertEqual(QuantityParser.parse("0"), 1)
    XCTAssertEqual(QuantityParser.parse("-3"), 1)
    XCTAssertEqual(QuantityParser.parse("2.5"), 1)
    XCTAssertEqual(QuantityParser.parse("10000"), 10000)
}
func test_rounding_halfUp() {
    XCTAssertEqual(MoneyFormat.rounded(Decimal(string: "1.005")!), Decimal(string: "1.01"))
    XCTAssertEqual(MoneyFormat.rounded(Decimal(string: "-8.705")!), Decimal(string: "-8.71"))
}
func test_formatting_enCA() {
    XCTAssertEqual(MoneyFormat.currency(Decimal(string: "13.9")!), "$13.90")
    XCTAssertEqual(MoneyFormat.currency(Decimal(string: "-8.7")!), "-$8.70")
    XCTAssertEqual(MoneyFormat.percent(Decimal(string: "0.615044")!), "61.50%")
}
```

- [ ] **Adım 2:** `cd Core && swift test --filter "NumberInputTests|MoneyFormatTests"` komutunu çalıştır. Beklenen: derleme hatası.
- [ ] **Adım 3:** Uygula:
  - `DecimalParser`: `$` ve boşlukları sil. Hem `,` hem `.` varsa `,`'leri sil. Sadece `,` varsa ondalık ayırıcı kabul et ve `.`'ya çevir. `Decimal(string:locale: en_US_POSIX)` ile çevir. Ondalık ayırıcı birden fazlaysa `nil` döndür.
  - `QuantityParser`: `Int(trimmed)`. `nil` ya da < 1 ise 1 döndür.
  - `MoneyFormat`:
    - `rounded`: `NSDecimalRound` ile `.plain` modu kullanılır. Bu mod sıfırdan uzağa yuvarlar, yani pozitif sayılarda yarım değeri yukarı yuvarlar.
    - `currency` ve `percent`: `en_CA` yerel ayarlı `NumberFormatter` kullanılır, 2 ondalık basamak. Negatif para `-$8.70` biçiminde gösterilir.
- [ ] **Adım 4:** Aynı komutu tekrar çalıştır. Beklenen: tüm testler geçer.
- [ ] **Adım 5:** Commit at: `feat(core): girdi çözümleme ve en-CA para biçimi`

---

### Görev 3: Kâr hesaplayıcı

**Dosyalar:**
- Oluştur: `Core/Sources/AlYaDaGecCore/ProfitCalculator.swift`
- Test: `Core/Tests/AlYaDaGecCoreTests/ProfitCalculatorTests.swift`

**Arayüzler:**
- Kullanır: `PlatformFee` (Görev 1)
- Üretir:
  - `public struct CalculationInput: Equatable, Sendable`:
    - `buyPrice: Decimal?`, `sellPrice: Decimal?`, `shipping: Decimal?`
    - `quantity: Int`
    - `purchaseTaxRate: Decimal`. Bu, uygulanacak oranın kendisidir; seçimi `FeeSettings` yapar.
    - `fee: PlatformFee`, `minROI: Decimal`, `minProfit: Decimal`
  - `public enum Decision: String, Codable, Sendable { case buy, pass }`
  - `public struct CalculationResult: Equatable, Sendable`:
    - `effectiveCost`, `platformFee`, `netProfit`, `margin`, `roi`, `totalProfit: Decimal`
    - `quantity: Int`, `decision: Decision`
    - `var isLoss: Bool { netProfit < 0 }`
  - `public enum ProfitCalculator { static func calculate(_ input: CalculationInput) -> CalculationResult? }`

Hesaplama yuvarlanmamış değerlerle yapılır, eşik karşılaştırması da yuvarlanmamış değerlerle yapılır. Formüller spec'in 4. bölümündeki gibidir. `shipping` `nil` ise 0, `quantity` < 1 ise 1 kabul edilir.

- [ ] **Adım 1: Başarısız testleri yaz.** Yardımcı fonksiyon: `func input(buy:sell:tax:fee:fixed:ship:qty:minROI:minProfit:) -> CalculationInput`. Varsayılanlar: tax 0, fee 0, fixed 0, ship nil, qty 1, minROI 0.30, minProfit 5.

| Test adı | Girdi | Beklenen |
|---|---|---|
| `test_referenceExample_ontarioUnregistered` | buy 20, sell 50, tax 0.13, fee 0.15, fixed 6, qty 6, minProfit 10 | effectiveCost 22.60, platformFee 13.50, netProfit 13.90, totalProfit 83.40, decision `.buy`, `MoneyFormat.percent(roi) == "61.50%"`, `percent(margin) == "27.80%"` |
| `test_registeredHST_noTaxInCost` | buy 20, sell 50, tax 0, fee 0.15, fixed 6 | effectiveCost 20, netProfit 16.50, roi 0.825 |
| `test_negativeProfit_isLossAndPass` | buy 40, sell 50, tax 0.13, fee 0.15, fixed 6 | netProfit −8.70, `isLoss`, `.pass` |
| `test_missingOrZeroPrices_returnNil` | buy nil / sell nil / buy 0 / sell 0 / buy −1 | dördü de `nil` |
| `test_roiExactlyAtThreshold_isBuy` | buy 100, sell 130 | roi 0.30, `.buy` |
| `test_profitExactlyAtMin_isBuy` | buy 10, sell 15 | net 5, `.buy` |
| `test_profitJustBelowMin_isPass` | buy 10, sell 14.99 | `.pass` |
| `test_shippingNilIsZero_andCounted` | buy 10, sell 30, ship nil, sonra ship 4 | net 20, sonra net 16 |
| `test_quantityBelowOneTreatedAsOne` | qty 0 | quantity 1, totalProfit == netProfit |
| `test_fullCommission_isLossNoCrash` | buy 10, sell 50, fee 1.0 | net −10, `.pass` |
| `test_hugeQuantity_noOverflow` | buy 1, sell 3, qty 10000 | totalProfit 20000 |

- [ ] **Adım 2:** `cd Core && swift test --filter ProfitCalculatorTests` komutunu çalıştır. Beklenen: derleme hatası.
- [ ] **Adım 3:** `ProfitCalculator.swift` dosyasında tipleri ve `calculate` fonksiyonunu uygula.
- [ ] **Adım 4:** Aynı komutu çalıştır. Beklenen: 11 test geçer.
- [ ] **Adım 5:** Commit at: `feat(core): kâr hesaplayıcı ve AL/GEÇ kararı`

---

### Görev 4: Kullanıcı ayarları

**Dosyalar:**
- Oluştur: `Core/Sources/AlYaDaGecCore/FeeSettings.swift`
- Test: `Core/Tests/AlYaDaGecCoreTests/FeeSettingsTests.swift`

**Arayüzler:**
- Kullanır: `Province`, `Platform`, `PlatformFee`, `FeeDefaults`, `CalculationInput`
- Üretir:
  - `public enum FeeSettingsError: Error, Equatable { case invalidRate, invalidAmount, requiresPro }`
  - `public struct FeeSettings: Codable, Equatable, Sendable`:
    - Alanlar: `province: Province` (varsayılan `.on`), `gstRegistered: Bool` (varsayılan false), `minROI: Decimal`, `minProfit: Decimal`, `fees: [Platform: PlatformFee]`
    - `static var defaults: FeeSettings`
    - `func fee(for: Platform) -> PlatformFee`. Eksik platform için `FeeDefaults` değerini döndürür.
    - `var purchaseTaxRate: Decimal`. `gstRegistered` ise `nonRecoverable`, değilse `total`.
    - `mutating func setFee(_ fee: PlatformFee, for: Platform, isPro: Bool) throws`
    - `mutating func setThresholds(minROI: Decimal, minProfit: Decimal) throws`
    - `mutating func resetFees()`
    - `func makeInput(buy: Decimal?, sell: Decimal?, shipping: Decimal?, quantity: Int, platform: Platform) -> CalculationInput`
  - `public struct FeeSettingsStore`:
    - `init(defaults: UserDefaults = .standard)`
    - `func load() -> FeeSettings`. Kayıt yoksa ya da okunamıyorsa `.defaults` döndürür.
    - `func save(_: FeeSettings)`. JSON olarak `"feeSettings.v1"` anahtarına yazar.

**Doğrulama kuralları:**
- `commissionRate` 0…1 dışındaysa `.invalidRate` hatası.
- `fixedFee` < 0 ise `.invalidAmount` hatası.
- `isPro == false` iken amazonCA'nın sadece `fixedFee` alanı değiştirilebilir. Başka herhangi bir değişiklik `.requiresPro` hatası verir.
- `minROI` < 0 ya da `minProfit` < 0 ise sırasıyla `.invalidRate` / `.invalidAmount` hatası.

- [ ] **Adım 1: Başarısız testleri yaz**

| Test adı | Beklenen |
|---|---|
| `test_defaults` | province `.on`, gstRegistered false, minROI 0.30, minProfit 5, her platform için `fee(for:) == FeeDefaults.fee(for:)` |
| `test_purchaseTaxRate_registeredUsesNonRecoverable` | on+kayıtlı → 0; bc+kayıtlı → `FeeDefaults.tax(for: .bc).nonRecoverable` (> 0); on+kayıtsız → 0.13 |
| `test_freeUser_canEditAmazonFixedFeeOnly` | amazonCA için fixed 6 kabul edilir; amazonCA komisyon değişikliği → `.requiresPro`; eBay değişikliği → `.requiresPro` |
| `test_proUser_canEditAnyFee` | Pro kullanıcıda eBay komisyonu 0.10 kabul edilir |
| `test_invalidValuesRejected_settingsUnchanged` | komisyon 1.5 → `.invalidRate`; komisyon −0.1 → `.invalidRate`; fixed −1 → `.invalidAmount`; minROI −0.1 → `.invalidRate`. Her hatadan sonra settings değişmemiş olmalı |
| `test_resetFees` | Değiştirilmiş ücretler `FeeDefaults` değerlerine döner |
| `test_makeInput_carriesSettings` | Seçili platformun ücreti, `purchaseTaxRate` ve eşikler `CalculationInput`'a aktarılır |
| `test_storeRoundTrip_andCorruptFallsBackToDefaults` | `UserDefaults(suiteName: UUID().uuidString)!` ile kaydet→yükle aynı değeri verir; anahtara bozuk veri yazılırsa `load()` `.defaults` döndürür |

- [ ] **Adım 2:** `cd Core && swift test --filter FeeSettingsTests` komutunu çalıştır. Beklenen: derleme hatası.
- [ ] **Adım 3:** `FeeSettings.swift` dosyasını uygula.
- [ ] **Adım 4:** Aynı komutu çalıştır. Beklenen: testler geçer.
- [ ] **Adım 5:** Commit at: `feat(core): kullanıcı ayarları, doğrulama ve Pro sınırı`

---

### Görev 5: Kayıt sınırı ve CSV

**Dosyalar:**
- Oluştur: `Core/Sources/AlYaDaGecCore/SaveLimitPolicy.swift`
- Oluştur: `Core/Sources/AlYaDaGecCore/CSVExporter.swift`
- Test: `Core/Tests/AlYaDaGecCoreTests/SaveLimitPolicyTests.swift`
- Test: `Core/Tests/AlYaDaGecCoreTests/CSVExporterTests.swift`

**Arayüzler:**
- Kullanır: `Platform`, `Decision`
- Üretir:
  - `public enum SaveLimitPolicy`:
    - `static let freeLimit = 15`
    - `static func canSave(existingCount: Int, isPro: Bool) -> Bool`
  - `public struct SavedRecord: Equatable, Sendable`:
    - `createdAt: Date`, `name: String?`, `barcode: String?`, `platform: Platform`
    - `buyPrice`, `sellPrice`, `shipping: Decimal`, `quantity: Int`
    - `netProfit`, `roi`, `margin: Decimal`, `decision: Decision`
  - `public enum CSVExporter { static func export(_ records: [SavedRecord]) -> String }`

**CSV biçimi:**
- Başlık satırı: `date,name,barcode,platform,buy_price,sell_price,shipping,quantity,net_profit,roi,margin,decision`
- Tarih: ISO 8601 (UTC).
- Para ve oran sütunları 2 ondalık basamakla yazılır (`MoneyFormat.rounded`), para birimi işareti olmadan. `roi` ve `margin` oran olarak yazılır (`0.62` gibi).
- `decision` sütunu: `BUY` / `PASS`.
- Satır sonu `\r\n`.
- Kaçış kuralı (RFC 4180): virgül, tırnak ya da satır sonu içeren alanlar tırnak içine alınır ve içteki `"` iki kez yazılır.

- [ ] **Adım 1: Başarısız testleri yaz**

| Test adı | Beklenen |
|---|---|
| `test_canSave` | (0, false) → true; (14, false) → true; (15, false) → false; (16, false) → false; (500, true) → true |
| `test_csvHeaderOnlyForEmpty` | Boş liste için çıktı sadece başlık satırı ve `\r\n` |
| `test_csvRow` | Referans örnek kaydı → `2026-11-01T12:00:00Z,Lego Set,0123456789012,amazonCA,20.00,50.00,0.00,6,13.90,0.62,0.28,BUY` |
| `test_csvEscaping` | Ad `Mug, "Big"` → alan `"Mug, ""Big"""`; ad `nil` → boş alan |

- [ ] **Adım 2:** `cd Core && swift test` komutunu çalıştır. Beklenen: yeni testler derleme hatası verir.
- [ ] **Adım 3:** İki dosyayı uygula.
- [ ] **Adım 4:** `cd Core && swift test` komutunu çalıştır. Beklenen: Core'daki tüm testler geçer.
- [ ] **Adım 5:** Commit at: `feat(core): ücretsiz kayıt sınırı ve CSV dışa aktarma`

---

### Görev 6: iOS uygulama iskeleti ve SavedItem modeli

**Dosyalar:**
- Oluştur: `App/project.yml`
  - XcodeGen yapılandırması.
  - Hedefler: `AlYaDaGec` (iOS app, iOS 17, bundle `com.alyadagec.app`, `Core`'a yerel paket bağımlılığı) ve `AlYaDaGecTests` (unit test).
  - Info: `NSCameraUsageDescription` = `"Scan product barcodes to fill in the calculator."`
  - Display name: `Buy or Pass`
- Oluştur: `App/AlYaDaGec/AlYaDaGecApp.swift`
  - `TabView`: Calculate / Saved / Settings sekmeleri.
  - `.modelContainer(for: SavedItem.self)`
- Oluştur: `App/AlYaDaGec/Models/SavedItem.swift`
- Test: `App/AlYaDaGecTests/SavedItemTests.swift`

**Arayüzler:**
- Kullanır: `CalculationResult`, `Platform`, `Decision`, `SavedRecord`
- Üretir:
  - `@Model final class SavedItem`:
    - Spec'in 5. bölümündeki alanlar. Decimal alanlar `Decimal` tipinde, `platform` ve `decision` `String` ham değer olarak saklanır.
    - `init(name: String?, barcode: String?, platform: Platform, buyPrice: Decimal, sellPrice: Decimal, shipping: Decimal, result: CalculationResult, taxRateUsed: Decimal, gstRegisteredUsed: Bool, createdAt: Date = .now)`
    - `var record: SavedRecord`
    - `var displayName: String`. Sırayla `name`, `barcode`, en sonda `"Untitled item"` döner.

- [ ] **Adım 1:** XcodeGen'i kontrol et: `which xcodegen || brew install xcodegen`. Homebrew yoksa durup kullanıcıya bildir. Yedek yol: Xcode'da elle proje oluşturup `Core` paketini eklemek.
- [ ] **Adım 2: Başarısız testleri yaz.** Testler `ModelConfiguration(isStoredInMemoryOnly: true)` ile çalışır.

| Test adı | Beklenen |
|---|---|
| `test_insertAndFetch_roundTripsValues` | Referans örnek sonucu ile kaydedilen ürün geri okunduğunda netProfit 13.90, quantity 6, decision `.buy` |
| `test_storedValuesDoNotChangeWhenSettingsChange` | Kayıt sonrası farklı ayarlarla yeni hesap yapılsa da kayıttaki `netProfit` ve `decision` aynı kalır (İnceleme Odağı 4) |
| `test_displayNameFallbacks` | name → barcode → `"Untitled item"` |
| `test_recordMapping` | `record` alanları modelle birebir aynı |

- [ ] **Adım 3:** `cd App && xcodegen generate && xcodebuild test -project AlYaDaGec.xcodeproj -scheme AlYaDaGec -destination "platform=iOS Simulator,name=$SIM" -quiet` komutunu çalıştır. Beklenen: `SavedItem` tanımlı olmadığı için derleme hatası.
- [ ] **Adım 4:** `SavedItem.swift` dosyasını ve iskelet ekranları (her sekmede başlık olan boş `View`'ler) yaz.
- [ ] **Adım 5:** Aynı komutu çalıştır. Beklenen: `** TEST SUCCEEDED **`
- [ ] **Adım 6:** Commit at: `feat(app): Xcode iskeleti, sekmeler ve SavedItem modeli`

---

### Görev 7: Hesapla ekranı

**Dosyalar:**
- Oluştur: `App/AlYaDaGec/Calculate/CalculateViewModel.swift`
- Oluştur: `App/AlYaDaGec/Calculate/CalculateView.swift`
- Oluştur: `App/AlYaDaGec/Calculate/ResultCard.swift`
- Oluştur: `App/AlYaDaGec/Settings/SettingsModel.swift`
- Test: `App/AlYaDaGecTests/CalculateViewModelTests.swift`

**Arayüzler:**
- Kullanır: `DecimalParser`, `QuantityParser`, `FeeSettings`, `FeeSettingsStore`, `ProfitCalculator`, `MoneyFormat`
- Üretir:
  - `@Observable final class SettingsModel`:
    - `init(store: FeeSettingsStore)`
    - `var settings: FeeSettings`. Her değişiklikte `store.save` çağrılır.
  - `@Observable final class CalculateViewModel`:
    - `init(settings: SettingsModel)`
    - Metin alanları: `buyText`, `sellText`, `shippingText`, `quantityText`, `name`, `barcode: String`
    - `platform: Platform` (varsayılan `.amazonCA`)
    - `var result: CalculationResult?`. Her okunduğunda güncel ayarlarla yeniden hesaplanan bir özelliktir (computed).
    - `func reset()`

**Ekran:**
- Bölüm 3.1'deki alanlar sırasıyla gösterilir. Fiyat alanlarında klavye tipi `.decimalPad`, adet alanında `.numberPad` olur. Platform seçimi `Picker(.segmented)` ile yapılır.
- `ResultCard`, sonuç `nil` iken tüm değerleri `"—"` olarak gösterir ve karar etiketi göstermez. Sonuç varsa büyük **BUY** (yeşil) ya da **PASS** (kırmızı) etiketi gösterilir. `isLoss` ise net kâr kırmızı yazılır.
- Barkod düğmesi ve Kaydet düğmesi bu görevde yer tutucudur (Görev 8 ve 9 bağlar).

- [ ] **Adım 1: Başarısız testleri yaz**

| Test adı | Beklenen |
|---|---|
| `test_emptyFields_resultNil` | Tüm alanlar boşken `result == nil` |
| `test_referenceExample_viaText` | buy `"20"`, sell `"50"`, qty `"6"`, Amazon ücreti fixed 6 ve komisyon 0.15 (Pro gibi ayarlanmış) → net 13.90, total 83.40 |
| `test_commaInput` | buy `"20,00"` → aynı sonuç (İnceleme Odağı 1) |
| `test_platformChange_recalculates` | amazonCA → kijiji geçişinde net kâr değişir ve Kijiji'nin 0 ücretiyle hesaplanır (İnceleme Odağı 3) |
| `test_settingsChange_recalculates` | Aynı view model'de `settings.province = .ab` yapılınca effectiveCost 21.00 olur (İnceleme Odağı 3) |
| `test_reset_clearsFields` | `reset()` sonrası tüm alanlar boş ve `result == nil` |

- [ ] **Adım 2:** Görev 6'daki `xcodebuild test` komutunu çalıştır. Beklenen: derleme hatası.
- [ ] **Adım 3:** View model'leri ve ekranları uygula.
- [ ] **Adım 4:** `xcodebuild test` komutunu çalıştır. Beklenen: `** TEST SUCCEEDED **`
- [ ] **Adım 5:** Uygulamayı simülatörde çalıştır, Hesapla ekranının ekran görüntüsünü al (`xcrun simctl io booted screenshot calc.png`) ve referans örneği elle girip kartın `$13.90` / `61.50%` / `BUY` gösterdiğini kontrol et.
- [ ] **Adım 6:** Commit at: `feat(app): hesapla ekranı ve anlık sonuç kartı`

---

### Görev 8: Barkod okuyucu

**Dosyalar:**
- Oluştur: `App/AlYaDaGec/Scanner/BarcodeScannerView.swift`
- Değiştir: `App/AlYaDaGec/Calculate/CalculateView.swift`

**Arayüzler:**
- Üretir:
  - `struct BarcodeScannerView: UIViewControllerRepresentable`:
    - `init(onScan: @escaping (String) -> Void)`
    - `static var isAvailable: Bool`. `DataScannerViewController.isSupported && .isAvailable` değerini döndürür.
  - Okuyucu sembolojileri: EAN-13, EAN-8, UPC-E, Code 128. İlk okunan değer gönderilir ve sayfa kapanır.

- [ ] **Adım 1:** Okuyucuyu uygula. Hesapla ekranında barkod düğmesi sadece `isAvailable` true ise görünür ve tıklanınca sayfayı (sheet) açar. Kamera izni reddedilmişse (`AVCaptureDevice.authorizationStatus(for: .video) == .denied`) sayfa yerine "Enable camera access in Settings" mesajı ve `UIApplication.openSettingsURLString` bağlantısı gösterilir.
- [ ] **Adım 2:** `xcodebuild test` komutunu çalıştır. Beklenen: `** TEST SUCCEEDED **`. Simülatörde düğme gizlidir.
- [ ] **Adım 3: Gerçek iPhone'da elle test (kullanıcı yapar)**
  - Bir ürün barkodu okut. Beklenen: barkod alanı dolar.
  - Ayarlar'dan kamera iznini kapatıp tekrar dene. Beklenen: izin mesajı görünür ve elle giriş çalışmaya devam eder.
- [ ] **Adım 4:** Commit at: `feat(app): VisionKit barkod okuyucu`

---

### Görev 9: Kaydetme ve kayıtlı ürünler

**Dosyalar:**
- Oluştur: `App/AlYaDaGec/Saved/SavedListView.swift`
- Oluştur: `App/AlYaDaGec/Saved/SavedDetailView.swift`
- Oluştur: `App/AlYaDaGec/Saved/SaveAction.swift`
- Değiştir: `App/AlYaDaGec/Calculate/CalculateView.swift`
- Test: `App/AlYaDaGecTests/SaveActionTests.swift`

**Arayüzler:**
- Kullanır: `SaveLimitPolicy`, `SavedItem`, `CalculateViewModel`, `SettingsModel`
- Üretir:
  - `enum SaveOutcome: Equatable { case saved, needsPro, nothingToSave }`
  - `enum SaveAction { static func save(from vm: CalculateViewModel, settings: FeeSettings, isPro: Bool, context: ModelContext) throws -> SaveOutcome }`
    - `isPro` parametresi Görev 11'e kadar `false` olarak verilir.

**Davranış:**
- Ekleme başarılıysa Hesapla ekranı alanları korunur ve "Saved" bildirimi gösterilir.
- `needsPro` ise Pro sayfası açılır. Görev 11'e kadar bu sayfa yer tutucudur.
- Liste `createdAt` alanına göre azalan sırada gösterilir. Kaydırarak silme, `context.delete` ile yapılır.
- Detay ekranı tüm girdileri ve sonuçları `MoneyFormat` ile gösterir.

- [ ] **Adım 1: Başarısız testleri yaz**

| Test adı | Beklenen |
|---|---|
| `test_saveWithResult_insertsItem` | Sonuç `.saved` olur ve kayıt sayısı 1 artar |
| `test_saveWithoutResult_nothingToSave` | Fiyatlar boşken sonuç `.nothingToSave`, kayıt eklenmez |
| `test_freeUser_16thSaveNeedsPro` | 15 kayıt varken ücretsiz kullanıcı → `.needsPro`, kayıt sayısı 15 kalır |
| `test_proUser_unlimited` | 15 kayıt varken Pro kullanıcı → `.saved` |
| `test_savedItemUsesCurrentTaxRate` | Kayıttaki `taxRateUsed == settings.purchaseTaxRate` ve `gstRegisteredUsed` ayarla aynı |

- [ ] **Adım 2:** `xcodebuild test` komutunu çalıştır. Beklenen: derleme hatası.
- [ ] **Adım 3:** Uygula.
- [ ] **Adım 4:** `xcodebuild test` komutunu çalıştır. Beklenen: `** TEST SUCCEEDED **`
- [ ] **Adım 5:** Commit at: `feat(app): kaydetme, liste, detay ve ücretsiz sınır`

---

### Görev 10: Ayarlar ekranı

**Dosyalar:**
- Oluştur: `App/AlYaDaGec/Settings/SettingsView.swift`
- Değiştir: `App/AlYaDaGec/Settings/SettingsModel.swift`
- Test: `App/AlYaDaGecTests/SettingsModelTests.swift`

**Arayüzler:**
- Kullanır: `FeeSettings` (setFee, setThresholds, resetFees), `FeeSettingsStore`
- Üretir (`SettingsModel` üzerine eklenir):
  - `func updateFee(_ fee: PlatformFee, for: Platform, isPro: Bool) -> FeeSettingsError?`
  - `func updateThresholds(minROI: Decimal, minProfit: Decimal) -> FeeSettingsError?`
  - `func resetFees()`

**Ekran:**
- Eyalet `Picker` ile seçilir.
- "I'm registered for GST/HST" anahtarı ve altında kısa açıklama: "Only non-recoverable tax (e.g. PST) is added to your cost."
- Minimum ROI (%) ve minimum kâr ($) alanları. ROI ekranda yüzde olarak girilir ve 100'e bölünerek saklanır.
- Her platform için komisyon (%) ve sabit ücret ($) alanları. Ücretsiz kullanıcıda kilitli alanlar kilit simgesiyle gösterilir ve dokunulunca Pro sayfası açılır.
- Geçersiz değer girilirse alan kırmızı çerçeveli olur ve değer kaydedilmez.
- "Reset to defaults" düğmesi.

- [ ] **Adım 1: Başarısız testleri yaz**

| Test adı | Beklenen |
|---|---|
| `test_updateFee_invalid_returnsErrorAndDoesNotPersist` | Hata `.invalidRate` döner; yeni bir `FeeSettingsStore(defaults: aynı suite).load()` eski değeri verir |
| `test_updateFee_valid_persists` | Geçerli değişiklik yeniden yüklemede okunur |
| `test_freeUserLockedFee_returnsRequiresPro` | Ücretsiz kullanıcının eBay değişikliği `.requiresPro` döner |
| `test_resetFees_persists` | Sıfırlama sonrası varsayılanlar kaydedilmiş olur |

- [ ] **Adım 2:** `xcodebuild test` komutunu çalıştır. Beklenen: derleme hatası.
- [ ] **Adım 3:** Uygula.
- [ ] **Adım 4:** `xcodebuild test` komutunu çalıştır. Beklenen: `** TEST SUCCEEDED **`
- [ ] **Adım 5:** Commit at: `feat(app): ayarlar ekranı`

---

### Görev 11: Pro abonelik, ödeme ekranı ve CSV paylaşımı

**Dosyalar:**
- Oluştur: `App/AlYaDaGec/Pro/ProStore.swift`
- Oluştur: `App/AlYaDaGec/Pro/PaywallView.swift`
- Oluştur: `App/AlYaDaGec/Pro/Products.storekit`
  - Abonelik grubu `pro`.
  - `pro.monthly` aylık 4,99 CAD; `pro.yearly` yıllık 29,99 CAD. Bunlar başlangıç fiyatlarıdır ve App Store Connect'te değiştirilebilir.
- Değiştir: `App/project.yml` (scheme'e StoreKit yapılandırma dosyası eklenir)
- Değiştir: `SaveAction` çağrıları, `SettingsView`, `SavedListView`
- Test: `App/AlYaDaGecTests/ProStoreTests.swift`

**Arayüzler:**
- Kullanır: `CSVExporter`, `SavedItem.record`
- Üretir:
  - `@MainActor @Observable final class ProStore`:
    - `static let productIDs = ["pro.monthly", "pro.yearly"]`
    - `private(set) var products: [Product]`
    - `private(set) var isPro: Bool`
    - `func loadProducts() async`
    - `func purchase(_ product: Product) async -> PurchaseOutcome`
    - `func restore() async`
    - `func refreshEntitlements() async`. Uygulama açılışında çağrılır ve arka planda `Transaction.updates` akışı dinlenir.
  - `enum PurchaseOutcome: Equatable { case purchased, cancelled, pending, failed(String) }`

**Ekran ve bağlantılar:**
- `PaywallView`:
  - Bölüm 3.4'teki ücretsiz/Pro karşılaştırma tablosu.
  - İki ürün; fiyatlar `product.displayPrice` ile gösterilir.
  - "Restore Purchases" düğmesi.
  - Terms of Use (Apple standart EULA) ve Privacy Policy bağlantıları.
  - Hata durumunda `failed(mesaj)` uyarısı gösterilir ve ücretsiz mod devam eder.
- `isPro` değeri `SaveAction`'a ve Ayarlar'daki kilitlere bağlanır.
- Kayıtlı ürünler ekranında, Pro ise `ShareLink` ile `CSVExporter.export` çıktısı `buy-or-pass-export.csv` adıyla paylaşılır. Değilse Pro sayfası açılır.

- [ ] **Adım 1: Başarısız testleri yaz.** Testler `SKTestSession(configurationFileNamed: "Products")` ile çalışır.

| Test adı | Beklenen |
|---|---|
| `test_loadProducts_returnsBoth` | İki ürün yüklenir |
| `test_purchaseMonthly_setsIsPro` | Aylık satın alma sonrası `isPro == true` |
| `test_failedPurchase_staysFree` | `session.failTransactionsEnabled = true` iken sonuç `.failed`, `isPro == false` |
| `test_restoreAfterClear_restoresPro` | Satın alma sonrası durum temizlenip `restore()` çağrılınca `isPro` yeniden true |

- [ ] **Adım 2:** `xcodegen generate && xcodebuild test ...` komutunu çalıştır. Beklenen: derleme hatası.
- [ ] **Adım 3:** Uygula.
- [ ] **Adım 4:** `xcodebuild test` komutunu çalıştır. Beklenen: `** TEST SUCCEEDED **`
- [ ] **Adım 5:** Simülatörde elle kontrol et:
  - 15 kayıt sonrası Kaydet düğmesi Pro sayfasını açar.
  - Satın alma sonrası 16. kayıt yapılabilir.
  - CSV paylaşma sayfası açılır.
  - Her adımın ekran görüntüsünü al.
- [ ] **Adım 6:** Commit at: `feat(app): StoreKit 2 Pro abonelik, ödeme ekranı ve CSV paylaşımı`

---

### Görev 12: Yayına hazırlık

**Dosyalar:**
- Oluştur: `docs/privacy-policy.html`
  - Veri toplanmadığını, verilerin cihazda kaldığını ve kameranın sadece barkod için kullanıldığını açıklayan sade bir sayfa.
- Oluştur: `docs/app-store-listing.md`
  - İngilizce ve Fransızca: ad, alt başlık, açıklama, anahtar kelimeler.
- Oluştur: `App/AlYaDaGec/Assets.xcassets/AppIcon.appiconset/` (1024×1024 simge)
- Değiştir: `App/project.yml` (gerçek bundle id ve team id)

- [ ] **Adım 1:** App Store'da `Buy or Pass` adının uygun olup olmadığını araştır. Ad alınmışsa kullanıcıya iki alternatif ad öner ve seçimini bekle.
- [ ] **Adım 2:** Gizlilik sayfasını, mağaza metinlerini ve simgeyi hazırla. Simge, uygulamanın renkleriyle özgün bir "✓ / ✕" fiyat etiketi tasarımı olur.
- [ ] **Adım 3:** `xcodebuild test` ve `cd Core && swift test` komutlarını çalıştır. Beklenen: ikisinde de tüm testler geçer.
- [ ] **Adım 4:** Kullanıcıya yapılacaklar listesi ver. Bu adımlar kullanıcının hesabında yapılır; ödeme ve hesap işlemlerini kullanıcı kendisi yapar:
  - Apple Developer hesabını aç (yıllık 99 USD).
  - App Store Connect'te uygulamayı ve `pro.monthly` / `pro.yearly` aboneliklerini tanımla.
  - Gizlilik sayfasını yayınla ve bağlantısını gir.
  - Xcode'da Archive alıp TestFlight'a yükle.
- [ ] **Adım 5:** Commit at: `chore: yayın materyalleri`
