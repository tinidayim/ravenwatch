# Ravenwatch

Ayrı saatlerde oynayan arkadaşlar için WoW: Forever addon'u. Oyuna her girdiğinde, sen yokken arkadaşlarının ne yaptığını görürsün: kaç seviye atladılar, hangi bossları devirdiler, nerede öldüler, ne kazandılar, şu an neredeler.

İsim, Odin'in iki kuzgunundan geliyor. Bu kuzgunlar her gün dünyayı dolaşıp olup biteni Odin'e anlatır:

| Parça | Ne yapar |
| --- | --- |
| **Ravenwatch** | Oyundaki addon. Senin başına gelenleri kaydeder, arkadaşlarınınkileri gösterir. |
| **Huginn** | Bilgisayarında arka planda çalışan küçük bir uygulama. Oyundan çıkınca kayıtlarını ortak klasöre götürür, arkadaşlarının kayıtlarını oyuna getirir. |
| **Ravenwatch_Muninn** | Huginn'in otomatik yazdığı küçük bir veri addon'u. Arkadaşlarının haberlerini taşır, sen dokunmazsın. |

```
Sen oyundan çıkarsın ─▶ Huginn kaydını ortak klasöre koyar ─▶ Google Drive / Dropbox eşitler
Arkadaşın oyuna girer ◀─ Ravenwatch_Muninn'i okur ◀─ Onun Huginn'i Muninn'i yazmıştır
```

Addon internete çıkmaz. Huginn oyuna dokunmaz, yalnızca addon'un kayıt dosyasını okur ve bir veri dosyası yazar. Yazdığı dosyada yalnızca veri vardır, kod yoktur. Bir arkadaşının dosyası senin oyununda hiçbir şey çalıştıramaz.

## Kurulum (her arkadaş için)

### 1. Ortak klasör (bir kişi bir kez yapar)

Google Drive'da (ya da Dropbox, OneDrive) `Ravenwatch` adında bir klasör aç ve diğer ikisiyle düzenleme izniyle paylaş. Herkesin bilgisayarında Google Drive masaüstü uygulaması kurulu olmalı, klasör bilgisayarda normal bir klasör gibi görünmeli.

### 2. Addon

1. Bu reponun **Releases** sayfasından en yeni `Ravenwatch-vX.Y.Z.zip` dosyasını indir.
2. Zip'in içindeki `Ravenwatch` klasörünü şuraya kopyala:
   - Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   - Mac: `/Applications/World of Warcraft/_forever_/Interface/AddOns/`

CurseForge'da yayınlandıktan sonra CurseForge uygulamasıyla da kurulabilir.

### 3. Huginn

1. Aynı Releases sayfasından işletim sistemine uygun Huginn dosyasını indir:
   - Windows: `Huginn-…-windows-amd64.zip`
   - Mac (M1/M2/M3/M4): `Huginn-…-darwin-arm64.zip`
   - Mac (Intel): `Huginn-…-darwin-amd64.zip`
2. Zip'i aç ve Huginn'i çalıştır. İlk açılışta üç soru sorar:
   - **Adın:** Arkadaşlarının seni göreceği isim. Örnek: `Kaan`. Üçünüzün adı farklı olmalı.
   - **WoW Forever klasörü:** İçinde `Interface` ve `WTF` klasörleri olan klasör. Huginn çoğu zaman kendisi bulur, Enter'a basman yeter.
   - **Ortak klasör:** 1. adımdaki klasörün bilgisayardaki yolu.
3. Pencereyi küçült ve açık bırak. Ayarları değiştirmek istersen `huginn -setup` ile çalıştır.

**Mac'te ilk açılış:** Uygulama imzasız olduğu için macOS engelleyebilir. Terminal'de bir kez şunu çalıştır:

```bash
xattr -d com.apple.quarantine ~/Downloads/huginn
```

**Windows'ta ilk açılış:** "Windows bilgisayarınızı korudu" uyarısı çıkarsa *Ek bilgi → Yine de çalıştır*.

**Her açılışta kendiliğinden başlasın:** Windows'ta `huginn.exe` kısayolunu `Win+R → shell:startup` klasörüne koy. Mac'te *Sistem Ayarları → Genel → Giriş Öğeleri*'ne ekle.

> Huginn'i WoW'dan **önce** bir kez çalıştır. WoW addon listesini yalnızca açılırken okur. `Ravenwatch_Muninn` klasörü oyun açıkken oluşursa, oyunu bir kez kapatıp açman gerekir.

## Oyunda

| Komut | Ne yapar |
| --- | --- |
| `/ravenwatch` veya `/rwatch` | Pencereyi açar ya da kapatır. Oyunda varsa minimap addon menüsünde de bulunur. |
| `/ravenwatch away` | "Sen yokken" özetini yeniden gösterir. |
| `/ravenwatch lang tr` | Dili değiştirir. Pencerenin sağ üstünde dil menüsü de var. |

Diller: English, Deutsch, Français, Español, Português, Italiano, Русский, 한국어, 简体中文, 繁體中文, Türkçe. Addon başlangıçta oyunun dilini kullanır. WoW'un Türkçe istemcisi olmadığı için Türkçe'yi bir kez elle seçmen gerekir.

Arkadaşlarının yeni haberleri oyuna girişte ya da `/reload` sonrasında görünür.

## Geliştirme

```bash
cd huginn && go test ./...   # Huginn testleri
lua tests/smoke.lua          # addon, sahte bir WoW ortamında
./tests/e2e.sh               # iki oyuncu, gerçek Huginn, gerçek addon
```

Sürüm çıkarmak için `CHANGELOG.md`'yi güncelle, sonra bir etiket gönder:

```bash
git tag v0.1.0 && git push origin v0.1.0
```

GitHub Actions addon zip'ini ve dört Huginn sürümünü Releases sayfasına koyar. `CF_API_KEY` tanımlıysa addon'u CurseForge'a da yükler.

### CurseForge'a bağlamak (bir kez)

1. CurseForge'da yeni bir WoW projesi aç (Ravenwatch). Açıklama için `CURSEFORGE.md`'yi kullan.
2. Proje numarasını `Ravenwatch.toc` dosyasına ekle: `## X-Curse-Project-ID: 123456`
3. https://legacy.curseforge.com/account/api-tokens adresinden bir API anahtarı al. GitHub'da *Settings → Secrets and variables → Actions* altına `CF_API_KEY` adıyla ekle.

## Henüz oyunda doğrulanmayanlar

Bu sürüm oyunun içinde denenmedi. İlk akşam şunlara bakılmalı:

- **Arayüz numarası:** `Ravenwatch.toc` içindeki `## Interface: 16001`, Forever'ın 1.60.1 sürüm numarasından tahmin edildi. Oyunda `/dump select(4, GetBuildInfo())` yazıp çıkan sayıyı buraya koy. Numara tutmazsa addon listesinde "Load out of date AddOns" kutusunu işaretlemek de çalışır.
- **AddOns klasörü:** Klasörün adı `_forever_` değilse README'deki yolları düzelt.
- **Türkçe karakterler:** WoW'un fontunda `ş, ğ, ı` harfleri yoksa kutucuk görünür. Öyleyse haber ver, düzeltilir.
- **Boss olayları:** Boss öldürme kaydı `ENCOUNTER_END` olayına dayanıyor. Forever'da bu olayın gizli değer döndürüp döndürmediği bilinmiyor.
