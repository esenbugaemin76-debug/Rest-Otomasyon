# 🍽️ Restoran Satış Otomasyonu — MSSQL Veritabanı Projesi

> **Veritabanı:** `RestoranOtomasyon` · **Platform:** Microsoft SQL Server (T-SQL) · **Normalizasyon:** 3N (3. Normal Form)
> **Uygulama:** `RestoranOtomasyonApp` — C# WinForms (.NET Framework 4.8) garson ekranı
> **Son Güncelleme:** 18.12.2026

Bu doküman projenin **canlı takip dosyasıdır**. Her aşama tamamlandığında aşağıdaki
**Durum Tablosu** ve ilgili bölümdeki kutucuklar anlık olarak güncellenir.

---

## 📌 1. Proje Özeti

Restoranların masa/adisyon, sipariş, menü, müşteri ve tedarikçi süreçlerini yöneten
ilişkisel bir MSSQL veritabanı. Projede;

- 10 ilişkili tablo (3N normalizasyon) — garson takibi için `Garsonlar` dahil,
- 9 tablonun 4'er CRUD **Stored Procedure**'ü (36 SP) + `Garsonlar` (4 SP) + masa haritası
  (`sp_MasaHaritasi`) + ayın çalışanı (`sp_AyinCalisani`) → **42 SP**,
