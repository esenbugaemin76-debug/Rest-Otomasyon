# 🍽️ Restoran Otomasyonu — Garson Ekranı (WinForms)

Masa numarasına tıklayarak sipariş alınan, ürünlerin teslim edildiği, hesabın kapatıldığı
**garson odaklı POS arayüzü**. C# WinForms (.NET Framework 4.8) + MSSQL (`RestoranOtomasyon`).

- Tüm veri işlemleri **stored procedure** üzerinden yürür (`sp_MasaHaritasi`, `sp_Siparisler_Ekle`, `sp_AyinCalisani` …).
- Ana ekran **masa kartlarıdır**: masaya tıklamadan önce dolu/boş, teslim durumu, sipariş saati, garson ve tutar görünür.
- Yönetim ekranları (10 tablo CRUD, işlem günlükleri, **Ayın Çalışanı**) yalnızca **patron modunda** açılır.

![Garson ana ekranı](Docs/01-ana-ekran.png)

---

## 📸 Ekran Görüntüleri (`Docs/`)

| Dosya | Ekran |
|-------|-------|
| `Docs/01-ana-ekran.png` | Garson ana ekranı — masa kartları, özet çipler, aktif garson seçimi |
| `Docs/02-masa-siparis.png` | Masa sipariş ekranı — menü paneli, adisyon satırları, indirim, hesabı kapat |
| `Docs/03-patron-giris.png` | Patron girişi (şifre) penceresi |
| `Docs/04-ayin-calisani.png` | Ayın Çalışanı raporu (yalnızca patron modu) |
| `Docs/08-ana-ekran-patron.png` | Ana ekranın patron modundaki görünümü |
| `Docs/05-yonetim-paneli.png` | Yönetim Paneli — tablo ekranlarına giriş, bağlantı testi, günlükler |
| `Docs/06-garsonlar.png` | Garsonlar yönetim ekranı (yeni tablo) |
| `Docs/07-siparisler.png` | Siparişler CRUD ekranı (garson sütunu ile) |
| `Docs/09-islem-loglari.png` | İşlem Günlükleri (trigger denetim kayıtları) |

---

## ✨ Özellikler

### 1) Garson ana ekranı (masa haritası)
- 13 masa **bölümlere göre** listelenir: **Salon** (A1–A5), **Bahçe** (B1–B4), **Teras** (T1–T4).
- Üstte 4 özet çip: **Boş masa**, **Dolu masa**, **Bekleyen sipariş (ürün)**, **Açık hesap toplamı**.
- Her masa kartında:
  - **DOLU / BOŞ** etiketi, masa no, bölüm ve kapasite,
  - servis durumu: `• N ürün bekliyor` / `✓ Tümü teslim edildi` / `• Henüz sipariş yok` (boş masada `Masa boş`),
  - sipariş alınma zamanı (`Sipariş: HH:mm`; sipariş yoksa `Açılış: HH:mm`),
  - **Garson** adları (o adisyona sipariş girmiş garsonlar, virgülle),
  - sağ altta net **tutar** ve ürün adedi.
- Masaya tıklayınca **Masa Sipariş Ekranı** açılır; kapatınca liste otomatik yenilenir.
- Sağ üstte **Aktif Garson** listesi: seçilen garson her yeni siparişte `Siparisler.GarsonID` olarak kaydedilir ve son seçim hatırlanır.
- **F5** = yenile · sağ tık / basılı tutma yok, tek tıkla çalışır.

