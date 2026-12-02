# Canlı TV — CarPlay Uygulaması

Kendi iPhone'unuzda çalışan, aracın ekranında **canlı TV kanalları** oynatan
bir CarPlay ses uygulaması.

## Ne yapar

- **CarPlay ekranında** gruplanmış kanal listesi (Ulusal, Haber, Spor, Çocuk, …)
- Seçilen kanalı **HLS** üzerinden oynatır
- **Sistem medya kontrolleri**: CarPlay ekranından play/pause, ekran kilidinden
  ve kulaklıktan da kumanda
- Araç ekranında **"şu an oynatılıyor"** kartı (kanal adı + grup)
- iPhone'da açılan uygulamada tam kanal listesi + oynatma durumu

## Kanal kaynakları

Uygulama iki katmanlıdır:

1. **Uzak M3U listeleri** (sırayla denenir):
   - `turkiye-iptv-m3u-m3u8` — günlük güncellenen Türkiye kanalları (TRT, ATV, Kanal 7, Show TV, NTV, …)
   - `i.mjh.nz` uluslararası liste
2. **Gömülü yedek liste** (`LocalChannels.swift`) — 50 kanal, internetsiz de çalışır

> Not: Bu liste TiViBu kanal yelpazesini yansıtır. Yayın akışları
> **yayıncıların kamuya açık HLS adreslerinden** alınır; TiViBu'nun şifreli
> yayınları kopyalanmaz.

## Gereksinimler

| Gereksinim | Durum |
|---|---|
| macOS + Xcode 15+ | Derleme için zorunlu (CarPlay Simulator yalnızca macOS'ta) |
| iPhone (iOS 17+) | Çalıştırma için |
| Ücretsiz Apple ID | Xcode'da imzalama için yeterli |
| **Apple Developer Program (99 $/yıl)** | **CarPlay entitlement'i için zorunlu** |
| CarPlay destekli araç | Fiat Doblo 2025 ✅ (Apple'ın desteklenen araç listesinde) |

## Adım 1 — CarPlay entitlement başvurusu

CarPlay uygulaması Apple'ın onayı olmadan çalışmaz.

1. https://developer.apple.com/contact/carplay adresinden başvuru yapın
2. Kategori: **Audio** (`com.apple.developer.carplay-audio`)
3. **CarPlay Entitlement Addendum** sözleşmesini kabul edin
4. Apple incelemesi (günler–haftalar sürebilir)

Entitlement verildikten sonra `CarPlayTV/CarPlayTV.entitlements` dosyasındaki
anahtar otomatik olarak hesabınıza eklenir.

## Adım 2 — Derleme

### Xcode ile (macOS)

```bash
git clone <repo>
cd CarPlayTV
open CarPlayTV.xcodeproj
```

1. **Signing & Capabilities** → ekip olarak kendi Apple ID'nizi seçin
2. **Bundle Identifier**'ı kendi benzersiz kimliğinizle değiştirin
   (varsayılan: `com.aytek.carplaytv`)
3. Bir iPhone simülatörü seçin ve **⌘R** ile çalıştırın

### CarPlay Simulator (test)

1. Xcode → **Window → Devices and Simulators**
2. **CarPlay Simulator**'ı açın (Xcode 27'de Device Hub içinde)
3. iPhone'u **USB kablosuyla** Mac'e bağlayın
4. Simulator'da **Pair** → iPhone'da **Allow** deyin

### GitHub Actions (bulut CI)

Depoda `.github/workflows/ios-build.yml` hazır. Depoyu GitHub'a yükleyin:

```bash
git init
git add .
git commit -m "CarPlayTV ilk sürüm"
git branch -M main
git remote add origin <repo-url>
git push -u origin main
```

Actions sekmesinden derleme durumunu izleyebilirsiniz.

## Adım 3 — Araçta kullanım

1. iPhone'u aracın USB portuna bağlayın
2. Araç ekranında **CarPlay** uygulaması belirir
3. iPhone'da **"Allow CarPlay"** onayını verin
4. Kanal listesinden bir kanal seçin → araç ekranında oynar

Kablosuz CarPlay için aracın ekranındaki **Bluetooth + Wi-Fi** eşleştirmesini
kullanın; aynı Apple ID hesabı gerekir.

## Proje yapısı

```
CarPlayTV/
├── CarPlayTV/
│   ├── CarPlayTVApp.swift          @main giriş noktası
│   ├── SceneDelegate.swift         CarPlay scene bağlantısı
│   ├── ContentView.swift           iPhone arayüzü
│   ├── Models/
│   │   ├── Channel.swift           Kanal modeli + gruplama
│   │   ├── ChannelStore.swift       Liste yükleme (uzak → gömülü)
│   │   ├── M3UParser.swift          M3U ayrıştırıcı
│   │   └── LocalChannels.swift      50 kanal gömülü yedek
│   ├── Player/
│   │   └── StreamPlayer.swift       AVPlayer + medya kontrolleri
│   ├── Views/
│   │   ├── ChannelListScene.swift   CPListTemplate
│   │   └── NowPlayingScene.swift    CPNowPlayingTemplate
│   └── Resources/Assets.xcassets
├── CarPlayTV.xcodeproj/
└── .github/workflows/ios-build.yml
```

## Sınırlar (Apple mimarisi)

CarPlay bir **launcher değildir**; araç ekranı iPhone'da çalışan uygulamanın
CarPlay şablonlarını render eder. Bu nedenle:

- **Netflix doğrudan gösterilemez.** Netflix'in halka açık API'si 2014'te
  kapatıldı ve FairPlay DRM lisansı içerik sağlayıcısına özeldir. Araç
  ekranında Netflix izlemek isteyenler için **Carvia** (App Store) araç
  ekranında tarayıcı açıyor.
- **Video görüntüsü yok.** Yalnızca ses kategorisi entitlement'ıyla araç
  ekranında video oynatılamaz (`CPSessionConfiguration.supportsVideoPlayback`).
- **Netflix'i doğrudan göstermek** yerine, aracın ekranında bir tarayıcı
  (Carvia) veya bir AI box (Carlinkit vb.) kullanmak gerçekçi yoldur.

## Sık karşılaşılan sorunlar

**CarPlay uygulamam araçta görünmüyor**
→ Entitlement onaylanmamış olabilir. developer.apple.com/account →
Certificates, IDs & Profiles → App ID → CarPlay capability açık mı kontrol edin.

**Yayın açılmıyor / "Yayın Hatası"**
→ Yayın adresi geçersiz veya coğrafi kısıtlamalı. Uygulama hatayı
Now Playing ekranında gösterir. Farklı kanal deneyin.

**CarPlay Simulator iPhone'u görmüyor**
→ iPhone kilitli olmamalı ve **USB veri kablosu** (şarj kablosu değil) kullanılmalı.

**Liste boş**
→ İnternet yoksa uygulama gömülü 50 kanala düşer. "Durum" bölümünde
hangi kaynağın kullanıldığını görürsünüz.