- 3 tabloda INSERT / UPDATE / DELETE **trigger**'ları (Menüler, Adisyonlar, Siparişler) → **9 trigger**,
- Müşteriler tablosunda **INSTEAD OF DELETE** trigger'ı (soft delete) → **1 trigger**,
- PK dışında **16 adlandırılmış arama index'i** (15 `IX_` + 1 filtreli unique `UX_`) ve UNIQUE kısıtlarının
  oluşturduğu 7 index (PK'larla birlikte toplam 33 index satırı),
- 13 **View** (8 temel + 5 rapor view'ı) ve 12 özel **SELECT** sorgusu,
- ER **diyagramı** (SVG + PNG + Mermaid),
- **WinForms garson ekranı** (`RestoranOtomasyonApp/`): masa kartları, sipariş/teslim/hesap kapatma,
  garson bazlı sipariş kaydı, patron modunda **Ayın Çalışanı** raporu ve yönetim ekranları.

> Masa numarasına dayalı garson arayüzünün ayrıntıları ve ekran görüntüleri:
> [`RestoranOtomasyonApp/README.md`](RestoranOtomasyonApp/README.md)

---

## 📊 2. Canlı Durum Tablosu

| # | Aşama | Çıktı | Durum | Tamamlanma |
|---|-------|-------|:-----:|------------|
| 0 | Analiz, planlama ve README | `README.md` | ✅ Tamamlandı | 16.12.2026 13:16 |
| 1 | Klasör yapısının oluşturulması | `Table/`, `Stored Procedure/`, `View/`, `Diyagram/`, `Sorgular/`, `Kurulum/` | ✅ Tamamlandı | 16.12.2026 13:16 |
| 2 | Veritabanının oluşturulması | `Kurulum/00_Veritabani_Olustur.sql` | ✅ Tamamlandı | 16.12.2026 13:17 |
| 3 | Tablolar, PK/FK ve CHECK kısıtları (3N) | `Table/01_Tablolar.sql` | ✅ Tamamlandı | 16.12.2026 13:18 |
| 4 | Arama index'leri (PK hariç 16 adlandırılmış) | `Table/02_Indexler.sql` | ✅ Tamamlandı | 18.12.2026 |
| 5 | Trigger'lar (9 AFTER + 1 INSTEAD OF) | `Table/03_Triggerlar.sql` | ✅ Tamamlandı | 16.12.2026 13:19 |
| 6 | View'lar (13 adet) | `View/` | ✅ Tamamlandı | 16.12.2026 13:29 |
| 7 | Stored Procedure'ler (42 adet) | `Stored Procedure/` | ✅ Tamamlandı | 18.12.2026 |
| 8 | Özel SELECT sorguları (12 adet) | `Sorgular/01_Ozel_Sorgular.sql` | ✅ Tamamlandı | 16.12.2026 13:22 |
| 9 | Örnek veriler (seed) | `Kurulum/04_Ornek_Veriler.sql` | ✅ Tamamlandı | 16.12.2026 13:22 |
| 10 | ER diyagramı (SVG + PNG + Mermaid) | `Diyagram/` | ✅ Tamamlandı | 16.12.2026 13:26 |
| 11 | Kurulum ve doğrulama testleri | `Kurulum/99_Tam_Kurulum.sql` | ✅ Tamamlandı | 16.12.2026 13:25 |
| 12 | Sunum notları | `README.md` → Bölüm 11 | ✅ Tamamlandı | 16.12.2026 13:26 |
| 13 | Garson takibi: `Garsonlar` tablosu, `Siparisler.GarsonID`, SP'ler | `Table/`, `Stored Procedure/10_Garsonlar.sql`, `07_Siparisler.sql` | ✅ Tamamlandı | 18.12.2026 |
| 14 | Masa haritası ve Ayın Çalışanı SP'leri | `Stored Procedure/11_MasaHaritasi.sql` (`sp_MasaHaritasi`, `sp_AyinCalisani`) | ✅ Tamamlandı | 18.12.2026 |
| 15 | WinForms garson POS arayüzü (masa kartları, sipariş, teslim, hesap kapatma, patron modu) | `RestoranOtomasyonApp/` | ✅ Tamamlandı | 18.12.2026 |
| 16 | Tek dosya kurulum + ER diyagramı + ekran görüntüleri/dokümantasyon | `Kurulum/99_Tam_Kurulum.sql`, `Diyagram/`, `RestoranOtomasyonApp/Docs/` | ✅ Tamamlandı | 18.12.2026 |

> **Not:** Bir aşama "✅ Tamamlandı" olduğunda saatiyle birlikte işlenir; test edilmeden
> tamamlandı olarak işaretlenmez.

---

## 🗂️ 3. Klasör Yapısı

```
Rest otomasyon/
├── README.md                        ← bu dosya (canlı takip)
├── .gitignore                       ← bin/, obj/, .vs/ gibi çıktıları hariç tutar
├── RestoranOtomasyon.sln            ← Visual Studio çözümü
├── RestoranOtomasyonApp/            ← WinForms garson ekranı (ayrıntı: kendi README.md'si)
│   ├── Program.cs, App.config, RestoranOtomasyonApp.csproj
│   ├── UI/                          ← MainForm (masa kartları), YonetimForm, Theme
│   ├── Forms/                       ← MasaSiparisForm, PatronGirisForm, AyinCalisaniForm, CrudForm …
│   ├── Data/                        ← Db, PosRepository, Session
│   ├── Models/                      ← PosModels, TableConfigs, CrudConfig
│   └── Docs/                        ← ekran görüntüleri (01-ana-ekran.png … 09-islem-loglari.png)
├── Table/
│   ├── 01_Tablolar.sql              ← 10 tablo + PK/FK/CHECK/UNIQUE
│   ├── 02_Indexler.sql              ← PK dışı 16 adlandırılmış index (15 IX_ + 1 UX_)
│   └── 03_Triggerlar.sql            ← 9 AFTER + 1 INSTEAD OF trigger
├── View/
│   ├── 01_vw_AdisyonOzet.sql
│   ├── 02_vw_AktifAdisyonlar.sql
│   ├── 03_vw_EnPahaliMenuler.sql
│   ├── 04_vw_MusteriSiparisOzeti.sql
│   ├── 05_vw_MenuSatisPerformansi.sql
│   ├── 06_vw_KategoriSatisOzeti.sql
│   ├── 07_vw_GunlukSatisRaporu.sql
│   ├── 08_vw_TedarikciFiyatKarsilastirma.sql
│   ├── 09_vw_AylikSatisRaporu.sql   ← 5 rapor view'ı
│   ├── 10_vw_SatisKPI.sql
│   ├── 11_vw_SatilmayanMenuler.sql
│   ├── 12_vw_IndirimAnalizi.sql
│   └── 13_vw_Son30GunMusteriHarcama.sql
├── Stored Procedure/
│   ├── 01_Musteriler.sql            ← 4 SP
│   ├── 02_Kategoriler.sql           ← 4 SP
│   ├── 03_Menuler.sql               ← 4 SP
│   ├── 04_Tedarikciler.sql          ← 4 SP
│   ├── 05_Masalar.sql               ← 4 SP
│   ├── 06_Adisyonlar.sql            ← 4 SP
│   ├── 07_Siparisler.sql            ← 4 SP
│   ├── 08_TedarikciMenuler.sql      ← 4 SP
│   ├── 09_IslemLoglari.sql          ← 4 SP
│   ├── 10_Garsonlar.sql             ← 4 SP (Ekle / Listele / Guncelle / Sil)
│   └── 11_MasaHaritasi.sql          ← sp_MasaHaritasi + sp_AyinCalisani (2 SP)
├── Sorgular/
│   └── 01_Ozel_Sorgular.sql         ← 12 özel rapor sorgusu
├── Kurulum/
│   ├── 00_Veritabani_Olustur.sql
│   ├── 04_Ornek_Veriler.sql         ← 13 masa, 4 garson, 12 adisyon, 36 sipariş …
│   ├── 05_Trigger_Test.sql          ← 10 trigger canlı test
│   ├── 06_CRUD_Test.sql             ← 36 SP canlı test (9 tablo)
│   ├── 98_Sifirla.sql               ← veritabanını tamamen siler
│   ├── 99_Tam_Kurulum.sql           ← tek seferde tüm kurulum (29 kaynak dosya)
│   └── olustur_tam_kurulum.ps1      ← 99_Tam_Kurulum.sql'i yeniden üretir
└── Diyagram/
    ├── ER_Diyagram.svg              ← sunum için vektörel diyagram
    ├── ER_Diyagram.png              ← PowerPoint/Word için yüksek çözünürlüklü
    ├── ER_Diyagram_Onizleme.html    ← tarayıcıda açmak için
    ├── ER_Diyagram.md               ← Mermaid ER diyagramı
    └── olustur_diyagram.ps1         ← diyagramı yeniden üretir
```

---

## 🧱 4. Veri Modeli ve 3N Normalizasyon

### 4.1 Tablolar

| Tablo | Amaç | PK | Önemli FK'ler |
|-------|------|----|----------------|
| `Kategoriler` | Menü kategorileri | `KategoriID` | — |
| `Menuler` | Satılan ürün/menü kartı | `MenuID` | `KategoriID → Kategoriler` |
| `Musteriler` | Müşteri kartı | `MusteriID` | — |
| `Tedarikciler` | Tedarikçi firmalar | `TedarikciID` | — |
| `Masalar` | Fiziksel masalar | `MasaID` | — |
| `Adisyonlar` | Masa/adisyon başlığı (satış) | `AdisyonID` | `MusteriID → Musteriler`, `MasaID → Masalar` |
| `Siparisler` | Adisyon satırları (ürün × adet) | `SiparisID` | `AdisyonID → Adisyonlar`, `MenuID → Menuler`, `GarsonID → Garsonlar` (NULL olabilir) |
| `Garsonlar` | Siparişi alan personel (aktif/pasif) | `GarsonID` | — |
| `TedarikciMenuler` | Tedarikçi–menü fiyat listesi (N:N) | `(TedarikciID, MenuID)` | `TedarikciID`, `MenuID` |
| `IslemLoglari` | Trigger denetim/audit kaydı | `LogID` | — |

### 4.2 İlişkiler

- `Kategoriler` **1 — N** `Menuler`
- `Kategoriler` **1 — N** `Menuler` **1 — N** `Siparisler`
- `Musteriler` **1 — N** `Adisyonlar` **1 — N** `Siparisler`
- `Masalar` **1 — N** `Adisyonlar`
- `Garsonlar` **1 — N** `Siparisler` (siparişi alan garson; silinmiş/pasif garsona yeni sipariş yazılamaz)
- `Tedarikciler` **N — N** `Menuler` (ara tablo: `TedarikciMenuler`)

### 4.3 3N Gerekçesi (özet)

| Kural | Uygulama |
|-------|----------|
| **1N** — atomik değer | Adres/telefon tek sütunda atomik; müşteri adı-soyadı ayrı sütunlarda; tekrarlayan grup yok. |
| **2N** — tam bağımlılık | `TedarikciMenuler` birleşik PK'sında `TedarikFiyati` her iki anahtara da bağlıdır; kısmi bağımlılık yok. `Siparisler` PK'sı tek sütun olduğu için 2N otomatik sağlanır. |
| **3N** — geçişli bağımlılık yok | Müşteri adı/adresi yalnızca `Musteriler`'de; kategori adı yalnızca `Kategoriler`'de; masa no yalnızca `Masalar`'da tutulur. Adisyon toplamı **saklanmaz**, `vw_AdisyonOzet` içinde siparişlerden hesaplanır. `Siparisler.BirimFiyat` ise satış anındaki fiyatın **tarihsel kopyasıdır** (bilinçli istisna, finansal kayıt bütünlüğü). |

---

## ⚙️ 5. Index'ler (PK hariç, arama amaçlı)

| Index | Tablo | Sütun(lar) | Amaç |
|-------|-------|-----------|------|
| `IX_Musteriler_AdSoyad` | Musteriler | `(Soyad, Ad)` INCLUDE `Telefon, Email, AktifMi` | Müşteri adıyla arama |
| `IX_Musteriler_Email` | Musteriler | `Email` (filtreli) | E-posta arama |
| `IX_Menuler_MenuAdi` | Menuler | `MenuAdi` INCLUDE `Fiyat, KategoriID` | Menü adıyla arama |
| `IX_Menuler_Kategori_Fiyat` | Menuler | `(KategoriID, Fiyat DESC)` INCLUDE `MenuAdi, AktifMi` | Kategori + fiyat sıralama |
| `IX_Adisyonlar_MusteriID` | Adisyonlar | `MusteriID` INCLUDE `AcilisTarihi, Durum` | Müşteri geçmişi |
| `IX_Adisyonlar_Durum_Acilis` | Adisyonlar | `(Durum, AcilisTarihi)` INCLUDE `MasaID, MusteriID` | Açık adisyon / tarih raporu |
| `UX_Adisyonlar_Masa_Acik` | Adisyonlar | `MasaID` (filtreli: `Durum='Acik'`) | Bir masada tek açık adisyon |
| `IX_Siparisler_AdisyonID` | Siparisler | `AdisyonID` INCLUDE `MenuID, Adet, BirimFiyat, Durum` | Adisyon detayı |
| `IX_Siparisler_MenuID` | Siparisler | `MenuID` INCLUDE `AdisyonID, Adet` | Ürün satış analizi |
| `IX_Siparisler_Tarih` | Siparisler | `SiparisTarihi` INCLUDE `AdisyonID, MenuID` | Tarih aralığı |
| `IX_Tedarikciler_FirmaAdi` | Tedarikciler | `FirmaAdi` INCLUDE `Telefon, Email` | Firma arama |
| `IX_TedarikciMenuler_MenuID` | TedarikciMenuler | `MenuID` INCLUDE `TedarikciID, TedarikFiyati` | Menünün tedarikçileri |
| `IX_Masalar_Bolum` | Masalar | `Bolum` INCLUDE `MasaNo, Kapasite` | Bölüm bazlı masa listesi |
| `IX_IslemLoglari_Tablo_Tarih` | IslemLoglari | `(TabloAdi, LogTarihi DESC)` | Log sorgulama |
| `IX_Adisyonlar_KapanisTarihi` | Adisyonlar | `KapanisTarihi` (filtreli) | Kapanmış adisyon raporu |
| `IX_Siparisler_Garson_Tarih` | Siparisler | `(GarsonID, SiparisTarihi)` (filtreli: `GarsonID IS NOT NULL`) | Garson bazlı sipariş ve ayın çalışanı raporu |

> Toplam **16 adlandırılmış** arama index'i (15 `IX_` + 1 `UX_`) vardır. `UNIQUE` kısıtlarının
> otomatik oluşturduğu 7 index ile birlikte PK dışı **23**, PK'lar dahil **33** index satırı bulunur.

---

## 🚨 6. Trigger'lar

### 6.1 AFTER trigger'ları (3 tablo × 3 işlem = 9)

| Tablo | INSERT | UPDATE | DELETE |
|-------|--------|--------|--------|
| `Menuler` | Fiyat/ad kontrolleri + log | Eski/yeni fiyat logu | Silme logu |
| `Adisyonlar` | Açılış logu | Kapanmış adisyonun yeniden açılmasını engelleme + log | Silme logu |
| `Siparisler` | Kapalı adisyona sipariş engeli + log | Adisyon değişikliği engeli + log | Silme logu |

### 6.2 INSTEAD OF trigger (1)

| Trigger | Tablo | Davranış |
|---------|-------|----------|
| `trg_Musteriler_InsteadOf_Delete` | `Musteriler` | Fiziksel silme yerine **soft delete**: `SilindiMi=1`, `AktifMi=0`, kişisel veriler maskelenir. Adisyon geçmişi bozulmaz. |

---

## 🧩 7. Stored Procedure'ler (42)

Her tablo için: `sp_<Tablo>_Ekle`, `sp_<Tablo>_Listele`, `sp_<Tablo>_Guncelle`, `sp_<Tablo>_Sil`.

| Tablo | Ekle | Listele | Güncelle | Sil |
|-------|:----:|:-------:|:--------:|:---:|
| Musteriler | ✅ | ✅ | ✅ | ✅ |
| Kategoriler | ✅ | ✅ | ✅ | ✅ |
| Menuler | ✅ | ✅ | ✅ | ✅ |
| Tedarikciler | ✅ | ✅ | ✅ | ✅ |
| Masalar | ✅ | ✅ | ✅ | ✅ |
| Adisyonlar | ✅ | ✅ | ✅ | ✅ |
| Siparisler | ✅ | ✅ | ✅ | ✅ |
| TedarikciMenuler | ✅ | ✅ | ✅ | ✅ |
| IslemLoglari | ✅ | ✅ | ✅ | ✅ |
| Garsonlar | ✅ | ✅ | ✅ | ✅ |

Ortak özellikler: `SET NOCOUNT ON`, `TRY…CATCH` + `THROW`, parametre doğrulama,
`OUTPUT` ile yeni ID döndürme, iş kuralları (kapalı adisyona sipariş eklenemez vb.).

### 7.1 Garson ve POS için eklenen / güncellenen SP'ler (6 yeni + 2 güncellenen)

| SP | Açıklama |
|----|----------|
| `sp_Garsonlar_Ekle` | Yeni garson (ad soyad zorunlu, tekrar edemez; hata `52801`/`52802`) |
| `sp_Garsonlar_Listele` | `@SadeceAktif`, `@Arama` filtreleri + `SiparisSayisi` sütunu |
| `sp_Garsonlar_Guncelle` | Ad soyad / aktiflik güncelleme (hata `52801`–`52803`) |
| `sp_Garsonlar_Sil` | Siparişi olan garson silinemez (`52804`); geçmiş korunur |
| `sp_MasaHaritasi` | `@SadeceAktif`, `@Bolum` → her masa için tek satır: `Durum` (Bos/Dolu), `AdisyonID/No`, `AcilisTarihi`, müşteri, `IndirimOrani`, `SiparisKalem`, `ToplamAdet`, `TeslimEdilenAdet`, `BekleyenAdet`, `BekleyenKalem`, `BrutTutar`, `NetTutar`, `SonSiparisTarihi`, `GarsonAdSoyad`, `ServisDurumu` (Bos/SiparisYok/TeslimEdildi/Hazirlaniyor) |
| `sp_AyinCalisani` | `@Yil, @Ay` → garsonları `SiparisSayisi` (iptal hariç satır sayısı), `ToplamAdet`, `Ciro`, `AdSoyad` sırasına göre sıralar; `Sira`, `GarsonID`, `AdSoyad`, `AktifMi`, `SiparisSayisi`, `ToplamAdet`, `Ciro`, `Yil`, `Ay`, `Baslangic`, `Bitis` döner (geçersiz tarih `52901`) |
| `sp_Siparisler_Ekle` (güncellendi) | Yeni isteğe bağlı `@GarsonID INT = NULL`; pasif/olmayan garson → hata `52708` |
| `sp_Siparisler_Listele` (güncellendi) | `GarsonID`, `GarsonAdSoyad` sütunları + isteğe bağlı `@GarsonID` filtresi |

`sp_Siparisler_Guncelle` `GarsonID`'yi değiştirmez; **siparişi ilk alan garson** korunur.

---

## 📈 8. View'lar ve Özel Sorgular

| View | Açıklama |
|------|----------|
| `vw_AdisyonOzet` | Adisyon bazında brüt/net toplam, ürün adedi (indirim uygulanmış) |
| `vw_AktifAdisyonlar` | Açık adisyonlar ve anlık tutarları |
| `vw_EnPahaliMenuler` | En pahalı 10 menü + kategorisi + fiyat sırası |
| `vw_MusteriSiparisOzeti` | Müşteri bazında adisyon/ürün/harcama ve sıralama |
| `vw_MenuSatisPerformansi` | Menü bazında satış adedi, ciro, sipariş sayısı |
| `vw_KategoriSatisOzeti` | Kategori bazında ciro ve adet |
| `vw_GunlukSatisRaporu` | Gün bazında adisyon, ürün, brüt/net ciro |
| `vw_TedarikciFiyatKarsilastirma` | Menü başına tedarikçi fiyatları ve en uygun tedarikçi |
| `vw_AylikSatisRaporu` | Ay bazında adisyon, ürün adedi, brüt/indirim/net ciro |
| `vw_SatisKPI` | Tek satırda işletme göstergeleri (adisyon, ürün, ciro, ortalama) |
| `vw_SatilmayanMenuler` | Hiç sipariş almamış menüler |
| `vw_IndirimAnalizi` | İndirim oranına göre adisyon sayısı ve ciro |
| `vw_Son30GunMusteriHarcama` | Son 30 günde müşteri harcamaları ve harcama sırası |

Özel sorgular (`Sorgular/01_Ozel_Sorgular.sql`): en pahalı menü, en çok sipariş veren
müşteri, en çok satan ürün, kategori cirosu, günlük/aylık ciro, ortalama adisyon,
en uygun tedarikçi, hiç satılmayan menü, açık masalar, son 30 gün, indirim analizi.
Bu sorguların tamamının **view karşılığı** `View/` klasöründe hazırdır.

---

## 🚀 9. Kurulum

### Seçenek A — Tek dosya (önerilen)
1. SSMS'te `Kurulum/99_Tam_Kurulum.sql` dosyasını açın.
2. `Execute` (F5). Script sırayla her şeyi kurar ve örnek verileri yükler.

### Seçenek B — Adım adım
`Table/01_Tablolar.sql` → `Table/02_Indexler.sql` → `Table/03_Triggerlar.sql` →
`View/*` (13 dosya) → `Stored Procedure/*` → `Kurulum/04_Ornek_Veriler.sql`

### Seçenek C — sqlcmd
```bat
sqlcmd -S "(localdb)\MSSQLLocalDB" -E -f 65001 -b -I -i "Kurulum\99_Tam_Kurulum.sql"
```

> **Not:** Bu çalışma ortamında `SQLEXPRESS` servisi durdurulmuş olduğundan proje
> **SQL Server 2025 LocalDB** (`(localdb)\MSSQLLocalDB`) üzerinde kurulup test edilmiştir.
> Kendi makinenizde `-S .\SQLEXPRESS` veya `-S localhost` kullanabilirsiniz.

### Sıfırlama
`Kurulum/98_Sifirla.sql` veritabanını tamamen siler. `99_Tam_Kurulum.sql` yeniden kurar.

### 9.1 WinForms Uygulaması (`RestoranOtomasyonApp/`)
Garson odaklı masa ekranı, sipariş/teslim/hesap kapatma, garson bazlı sipariş kaydı, patron
şifresiyle açılan **Ayın Çalışanı** raporu ve **Yönetim Paneli** (10 tablo ekranı + işlem günlükleri)
bu projededir. Derleme: `RestoranOtomasyon.sln` (Visual Studio) veya
`msbuild RestoranOtomasyon.sln /p:Configuration=Debug`; çalıştırma:
`RestoranOtomasyonApp\bin\Debug\RestoranOtomasyonApp.exe`.

- Patron şifresi: `RestoranOtomasyonApp\App.config` → `PatronSifresi` (varsayılan **1234**).
- Bağlantı dizesi: aynı dosyada `RestoranDb` (varsayılan `(localdb)\MSSQLLocalDB`).
- Komut satırı: `--masa A5`, `--patron`, `--ayin`, `--yonetim`, `--loglar [tablo]`, `--ekran <Tablo>`.
- Ekran görüntüleri `RestoranOtomasyonApp/Docs/`, ayrıntılı kullanım `RestoranOtomasyonApp/README.md`.

---

## ✅ 10. Test ve Doğrulama

**Test tarihi:** 16.12.2026 (DB) · 18.12.2026 (garson/ayın çalışanı + WinForms POS) · **Sunucu:** `(localdb)\MSSQLLocalDB` (SQL Server 2025)
**Test dosyaları:** `Kurulum/06_CRUD_Test.sql`, `Kurulum/05_Trigger_Test.sql`

| Kontrol | Beklenen | Sonuç | Durum |
|---------|----------|-------|:-----:|
| Tablo sayısı | 10 | 10 | ✅ |
| Stored Procedure sayısı | 42 | 42 | ✅ |
| View sayısı | 13 | 13 | ✅ |
| Trigger sayısı | 10 | 10 (9 AFTER + 1 INSTEAD OF) | ✅ |
| Adlandırılmış arama index'i (PK hariç) | 16 | 16 (15 `IX_` + 1 `UX_`) | ✅ |
| CRUD testleri (9 tablo, 36 SP) | 36/36 | 36/36 başarılı | ✅ |
| Trigger testleri | 10/10 | 10/10 başarılı | ✅ |
| Olumsuz trigger testleri | 4/4 engellendi | 4/4 beklenen hata | ✅ |
| Garsonlar CRUD + `sp_MasaHaritasi` + `sp_AyinCalisani` | Çalışıyor | Uygulama ve `sqlcmd` ile doğrulandı | ✅ |
| WinForms POS akışı | Çalışıyor | Masa kartları, ürün ekleme/teslim/indirim/hesap kapatma, patron girişi, Ayın Çalışanı, Yönetim Paneli | ✅ |
| Tek dosya kurulum | Hatasız | `99_Tam_Kurulum.sql` hatasız | ✅ |
| Örnek veri | Yüklü | 6 kategori, 19 menü, 8 müşteri, 5 tedarikçi, 13 masa, 4 garson, 12 adisyon, 36 sipariş, 17 tedarik bağlantısı | ✅ |

### 10.1 Doğrulanan iş kuralları

- Kapalı/iptal adisyona **sipariş eklenemez** (trigger).
- Kapanmış adisyon **yeniden açılamaz** (trigger).
- Adisyon **başka masaya taşınamaz**; sipariş **başka adisyona taşınamaz** (trigger).
- Aynı masada **ikinci açık adisyon** açılamaz (filtreli unique index + SP).
- Müşteri silindiğinde fiziksel silme olmaz; **soft delete + veri maskeleme** (INSTEAD OF DELETE).
- Menü silinmeden önce sipariş/tedarikçi bağı kontrol edilir; geçmiş satış korunur.
- Menü, adisyon ve sipariş işlemleri ile müşteri silme **IslemLoglari**'na yazılır
  (trigger'lar üzerinden otomatik denetim).
- Sipariş **pasif veya olmayan garsona** yazılamaz (`52708`); siparişi olan garson silinemez (`52804`).
- `sp_AyinCalisani` ayın çalışanını **sipariş satırı sayısına** göre belirler (eşitlikte ürün adedi, ciro, ad).
- Açık adisyonların örnek veri açılış zamanları kurulum anına göredir (`DakikaOnce`); hesap kapatma
  her saatte `CK_Adisyonlar_Tarih` kısıtına uyar.

### 10.2 Kendiniz doğrulamak için

```sql
USE RestoranOtomasyon;

-- Nesne sayıları
SELECT 'Tablo' AS Nesne, COUNT(*) AS Adet FROM sys.tables WHERE is_ms_shipped = 0
UNION ALL SELECT 'View', COUNT(*) FROM sys.views WHERE is_ms_shipped = 0
UNION ALL SELECT 'SP', COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0
UNION ALL SELECT 'Trigger', COUNT(*) FROM sys.triggers WHERE is_ms_shipped = 0;

-- Örnek view sorguları
SELECT TOP (10) * FROM dbo.vw_EnPahaliMenuler;
SELECT TOP (5)  * FROM dbo.vw_MusteriSiparisOzeti ORDER BY UrunAdedi DESC;
SELECT * FROM dbo.vw_AktifAdisyonlar;
SELECT * FROM dbo.vw_SatisKPI;
SELECT * FROM dbo.vw_AylikSatisRaporu;
SELECT * FROM dbo.vw_SatilmayanMenuler;
```

```bat
sqlcmd -S "(localdb)\MSSQLLocalDB" -E -f 65001 -b -I -i "Kurulum\99_Tam_Kurulum.sql"
sqlcmd -S "(localdb)\MSSQLLocalDB" -E -f 65001 -b -I -i "Kurulum\05_Trigger_Test.sql"
sqlcmd -S "(localdb)\MSSQLLocalDB" -E -f 65001 -b -I -i "Kurulum\06_CRUD_Test.sql"
```

> Testlerden sonra `99_Tam_Kurulum.sql` yeniden çalıştırılarak veritabanı **temiz örnek veri
> setine** döndürülmüştür; `IslemLoglari` test öncesi 0 kayıt ile başlar.

---

## 🎤 11. Sunum Notları — Klasörler Açık Tutulacak

### 11.1 Sunum öncesi 5 dakikalık hazırlık

1. **Veritabanını tazeleyin** (isteğe bağlı, veriler sıfırlanır):
   `Kurulum/99_Tam_Kurulum.sql` → F5.
2. SSMS'i açın ve bağlanın: `(localdb)\MSSQLLocalDB` veya `.\SQLEXPRESS`.
3. **Object Explorer** penceresini açın: `F8`.
4. `Databases → RestoranOtomasyon` altında şu klasörleri **açık bırakın** (adının yanındaki
   ok aşağı bakar):

   | Sunumda istenen klasör | SSMS'teki yeri | İçerik |
   |------------------------|----------------|--------|
   | **Table** | `Databases → RestoranOtomasyon → Tables` | 10 tablo (`dbo.*`) |
   | **View** | `Databases → RestoranOtomasyon → Views` | 13 view |
   | **Stored Procedure** | `Databases → RestoranOtomasyon → Programmability → Stored Procedures` | 42 SP |
   | **Diyagram** | Windows Explorer → `Diyagram` klasörü | `ER_Diyagram.svg`, `ER_Diyagram.png` |

5. **Trigger'lar** ayrı bir üst klasörde değildir; ilgili tablonun altındadır:
   `Tables → dbo.Siparisler → Triggers`. Sunumda trigger gösterecekseniz
   `dbo.Siparisler`, `dbo.Adisyonlar`, `dbo.Menuler` ve `dbo.Musteriler` düğümlerini de açın.
6. Windows Explorer'da **Diyagram** klasörünü açın; `ER_Diyagram_Onizleme.html` dosyasına
   çift tıklayıp tarayıcıda tam ekran yapın (`F11`, ardından `Ctrl` + `+` ile büyütün).
   PowerPoint/Word'e ekleyecekseniz `ER_Diyagram.png` dosyasını kullanın.
7. Pencere düzenini **SSMS solda, diyagram sağda** olacak şekilde yerleştirin.
8. Yeni nesne oluşturduysanız SSMS'te `Databases` üzerine sağ tık → **Refresh**;
   IntelliSense için `Ctrl + Shift + R`.

> **Önemli:** Object Explorer'da klasörleri açarken **tek tık** kullanın. Klasör adına
> **çift tıklamak açık klasörü kapatır**; sunum sırasında yanlışlıkla kapatmamak için
> sadece ok işaretine tıklayın.

### 11.2 Sunum akışı (10–12 dakika)

| Süre | Adım | Ne gösterilecek |
|------|------|-----------------|
| 0–2 dk | **Diyagram** | 10 tablo, 8 ilişki, 1:N / N:N, 3N notları |
| 2–4 dk | **Tables** | `dbo.Adisyonlar` sağ tık → **Design**: PK, FK, CHECK; `dbo.Siparisler` |
| 4–5 dk | **Indexes** | `dbo.Siparisler → Indexes`; `UX_Adisyonlar_Masa_Acik` filtreli unique index |
| 5–7 dk | **Triggers** | `dbo.Siparisler → Triggers` (3 adet), `dbo.Musteriler → trg_Musteriler_InsteadOf_Delete` |
| 7–8 dk | **Views** | `vw_EnPahaliMenuler`, `vw_MusteriSiparisOzeti`, `vw_SatisKPI`, `vw_AktifAdisyonlar` sağ tık → Select Top 1000 |
| 8–10 dk | **Stored Procedures** | `sp_Siparisler_Ekle` sağ tık → Execute; `sp_IslemLoglari_Listele` |
| 10–12 dk | **Canlı test** | `Kurulum/05_Trigger_Test.sql` çalıştırıp beklenen hataları/logları göster |

### 11.3 Sunumda kullanılabilecek hazır komutlar

```sql
USE RestoranOtomasyon;
GO

-- 1) En pahalı menüler (view)
SELECT TOP (10) * FROM dbo.vw_EnPahaliMenuler;

-- 2) En çok ürün alan müşteri (view)
SELECT TOP (5) * FROM dbo.vw_MusteriSiparisOzeti ORDER BY UrunAdedi DESC;

-- 3) Açık adisyonlar (view)
SELECT * FROM dbo.vw_AktifAdisyonlar;

-- 4) Genel işletme KPI'ları ve aylık ciro (view)
SELECT * FROM dbo.vw_SatisKPI;
SELECT * FROM dbo.vw_AylikSatisRaporu;

-- 5) Yeni sipariş ekle (SP) — Adisyon 9 açık, Menü 4 = Izgara Köfte
EXEC dbo.sp_Siparisler_Ekle @AdisyonID = 9, @MenuID = 4, @Adet = 1;

-- 6) Trigger loglarını göster
EXEC dbo.sp_IslemLoglari_Listele @Top = 10;

-- 7) Tablo yapısını göster
EXEC sp_help 'dbo.Adisyonlar';
EXEC sp_helpindex 'dbo.Adisyonlar';
```

### 11.4 Klasörleri açık tutma — kısa kontrol listesi

- [ ] SSMS → Object Explorer (`F8`) açık.
- [ ] `RestoranOtomasyon → Tables` açık (10 tablo görünür).
- [ ] `RestoranOtomasyon → Views` açık (13 view görünür).
- [ ] `RestoranOtomasyon → Programmability → Stored Procedures` açık (42 SP görünür).
- [ ] Trigger göstermek için `dbo.Siparisler → Triggers` açık.
- [ ] Windows Explorer → `Diyagram` klasörü açık.
- [ ] `ER_Diyagram_Onizleme.html` tarayıcıda açık ve büyütülmüş.
- [ ] SSMS ile tarayıcı yan yana; sunum boyunca klasörleri kapatmıyoruz.

### 11.5 Olası sorulara kısa cevaplar

- **Neden 10 tablo?** 6 istenen tablo + `Masalar`, `TedarikciMenuler` (N:N ara tablo),
  `IslemLoglari` (audit) ve siparişi alan personeli izlemek için `Garsonlar` ile ilişkiler 3N'ye uygun çözüldü.
- **3N nerede?** Kategori adı sadece `Kategoriler`, masa no sadece `Masalar`, müşteri bilgisi
  sadece `Musteriler`'de. Adisyon toplamı saklanmaz, `vw_AdisyonOzet` hesaplar.
- **Neden 3 tabloda trigger?** Menü, adisyon ve sipariş iş kurallarının merkezi olduğu için
  INSERT/UPDATE/DELETE trigger'ları burada; müşteride ayrıca INSTEAD OF DELETE.
- **INSTEAD OF neden müşteride?** Geçmiş adisyonların FK'si bozulmasın diye fiziksel silme
  yerine soft delete + maskeleme yapılır.
- **Index neden PK dışında?** Arama `MenuAdi`, `Telefon`, `Durum + Tarih` gibi alanlarda
  yapıldığı için PK dışı nonclustered index'ler eklendi; ayrıca filtreli unique index ile
  "bir masada tek açık adisyon" kuralı veritabanı seviyesinde garanti edildi.

### 11.6 Dikkat edilecekler

- `99_Tam_Kurulum.sql` **tabloları silip yeniden kurar**; sunum sırasında çalıştırmayın.
- `SQLEXPRESS` servisi kapalıysa `services.msc → SQL Server (SQLEXPRESS) → Start` veya
  LocalDB kullanın (`(localdb)\MSSQLLocalDB`).
- SSMS'te nesneler görünmüyorsa `Databases → Refresh` ve `Ctrl + Shift + R` yapın.
- Diyagram SVG olduğu için büyütmede bulanıklaşmaz; tarayıcıda `Ctrl + +` kullanabilirsiniz.

---

## 📝 12. Notlar / Kararlar

- Adisyon toplamı **saklanmaz**, hesaplanır (3N). Finansal raporlama view üzerinden yapılır.
- `Siparisler.BirimFiyat`, satış anındaki fiyatı korumak için tutulur (tarihsel veri).
- `IslemLoglari` altyapı tablosudur; trigger'lar tarafından otomatik doldurulur.
- Silme işlemlerinde ilişkili kayıt varsa SP anlaşılır hata mesajı döndürür.
- **16 adlandırılmış arama index'i** (15 `IX_` + 1 `UX_`) ayrıca oluşturulmuştur. `UNIQUE` kısıtlarının
  otomatik oluşturduğu 7 index'le birlikte PK dışı toplam **23**, PK'lar dahil **33** index satırı bulunur.
- **Garson bilgisi neden `Siparisler`'de?** Siparişi alan garson satırın doğal parçasıdır
  (`GarsonID`); garson adı yalnızca `Garsonlar` tablosunda tutulur (3N). Garson sonradan pasif
  yapılsa bile geçmiş siparişler korunur; "Ayın Çalışanı" `sp_AyinCalisani` ile satırlardan hesaplanır.
- Proje, bu ortamda **SQL Server 2025 LocalDB** üzerinde kurulup test edilmiştir; aynı
  script'ler `.\SQLEXPRESS` veya `localhost` üzerinde de çalışır (yalnızca bağlantı adı değişir).
- `TedarikciMenuler` tablosu, "Menüler" ile "Tedarikçiler" arasındaki N:N ilişkiyi çözen
  ara tablodur; tedarik fiyatı ve süre bu ilişkiye bağlıdır (2N/3N gereği).
- `Kategoriler → Menuler` ilişkisinde kategori adı tekrar edilmez; yalnızca `KategoriID`
  yabancı anahtarı tutulur.
- Trigger testleri ve CRUD testleri, örnek veri setini bozmamak için ayrı dosyalara alınmıştır;
  test sonrası `99_Tam_Kurulum.sql` ile temiz kurulum yapılabilir.