### 2) Masa sipariş ekranı
- **Sol panel (menü):** arama kutusu ve kategori çipleri (Tümü + kategoriler); bir ürüne tıklamak adisyona **1 adet** ekler. Boş masada ilk ürün eklenince adisyon otomatik açılır (`sp_Adisyonlar_Ekle`, adisyon no otomatik `AD-010xx`).
- **Sağ panel (adisyon):**
  - adisyon no, `AÇIK / YENİ` etiketi, açılış zamanı, müşteri (isteğe bağlı seçim) ve güncel indirim oranı,
  - sipariş satırları: ürün adı, `adet × birim fiyat · garson`, satır tutarı, durum etiketi (**Hazırlanıyor / Teslim edildi / İptal**),
  - satır başına `[−] [adet] [+]`, **Teslim Et / Geri Al** ve **Sil** düğmeleri,
  - **Ara Toplam**, **İndirim %** (0–100, 5'er adım) + **Uygula**, **GENEL TOPLAM**,
  - **Hesabı Kapat**: bekleyen ürün varsa uyarır, onay sonrası adisyon `Kapalı` olur ve ekran kapanır; ana ekranda durum çubuğunda kapanan hesabın özeti gösterilir.
- **Klavye:** `F5` yenile · `Esc` aramayı temizler / ekranı kapatır.
- İş kuralları veritabanında korunur: kapalı adisyona sipariş eklenemez, adisyon başka masaya taşınamaz, bir masada yalnızca bir açık adisyon olabilir.

### 3) Garson kaydı ve “Ayın Çalışanı”
- Her sipariş satırı, eklendiği andaki **aktif garson** ile kaydedilir (`Siparisler.GarsonID → Garsonlar`).
- Garson sonradan değiştirilse bile **ilk siparişi alan garson korunur** (`sp_Siparisler_Guncelle` `GarsonID`'yi değiştirmez).
- Pasif garsona yeni sipariş yazılamaz (`sp_Siparisler_Ekle` hata `52708`).
- **Ayın Çalışanı** (`sp_AyinCalisani @Yil, @Ay`): seçilen ayda en çok sipariş satırı alan garson; eşitlikte sırasıyla toplam ürün adedi, ciro ve ada göre sıralanır. Form ay seçici, kazanan kartı ve tüm garsonların sıralamasını gösterir.
- Örnek veri setinde (Aralık 2026): **Ayşe Demir** — 18 sipariş satırı · 39 ürün · ₺4.215,00 ciro.

![Masa sipariş ekranı](Docs/02-masa-siparis.png)

### 4) Patron modu
- Ana ekrandaki **Patron Girişi** düğmesi şifre sorar (varsayılan **`1234`**).
- Şifre doğruysa üst çubukta `PATRON MODU` rozeti ile **Yönetim Paneli**, **Ayın Çalışanı** ve **Patron Modunu Kapat** düğmeleri görünür.
- Garsonlar bu düğmeleri görmez; **Ayın Çalışanı** raporu ve yönetim ekranları yalnızca patron modunda erişilebilir.
- **Patron Modunu Kapat** yönetim düğmelerini gizler. Uygulama her açılışta normal (garson) modda başlar.

### 5) Yönetim Paneli (eski ana ekran)
- Özet kartlar (aktif masa, açık adisyon, satıştaki menü, sipariş satırı), **Bağlantı Testi**, **İşlem Günlükleri**, **Yenile**.
- **10 tablo ekranı**: Müşteriler, Kategoriler, Menüler, Masalar, Adisyonlar, Siparişler, Tedarikçiler, Tedarikçi Menüleri, İşlem Günlükleri ve **Garsonlar**.
- Her ekran ekle / listele / güncelle / sil işlemlerini stored procedure ile yapar; Siparişler ekranında **Trigger Günlüğü** paneli ve kapalı adisyona yazma denemeleri (trigger testleri) korunmuştur.

---

## 🚀 Kurulum ve Çalıştırma

### 1. Veritabanı
Proje kökündeki tek dosyalık kurulumu çalıştırın (tabloları silip yeniden kurar, örnek verileri yükler):

```bat
sqlcmd -S "(localdb)\MSSQLLocalDB" -E -f 65001 -b -I -i "Kurulum\99_Tam_Kurulum.sql"
```

veya SSMS'te `Kurulum/99_Tam_Kurulum.sql` dosyasını açıp **F5**.
Ayrıntılar ve diğer kurulum yöntemleri için kök `README.md` → Bölüm 9.

### 2. Bağlantı ayarı — `App.config`
```xml
<connectionStrings>
  <add name="RestoranDb"
       connectionString="Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=RestoranOtomasyon;Integrated Security=True;Connect Timeout=15;MultipleActiveResultSets=True"
       providerName="System.Data.SqlClient" />
</connectionStrings>
```
- SQL Express için: `Data Source=.\SQLEXPRESS;...`
- SQL kimlik doğrulaması için: `User ID=...;Password=...`

### 3. Patron şifresi — `App.config`
```xml
<appSettings>
  <add key="PatronSifresi" value="1234" />
</appSettings>
```
Varsayılan şifre **1234**'tür; buradan değiştirebilirsiniz. (Düz metin bir uygulama ayarıdır;
yalnızca ekranları gizlemek içindir, güvenlik sınırı değildir.)

### 4. Derleme ve çalıştırma
- **Visual Studio 2022:** `RestoranOtomasyon.sln` → F5.
- **MSBuild (komut satırı):**
  ```bat
  msbuild "RestoranOtomasyon.sln" /p:Configuration=Debug
  "RestoranOtomasyonApp\bin\Debug\RestoranOtomasyonApp.exe"
  ```
- Gereksinim: .NET Framework 4.8 Developer Pack, SQL Server (LocalDB / Express / Standard).

---

## 🖱️ Kullanım Akışı

### Garson
1. Uygulamayı açın; sağ üstteki **Aktif Garson** listesinden kendinizi seçin.
2. Masaya tıklayın (boş masada `+ Yeni Adisyon`).
3. Sol menüden ürünlere tıklayarak ekleyin; adet için `[−] / [+]` kullanın.
4. Ürün hazır olunca **Teslim Et** (gerekirse **Geri Al**), yanlış satır için **Sil**.
5. Gerekirse müşteri seçin, indirim oranını yazıp **Uygula**'ya basın.
6. **Hesabı Kapat** → onay → masa boşalır, ana ekran güncellenir.

### Patron
1. Ana ekranda **Patron Girişi** → şifre (`1234`) → **Giriş**.
2. **Ayın Çalışanı** ile dönem seçip sıralamayı görün.
3. **Yönetim Paneli** → ilgili tablo ekranı (ör. **Garsonlar**'dan yeni garson ekleyin veya pasif alın).
4. İşiniz bitince **Patron Modunu Kapat**.

### Komut satırı parametreleri
| Parametre | Açıklama |
|-----------|----------|
| *(yok)* | Garson ana ekranı (masa kartları) |
| `--masa A5` | Doğrudan o masanın sipariş ekranı (son/ilk aktif garson otomatik yüklenir) |
| `--patron` | Ana ekranı patron modunda aç (şifre sormaz; sunum kolaylığı) |
| `--ayin` / `--ayin-calisani` | Patron şifresini sorar, **Ayın Çalışanı** ekranını açar |
| `--yonetim` | Patron şifresini sorar, **Yönetim Paneli**'ni açar |
| `--loglar [tablo]` | İşlem Günlükleri ekranı (isteğe bağlı tablo filtresi) |
| `--ekran Adisyonlar` / `-e Siparisler` / `--ekran=Garsonlar` | İlgili tablo ekranını doğrudan açar (patron şifresi sormaz) |

---

## 🗃️ Veritabanı Tarafında Eklenenler

| Nesne | Açıklama |
|-------|----------|
| `Garsonlar` tablosu | `GarsonID` (PK, identity), `AdSoyad` (UNIQUE), `AktifMi` (varsayılan 1), `KayitTarihi` |
| `Siparisler.GarsonID` | Siparişi alan garson (NULL olabilir, `FK → Garsonlar`); `sp_Siparisler_Guncelle` bu alanı değiştirmez |
| `IX_Siparisler_Garson_Tarih` | `(GarsonID, SiparisTarihi)` filtreli index — ayın çalışanı ve garson raporları için |
| `sp_Garsonlar_Ekle / Listele / Guncelle / Sil` | Garson CRUD (hata kodları `52801`–`52804`; siparişi olan garson silinemez, pasif yapılır) |
| `sp_MasaHaritasi` | Tek çağrıda 13 masa için durum, adisyon, tutarlar, bekleyen/teslim edilen adet, garson listesi, servis durumu |
| `sp_AyinCalisani` | `@Yil, @Ay` ile garson sıralaması ve ayın çalışanı |
| `sp_Siparisler_Ekle` | Yeni `@GarsonID INT = NULL` parametresi (pasif/olmayan garson → hata `52708`) |
| `sp_Siparisler_Listele` | Sonuçlara `GarsonID`, `GarsonAdSoyad` eklendi; isteğe bağlı `@GarsonID` filtresi |

Güncel nesne sayıları: **10 tablo · 42 stored procedure · 16 adlandırılmış index · 13 view · 10 trigger**.
Örnek veri: 4 garson (Ayşe Demir, Mehmet Kaya, Zeynep Çelik, Emre Şahin), 13 masa, 12 adisyon, 36 sipariş.
Açık adisyonların (A5, T3, B4) açılış zamanları kurulum anına göre hesaplanır; böylece hesap kapatma her saatte tarih kısıtına (`CK_Adisyonlar_Tarih`) uyar.

---

## 🧱 Proje Yapısı

```
RestoranOtomasyonApp/
├── Program.cs                 ← başlangıç ekranı + komut satırı parametreleri
├── App.config                 ← RestoranDb bağlantısı, PatronSifresi
├── UI/
│   ├── MainForm.cs            ← garson ana ekranı (masa kartları)
│   ├── YonetimForm.cs         ← yönetim paneli (eski ana ekran)
│   ├── Theme.cs               ← renk, yazı tipi, ikon, ortak kontroller
│   └── ScreenAttribute.cs     ← [Screen] ekran kayıt özniteliği
├── Forms/
│   ├── MasaSiparisForm.cs     ← masa sipariş ekranı (modal)
│   ├── PatronGirisForm.cs     ← patron şifre penceresi
│   ├── AyinCalisaniForm.cs    ← ayın çalışanı raporu
│   ├── CrudForm.cs            ← tüm tablolar için ortak CRUD ekranı
│   ├── GarsonlarForm.cs       ← Garsonlar ekranı
│   ├── LogForm.cs             ← işlem günlükleri ekranı
│   └── … (Kategoriler, Menuler, Musteriler, Masalar, Adisyonlar, Siparisler, Tedarikciler, TedarikciMenuler, IslemLoglari, Garsonlar)
├── Data/
│   ├── Db.cs                  ← SqlClient yardımcıları (SP çağrıları)
│   ├── PosRepository.cs       ← masa/sipariş/garson/ayın çalışanı SP sarmalayıcıları
│   ├── Session.cs             ← aktif garson, patron modu, şifre, oturum dosyası
│   └── LookupLoader.cs        ← ComboBox veri kaynakları
├── Models/
│   ├── PosModels.cs           ← MasaOzet, AdisyonBaslik, SiparisSatir, Garson, GarsonPerformans …
│   ├── TableConfigs.cs        ← tablo ekranı tanımları
│   └── CrudConfig.cs
└── Docs/                      ← ekran görüntüleri
```

### Oturum dosyası
Son seçilen garsonun ID'si `%LOCALAPPDATA%\RestoranOtomasyonApp\oturum.txt` dosyasında tutulur
(silmek zararsızdır; ilk aktif garson seçilir). Patron modu hiçbir yere kaydedilmez.

---

## 🛠️ Sorun Giderme

| Belirti | Çözüm |
|---------|-------|
| “Veritabanına ulaşılamadı” | `App.config` bağlantı dizesini ve SQL Server / LocalDB'nin çalıştığını kontrol edin; `Kurulum\99_Tam_Kurulum.sql` çalıştırın. |
| “Siparişi kaydedebilmek için aktif garson seçili olmalı” | Masalara dönüp sağ üstteki **Aktif Garson** listesinden garson seçin. |
| “Garson kaydı yok” | Patron Girişi → Yönetim Paneli → **Garsonlar** → yeni garson ekleyin. |
| Patron şifresi hatırlanmıyor | `App.config` → `appSettings` → `PatronSifresi` (varsayılan `1234`). |
| “Hesabı Kapat” tarih hatası veriyordu | Kurulum dosyası günceldir; `Kurulum\99_Tam_Kurulum.sql` ile yeniden kurun. |
| Tablo ekranında değişiklik görünmüyor | **Yenile** / `F5`. |
| Ekran küçük görünüyor | Ana ekran 1380×880, sipariş ekranı 1320×860 açılır; önerilen çözünürlük 1920×1080. |

---

## 📤 GitHub'a Yükleme (kısa not)

Proje klasöründe Git kurulu değilse önce [Git for Windows](https://git-scm.com/download/win) kurun.
Kök dizinde `.gitignore` dosyası hazırdır (`bin/`, `obj/`, `.vs/`, `*.user`, `*.suo` hariç tutulur).

```bat
git init
git add .
git commit -m "Restoran otomasyonu: garson ekranı, ayın çalışanı ve MSSQL projesi"
git branch -M main
git remote add origin https://github.com/<kullanici>/<depo>.git
git push -u origin main
```

Git komutu kullanmak istemiyorsanız **GitHub Desktop** → *Add local repository* → *Publish repository*.
