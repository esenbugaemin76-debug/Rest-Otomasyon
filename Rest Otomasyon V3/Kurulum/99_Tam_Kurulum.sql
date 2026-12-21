/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Kurulum/99_Tam_Kurulum.sql  (TEK DOSYADA TAM KURULUM)
  İÇERİK     : Veritabanı + 10 tablo + 16 index + 10 trigger + 13 view +
               46 stored procedure + örnek veriler
  KULLANIM   : SSMS'te açıp F5 ile çalıştırın.
               sqlcmd -S "(localdb)\MSSQLLocalDB" -E -f 65001 -b -I -i "99_Tam_Kurulum.sql"
  UYARI      : Table/01_Tablolar.sql mevcut tabloları silip yeniden oluşturur.
               Bu dosya TEMİZ KURULUM içindir; mevcut veriler kaybolur.
  ÜRETİM     : Bu dosya, kaynak dosyaların sırayla birleştirilmesiyle üretilmiştir.
               Kaynak dosyalarda değişiklik yaparsanız bu dosyayı yeniden üretin:
               powershell -ExecutionPolicy Bypass -File .\Kurulum\olustur_tam_kurulum.ps1
**************************************************************************************/

/* ==================================================================================
   KAYNAK: Kurulum/00_Veritabani_Olustur.sql
   ================================================================================== */
/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Kurulum/00_Veritabani_Olustur.sql
  AMAÇ       : RestoranOtomasyon veritabanını (Türkçe collation ile) oluşturmak.
  NOT        : Veritabanı zaten varsa yeniden oluşturulmaz; mevcut veriler korunur.
**************************************************************************************/

USE master;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

IF DB_ID(N'RestoranOtomasyon') IS NULL
BEGIN
    CREATE DATABASE RestoranOtomasyon COLLATE Turkish_CI_AS;
    PRINT '✔ RestoranOtomasyon veritabanı oluşturuldu.';
END
ELSE
BEGIN
    PRINT 'ℹ RestoranOtomasyon veritabanı zaten mevcut, atlandı.';
END
GO

ALTER DATABASE RestoranOtomasyon SET RECOVERY SIMPLE;
GO

USE RestoranOtomasyon;
GO

PRINT '✔ Aktif veritabanı: ' + DB_NAME();
GO

/* ==================================================================================
   KAYNAK: Table/01_Tablolar.sql
   ================================================================================== */
/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Table/01_Tablolar.sql
  AMAÇ       : 10 tabloyu (3N normalizasyona uygun), PK / FK / UNIQUE / CHECK
               kısıtlarıyla birlikte oluşturmak.
  SIRALAMA   : Bu dosya, 00_Veritabani_Olustur.sql'den SONRA çalıştırılmalıdır.
  UYARI      : Dosya yeniden çalıştırıldığında mevcut tablolar SİLİNİP yeniden
               oluşturulur (temiz kurulum). Mevcut veriler kaybolur!
**************************************************************************************/

USE RestoranOtomasyon;
GO
SET NOCOUNT ON;
GO

/* ------------------------------------------------------------------------------------
   0) TEMİZLİK — Bağımlılık sırasına göre (çocuk tablodan ebeveyne doğru)
   ------------------------------------------------------------------------------------ */
DROP TABLE IF EXISTS dbo.IslemLoglari;
DROP TABLE IF EXISTS dbo.TedarikciMenuler;
DROP TABLE IF EXISTS dbo.Siparisler;
DROP TABLE IF EXISTS dbo.Adisyonlar;
DROP TABLE IF EXISTS dbo.Masalar;
DROP TABLE IF EXISTS dbo.Musteriler;
DROP TABLE IF EXISTS dbo.Tedarikciler;
DROP TABLE IF EXISTS dbo.Menuler;
DROP TABLE IF EXISTS dbo.Kategoriler;
DROP TABLE IF EXISTS dbo.Garsonlar;
GO
DROP SEQUENCE IF EXISTS dbo.SQ_AdisyonNo;
GO

/* ------------------------------------------------------------------------------------
   1) KATEGORİLER
   - Kategori adı tekrar edemez (UNIQUE) → 3N: kategori bilgisi tek yerde.
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.Kategoriler
(
    KategoriID      INT             IDENTITY(1,1) NOT NULL,
    KategoriAdi     NVARCHAR(60)    NOT NULL,
    Aciklama        NVARCHAR(250)   NULL,
    AktifMi         BIT             NOT NULL CONSTRAINT DF_Kategoriler_AktifMi DEFAULT (1),
    OlusturmaTarihi DATETIME2(0)    NOT NULL CONSTRAINT DF_Kategoriler_Tarih   DEFAULT (SYSDATETIME()),

    CONSTRAINT PK_Kategoriler              PRIMARY KEY CLUSTERED (KategoriID),
    CONSTRAINT UQ_Kategoriler_KategoriAdi  UNIQUE (KategoriAdi),
    CONSTRAINT CK_Kategoriler_Ad           CHECK (LEN(LTRIM(RTRIM(KategoriAdi))) >= 2)
);
GO

/* ------------------------------------------------------------------------------------
   2) MENULER (Yemekler / Ürünler)
   - KategoriID → Kategoriler (FK). Kategori adı burada tekrar edilmez (3N).
   - Aynı kategori içinde menü adı benzersizdir.
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.Menuler
(
    MenuID            INT             IDENTITY(1,1) NOT NULL,
    KategoriID        INT             NOT NULL,
    MenuAdi           NVARCHAR(100)   NOT NULL,
    Aciklama          NVARCHAR(300)   NULL,
    Fiyat             DECIMAL(10,2)   NOT NULL,
    HazirlamaSuresiDk SMALLINT        NOT NULL CONSTRAINT DF_Menuler_Sure DEFAULT (20),
    AktifMi           BIT             NOT NULL CONSTRAINT DF_Menuler_AktifMi DEFAULT (1),
    OlusturmaTarihi   DATETIME2(0)    NOT NULL CONSTRAINT DF_Menuler_Tarih DEFAULT (SYSDATETIME()),

    CONSTRAINT PK_Menuler                 PRIMARY KEY CLUSTERED (MenuID),
    CONSTRAINT FK_Menuler_Kategoriler     FOREIGN KEY (KategoriID) REFERENCES dbo.Kategoriler (KategoriID),
    CONSTRAINT UQ_Menuler_Kategori_Ad     UNIQUE (KategoriID, MenuAdi),
    CONSTRAINT CK_Menuler_Fiyat           CHECK (Fiyat > 0),
    CONSTRAINT CK_Menuler_Sure            CHECK (HazirlamaSuresiDk BETWEEN 1 AND 240)
);
GO

/* ------------------------------------------------------------------------------------
   3) MUSTERILER
   - Telefon benzersizdir (UNIQUE).
   - SilindiMi: INSTEAD OF DELETE trigger'ı ile soft delete için kullanılır.
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.Musteriler
(
    MusteriID     INT             IDENTITY(1,1) NOT NULL,
    Ad            NVARCHAR(50)    NOT NULL,
    Soyad         NVARCHAR(50)    NOT NULL,
    Telefon       VARCHAR(15)     NOT NULL,
    Email         NVARCHAR(120)   NULL,
    Adres         NVARCHAR(250)   NULL,
    AktifMi       BIT             NOT NULL CONSTRAINT DF_Musteriler_AktifMi DEFAULT (1),
    SilindiMi     BIT             NOT NULL CONSTRAINT DF_Musteriler_SilindiMi DEFAULT (0),
    KayitTarihi   DATETIME2(0)    NOT NULL CONSTRAINT DF_Musteriler_Kayit DEFAULT (SYSDATETIME()),

    CONSTRAINT PK_Musteriler             PRIMARY KEY CLUSTERED (MusteriID),
    CONSTRAINT UQ_Musteriler_Telefon     UNIQUE (Telefon),
    CONSTRAINT CK_Musteriler_Ad          CHECK (LEN(LTRIM(RTRIM(Ad))) >= 2),
    CONSTRAINT CK_Musteriler_Telefon     CHECK (Telefon LIKE '[0-9]%' AND LEN(Telefon) BETWEEN 10 AND 15)
);
GO

/* ------------------------------------------------------------------------------------
   4) TEDARIKCILER
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.Tedarikciler
(
    TedarikciID   INT             IDENTITY(1,1) NOT NULL,
    FirmaAdi      NVARCHAR(120)   NOT NULL,
    YetkiliKisi   NVARCHAR(100)   NULL,
    Telefon       VARCHAR(15)     NULL,
    Email         NVARCHAR(120)   NULL,
    Adres         NVARCHAR(250)   NULL,
    VergiNo       VARCHAR(11)     NULL,
    AktifMi       BIT             NOT NULL CONSTRAINT DF_Tedarikciler_AktifMi DEFAULT (1),
    KayitTarihi   DATETIME2(0)    NOT NULL CONSTRAINT DF_Tedarikciler_Kayit DEFAULT (SYSDATETIME()),

    CONSTRAINT PK_Tedarikciler          PRIMARY KEY CLUSTERED (TedarikciID),
    CONSTRAINT UQ_Tedarikciler_Firma    UNIQUE (FirmaAdi),
    CONSTRAINT CK_Tedarikciler_VergiNo  CHECK (VergiNo IS NULL OR LEN(VergiNo) = 10 OR LEN(VergiNo) = 11)
);
GO

/* ------------------------------------------------------------------------------------
   5) MASALAR
   - Masa numarası benzersizdir. Bölüm bilgisi burada tutulur (3N).
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.Masalar
(
    MasaID       INT           IDENTITY(1,1) NOT NULL,
    MasaNo       VARCHAR(10)   NOT NULL,
    Kapasite     TINYINT       NOT NULL,
    Bolum        NVARCHAR(40)  NOT NULL,
    AktifMi      BIT           NOT NULL CONSTRAINT DF_Masalar_AktifMi DEFAULT (1),
    /* Rezervasyon: masa boşken önceden ayrılabilir (sarı "REZERVE" kartı).
       Adisyon açıldığında sp_Adisyonlar_Ekle rezervasyonu otomatik temizler. */
    RezerveMi    BIT           NOT NULL CONSTRAINT DF_Masalar_RezerveMi DEFAULT (0),
    RezerveSaat  DATETIME2(0)  NULL,
    RezerveNot   NVARCHAR(100) NULL,

    CONSTRAINT PK_Masalar          PRIMARY KEY CLUSTERED (MasaID),
    CONSTRAINT UQ_Masalar_MasaNo   UNIQUE (MasaNo),
    CONSTRAINT CK_Masalar_Kapasite CHECK (Kapasite BETWEEN 1 AND 30),
    CONSTRAINT CK_Masalar_Rezerve  CHECK (RezerveMi = 1 OR (RezerveSaat IS NULL AND RezerveNot IS NULL))
);
GO

/* ------------------------------------------------------------------------------------
   6) GARSONLAR (Personel)
   - Siparişi hangi garsonun aldığı Siparisler.GarsonID ile kayıt altına alınır.
   - Garson adı yalnızca burada tutulur (3N). "Ayın çalışanı" bu tablo üzerinden
     Siparisler ile ilişkilendirilerek hesaplanır (sp_AyinCalisani).
   - SifreHash: uygulamaya giriş şifresinin SHA-256 özeti (VARBINARY(32)).
     Düz metin şifre asla saklanmaz; başlangıç şifresi 1234'tür.
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.Garsonlar
(
    GarsonID    INT           IDENTITY(1,1) NOT NULL,
    AdSoyad     NVARCHAR(60)  NOT NULL,
    SifreHash   VARBINARY(32) NOT NULL,
    AktifMi     BIT           NOT NULL CONSTRAINT DF_Garsonlar_AktifMi DEFAULT (1),
    KayitTarihi DATETIME2(0)  NOT NULL CONSTRAINT DF_Garsonlar_Kayit DEFAULT (SYSDATETIME()),

    CONSTRAINT PK_Garsonlar           PRIMARY KEY CLUSTERED (GarsonID),
    CONSTRAINT UQ_Garsonlar_AdSoyad   UNIQUE (AdSoyad),
    CONSTRAINT CK_Garsonlar_AdSoyad   CHECK (LEN(LTRIM(RTRIM(AdSoyad))) >= 2)
);
GO

/* ------------------------------------------------------------------------------------
   7) ADISYONLAR (Satış başlığı)
   - AdisyonNo, SEQUENCE ile otomatik üretilir (AD-01001, AD-01002 ...).
   - Toplam tutar BİLİNÇLİ OLARAK saklanmaz → siparişlerden hesaplanır (3N).
   - Durum: Acik / Kapali / Iptal
   ------------------------------------------------------------------------------------ */
CREATE SEQUENCE dbo.SQ_AdisyonNo
    AS INT
    START WITH 1001
    INCREMENT BY 1
    MINVALUE 1001
    CACHE 50;
GO

CREATE TABLE dbo.Adisyonlar
(
    AdisyonID      INT             IDENTITY(1,1) NOT NULL,
    AdisyonNo      VARCHAR(10)     NOT NULL
                   CONSTRAINT DF_Adisyonlar_No
                   DEFAULT ('AD-' + RIGHT('00000' + CAST(NEXT VALUE FOR dbo.SQ_AdisyonNo AS VARCHAR(10)), 5)),
    MusteriID      INT             NULL,
    MasaID         INT             NOT NULL,
    AcilisTarihi   DATETIME2(0)    NOT NULL CONSTRAINT DF_Adisyonlar_Acilis DEFAULT (SYSDATETIME()),
    KapanisTarihi  DATETIME2(0)    NULL,
    Durum          VARCHAR(10)     NOT NULL CONSTRAINT DF_Adisyonlar_Durum DEFAULT ('Acik'),
    IndirimOrani   DECIMAL(5,2)    NOT NULL CONSTRAINT DF_Adisyonlar_Indirim DEFAULT (0),
    Aciklama       NVARCHAR(250)   NULL,

    CONSTRAINT PK_Adisyonlar              PRIMARY KEY CLUSTERED (AdisyonID),
    CONSTRAINT UQ_Adisyonlar_No           UNIQUE (AdisyonNo),
    CONSTRAINT FK_Adisyonlar_Musteriler   FOREIGN KEY (MusteriID) REFERENCES dbo.Musteriler (MusteriID),
    CONSTRAINT FK_Adisyonlar_Masalar      FOREIGN KEY (MasaID)    REFERENCES dbo.Masalar (MasaID),
    CONSTRAINT CK_Adisyonlar_Durum        CHECK (Durum IN ('Acik', 'Kapali', 'Iptal')),
    CONSTRAINT CK_Adisyonlar_Indirim      CHECK (IndirimOrani BETWEEN 0 AND 100),
    CONSTRAINT CK_Adisyonlar_Tarih        CHECK (KapanisTarihi IS NULL OR KapanisTarihi >= AcilisTarihi)
);
GO

/* ------------------------------------------------------------------------------------
   8) SIPARISLER (Adisyon satırları)
   - Bir satır = bir menü + adet. BirimFiyat, satış anındaki fiyatın kopyasıdır
     (tarihsel/finansal veri — 3N'ye aykırı değil, bilinçli snapshot).
   - GarsonID: siparişi alan garson (kim aldı?). Eski/aktarılmış kayıtlarda NULL olabilir.
   - Durum: Hazirlaniyor / ServisEdildi / Iptal
     (Hazirlaniyor = teslim edilmedi, ServisEdildi = teslim edildi)
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.Siparisler
(
    SiparisID     INT             IDENTITY(1,1) NOT NULL,
    AdisyonID     INT             NOT NULL,
    MenuID        INT             NOT NULL,
    Adet          SMALLINT        NOT NULL,
    BirimFiyat    DECIMAL(10,2)   NOT NULL,
    Durum         VARCHAR(15)     NOT NULL CONSTRAINT DF_Siparisler_Durum DEFAULT ('Hazirlaniyor'),
    SiparisTarihi DATETIME2(0)    NOT NULL CONSTRAINT DF_Siparisler_Tarih DEFAULT (SYSDATETIME()),
    Notlar        NVARCHAR(200)   NULL,
    GarsonID      INT             NULL,

    CONSTRAINT PK_Siparisler             PRIMARY KEY CLUSTERED (SiparisID),
    CONSTRAINT FK_Siparisler_Adisyonlar  FOREIGN KEY (AdisyonID) REFERENCES dbo.Adisyonlar (AdisyonID),
    CONSTRAINT FK_Siparisler_Menuler     FOREIGN KEY (MenuID)    REFERENCES dbo.Menuler (MenuID),
    CONSTRAINT FK_Siparisler_Garsonlar   FOREIGN KEY (GarsonID)  REFERENCES dbo.Garsonlar (GarsonID),
    CONSTRAINT CK_Siparisler_Adet        CHECK (Adet > 0),
    CONSTRAINT CK_Siparisler_Fiyat       CHECK (BirimFiyat > 0),
    CONSTRAINT CK_Siparisler_Durum       CHECK (Durum IN ('Hazirlaniyor', 'ServisEdildi', 'Iptal'))
);
GO

/* ------------------------------------------------------------------------------------
   9) TEDARIKCIMENULER (N:N ara tablo)
   - Bir menü birden çok tedarikçiden, bir tedarikçi birden çok menü tedarik edebilir.
   - Birleşik PK → 2N/3N uyumlu; tedarik fiyatı anahtar çiftine bağlıdır.
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.TedarikciMenuler
(
    TedarikciID      INT             NOT NULL,
    MenuID           INT             NOT NULL,
    TedarikFiyati    DECIMAL(10,2)   NOT NULL,
    TedarikSuresiGun TINYINT         NOT NULL CONSTRAINT DF_TedarikciMenuler_Sure DEFAULT (1),

    CONSTRAINT PK_TedarikciMenuler          PRIMARY KEY CLUSTERED (TedarikciID, MenuID),
    CONSTRAINT FK_TedarikciMenuler_Tedarikci FOREIGN KEY (TedarikciID) REFERENCES dbo.Tedarikciler (TedarikciID),
    CONSTRAINT FK_TedarikciMenuler_Menuler   FOREIGN KEY (MenuID)      REFERENCES dbo.Menuler (MenuID),
    CONSTRAINT CK_TedarikciMenuler_Fiyat     CHECK (TedarikFiyati > 0),
    CONSTRAINT CK_TedarikciMenuler_Sure      CHECK (TedarikSuresiGun BETWEEN 0 AND 365)
);
GO

/* ------------------------------------------------------------------------------------
   10) ISLEMLOGLARI (Audit / denetim)
   - Trigger'lar tarafından otomatik doldurulur.
   - Altyapı tablosu; iş mantığı için CRUD hedefli değildir (yine de SP'leri vardır).
   ------------------------------------------------------------------------------------ */
CREATE TABLE dbo.IslemLoglari
(
    LogID      BIGINT          IDENTITY(1,1) NOT NULL,
    TabloAdi   SYSNAME         NOT NULL,
    IslemTuru  VARCHAR(10)     NOT NULL,
    KayitID    INT             NULL,
    Aciklama   NVARCHAR(400)   NULL,
    Kullanici  SYSNAME         NOT NULL CONSTRAINT DF_IslemLoglari_Kullanici DEFAULT (SUSER_SNAME()),
    LogTarihi  DATETIME2(0)    NOT NULL CONSTRAINT DF_IslemLoglari_Tarih DEFAULT (SYSDATETIME()),

    CONSTRAINT PK_IslemLoglari          PRIMARY KEY CLUSTERED (LogID),
    CONSTRAINT CK_IslemLoglari_Tur      CHECK (IslemTuru IN ('INSERT', 'UPDATE', 'DELETE')),
    CONSTRAINT CK_IslemLoglari_Tablo    CHECK (LEN(TabloAdi) > 0)
);
GO

PRINT '✔ 10 tablo, PK/FK/UNIQUE/CHECK kısıtları ve SQ_AdisyonNo sequence oluşturuldu.';
GO

/* ==================================================================================
   KAYNAK: Table/02_Indexler.sql
   ================================================================================== */
/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Table/02_Indexler.sql
  AMAÇ       : Primary Key DIŞINDA, arama/sorgu performansı için 16 nonclustered
               index oluşturmak. (Filtreli unique index: bir masada tek açık adisyon)
  NOT        : CREATE INDEX ... DROP_EXISTING yerine IF EXISTS kontrolü kullanılır;
               dosya tekrar çalıştırılabilir.
**************************************************************************************/

USE RestoranOtomasyon;
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

/* ---- MÜŞTERİLER ---------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Musteriler_AdSoyad' AND object_id = OBJECT_ID('dbo.Musteriler'))
    CREATE NONCLUSTERED INDEX IX_Musteriler_AdSoyad
        ON dbo.Musteriler (Soyad, Ad)
        INCLUDE (Telefon, Email, AktifMi)
        WITH (FILLFACTOR = 90);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Musteriler_Email' AND object_id = OBJECT_ID('dbo.Musteriler'))
    CREATE NONCLUSTERED INDEX IX_Musteriler_Email
        ON dbo.Musteriler (Email)
        WHERE Email IS NOT NULL
        WITH (FILLFACTOR = 90);
GO

/* ---- MENULER ------------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Menuler_MenuAdi' AND object_id = OBJECT_ID('dbo.Menuler'))
    CREATE NONCLUSTERED INDEX IX_Menuler_MenuAdi
        ON dbo.Menuler (MenuAdi)
        INCLUDE (Fiyat, KategoriID, AktifMi)
        WITH (FILLFACTOR = 90);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Menuler_Kategori_Fiyat' AND object_id = OBJECT_ID('dbo.Menuler'))
    CREATE NONCLUSTERED INDEX IX_Menuler_Kategori_Fiyat
        ON dbo.Menuler (KategoriID, Fiyat DESC)
        INCLUDE (MenuAdi, AktifMi)
        WITH (FILLFACTOR = 90);
GO

/* ---- ADISYONLAR ---------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Adisyonlar_MusteriID' AND object_id = OBJECT_ID('dbo.Adisyonlar'))
    CREATE NONCLUSTERED INDEX IX_Adisyonlar_MusteriID
        ON dbo.Adisyonlar (MusteriID)
        INCLUDE (AcilisTarihi, Durum, MasaID)
        WITH (FILLFACTOR = 90);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Adisyonlar_Durum_Acilis' AND object_id = OBJECT_ID('dbo.Adisyonlar'))
    CREATE NONCLUSTERED INDEX IX_Adisyonlar_Durum_Acilis
        ON dbo.Adisyonlar (Durum, AcilisTarihi)
        INCLUDE (MasaID, MusteriID, IndirimOrani)
        WITH (FILLFACTOR = 90);
GO

/* Bir masada aynı anda yalnızca BİR açık adisyon olabilir (iş kuralı + hız) */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_Adisyonlar_Masa_Acik' AND object_id = OBJECT_ID('dbo.Adisyonlar'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_Adisyonlar_Masa_Acik
        ON dbo.Adisyonlar (MasaID)
        WHERE Durum = 'Acik'
        WITH (FILLFACTOR = 90);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Adisyonlar_KapanisTarihi' AND object_id = OBJECT_ID('dbo.Adisyonlar'))
    CREATE NONCLUSTERED INDEX IX_Adisyonlar_KapanisTarihi
        ON dbo.Adisyonlar (KapanisTarihi)
        WHERE KapanisTarihi IS NOT NULL
        WITH (FILLFACTOR = 90);
GO

/* ---- SIPARISLER ---------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Siparisler_AdisyonID' AND object_id = OBJECT_ID('dbo.Siparisler'))
    CREATE NONCLUSTERED INDEX IX_Siparisler_AdisyonID
        ON dbo.Siparisler (AdisyonID)
        INCLUDE (MenuID, Adet, BirimFiyat, Durum)
        WITH (FILLFACTOR = 90);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Siparisler_MenuID' AND object_id = OBJECT_ID('dbo.Siparisler'))
    CREATE NONCLUSTERED INDEX IX_Siparisler_MenuID
        ON dbo.Siparisler (MenuID)
        INCLUDE (AdisyonID, Adet, BirimFiyat)
        WITH (FILLFACTOR = 90);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Siparisler_Tarih' AND object_id = OBJECT_ID('dbo.Siparisler'))
    CREATE NONCLUSTERED INDEX IX_Siparisler_Tarih
        ON dbo.Siparisler (SiparisTarihi)
        INCLUDE (AdisyonID, MenuID, Adet)
        WITH (FILLFACTOR = 90);
GO

/* Garson bazlı "ayın çalışanı" sorgusu ve garson filtresi için */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Siparisler_Garson_Tarih' AND object_id = OBJECT_ID('dbo.Siparisler'))
    CREATE NONCLUSTERED INDEX IX_Siparisler_Garson_Tarih
        ON dbo.Siparisler (GarsonID, SiparisTarihi)
        INCLUDE (Adet, BirimFiyat, Durum)
        WHERE GarsonID IS NOT NULL
        WITH (FILLFACTOR = 90);
GO

/* ---- TEDARIKCILER / TEDARIKCIMENULER ------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Tedarikciler_FirmaAdi' AND object_id = OBJECT_ID('dbo.Tedarikciler'))
    CREATE NONCLUSTERED INDEX IX_Tedarikciler_FirmaAdi
        ON dbo.Tedarikciler (FirmaAdi)
        INCLUDE (Telefon, Email, AktifMi)
        WITH (FILLFACTOR = 90);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TedarikciMenuler_MenuID' AND object_id = OBJECT_ID('dbo.TedarikciMenuler'))
    CREATE NONCLUSTERED INDEX IX_TedarikciMenuler_MenuID
        ON dbo.TedarikciMenuler (MenuID)
        INCLUDE (TedarikciID, TedarikFiyati, TedarikSuresiGun)
        WITH (FILLFACTOR = 90);
GO

/* ---- MASALAR ------------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_Masalar_Bolum' AND object_id = OBJECT_ID('dbo.Masalar'))
    CREATE NONCLUSTERED INDEX IX_Masalar_Bolum
        ON dbo.Masalar (Bolum)
        INCLUDE (MasaNo, Kapasite, AktifMi)
        WITH (FILLFACTOR = 90);
GO

/* ---- ISLEMLOGLARI -------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_IslemLoglari_Tablo_Tarih' AND object_id = OBJECT_ID('dbo.IslemLoglari'))
    CREATE NONCLUSTERED INDEX IX_IslemLoglari_Tablo_Tarih
        ON dbo.IslemLoglari (TabloAdi, LogTarihi DESC)
        INCLUDE (IslemTuru, KayitID, Kullanici)
        WITH (FILLFACTOR = 90);
GO

PRINT '✔ 16 adet nonclustered index oluşturuldu (PK index''leri hariç).';
GO

/* ==================================================================================
   KAYNAK: Table/03_Triggerlar.sql
   ================================================================================== */
/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Table/03_Triggerlar.sql
  AMAÇ       : 3 tablo için INSERT / UPDATE / DELETE AFTER trigger'ları (3 × 3 = 9)
               + Musteriler için INSTEAD OF DELETE (soft delete) trigger'ı (1).
               Tüm işlemler IslemLoglari tablosuna denetim kaydı olarak yazılır.
  KULLANICI  : fn_AktifKullanici() → uygulama oturumundaki kullanıcı adı
               (SESSION_CONTEXT(N'Kullanici')); yoksa SQL Server oturum açma adı.
               Böylece işlem günlüğünde "işlemi kim yaptı?" sorusu net cevaplanır.
  TABLOLAR   : Menuler, Adisyonlar, Siparisler  (+ Musteriler INSTEAD OF DELETE)
**************************************************************************************/

USE RestoranOtomasyon;
GO
SET NOCOUNT ON;
GO

/* ====================================================================================
   0) AKTİF KULLANICI FONKSİYONU
   - Uygulama her bağlantıda sp_set_session_context ile giriş yapan kullanıcının
     adını (ör. 'Ayşe Demir' veya 'Patron') SESSION_CONTEXT'e yazar.
   - Trigger'lar ve log SP'leri bu fonksiyon üzerinden kullanıcı adını alır.
   - Bağlam yoksa (SSMS'ten doğrudan SQL çalıştırma) Windows/SQL oturum adına düşer.
   ==================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_AktifKullanici()
RETURNS NVARCHAR(128)
AS
BEGIN
    RETURN COALESCE(CONVERT(NVARCHAR(128), SESSION_CONTEXT(N'Kullanici')),
                    CONVERT(NVARCHAR(128), SUSER_SNAME()));
END
GO

/* ====================================================================================
   1) MENULER — INSERT / UPDATE / DELETE
   ==================================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_Menuler_Insert
ON dbo.Menuler
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted WHERE Fiyat <= 0 OR LEN(LTRIM(RTRIM(MenuAdi))) < 2)
    BEGIN
        THROW 51001, N'Menü fiyatı 0''dan büyük ve menü adı en az 2 karakter olmalıdır.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Menuler', 'INSERT', i.MenuID,
           CONCAT(N'Yeni menü eklendi: ', i.MenuAdi,
                  N' · Fiyat: ', CONVERT(NVARCHAR(20), i.Fiyat), N' ₺'),
           dbo.fn_AktifKullanici()
    FROM inserted AS i;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Menuler_Update
ON dbo.Menuler
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Menuler', 'UPDATE', i.MenuID,
           CONCAT(N'Menü güncellendi: ', d.MenuAdi,
                  CASE WHEN d.MenuAdi <> i.MenuAdi THEN N' → ' + i.MenuAdi ELSE N'' END,
                  N' · Fiyat: ', CONVERT(NVARCHAR(20), d.Fiyat), N' ₺ → ',
                  CONVERT(NVARCHAR(20), i.Fiyat), N' ₺',
                  CASE WHEN d.AktifMi <> i.AktifMi
                       THEN N' · Durum: ' + CASE WHEN i.AktifMi = 1 THEN N'aktif' ELSE N'pasif' END
                       ELSE N'' END),
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.MenuID = i.MenuID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Menuler_Delete
ON dbo.Menuler
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Menuler', 'DELETE', d.MenuID,
           CONCAT(N'Menü silindi: ', d.MenuAdi,
                  N' · Son fiyat: ', CONVERT(NVARCHAR(20), d.Fiyat), N' ₺'),
           dbo.fn_AktifKullanici()
    FROM deleted AS d;
END
GO

/* ====================================================================================
   2) ADISYONLAR — INSERT / UPDATE / DELETE
   ==================================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_Adisyonlar_Insert
ON dbo.Adisyonlar
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    /* Pasif masaya adisyon açılamaz */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN dbo.Masalar AS m ON m.MasaID = i.MasaID
               WHERE m.AktifMi = 0)
    BEGIN
        THROW 51010, N'Pasif (kullanım dışı) masaya adisyon açılamaz.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Adisyonlar', 'INSERT', i.AdisyonID,
           CONCAT(N'Yeni adisyon açıldı: ', i.AdisyonNo, N' · Masa ', m.MasaNo,
                  N' · İndirim: %', i.IndirimOrani),
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN dbo.Masalar AS m ON m.MasaID = i.MasaID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Adisyonlar_Update
ON dbo.Adisyonlar
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    /* Kapanmış/iptal edilmiş adisyon yeniden açılamaz */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN deleted  AS d ON d.AdisyonID = i.AdisyonID
               WHERE d.Durum IN ('Kapali', 'Iptal') AND i.Durum = 'Acik')
    BEGIN
        THROW 51011, N'Kapanmış veya iptal edilmiş adisyon yeniden açılamaz.', 1;
    END

    /* Adisyon başka bir masaya taşınamaz */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN deleted  AS d ON d.AdisyonID = i.AdisyonID
               WHERE d.MasaID <> i.MasaID)
    BEGIN
        THROW 51012, N'Adisyon başka bir masaya taşınamaz; yeni adisyon açın.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Adisyonlar', 'UPDATE', i.AdisyonID,
           CASE
               WHEN d.Durum = 'Acik' AND i.Durum = 'Kapali'
                   THEN CONCAT(N'Hesap kapatıldı: ', i.AdisyonNo, N' · Masa ', m.MasaNo)
               WHEN d.Durum = 'Acik' AND i.Durum = 'Iptal'
                   THEN CONCAT(N'Adisyon iptal edildi: ', i.AdisyonNo, N' · Masa ', m.MasaNo)
               WHEN d.IndirimOrani <> i.IndirimOrani
                   THEN CONCAT(N'İndirim uygulandı: ', i.AdisyonNo, N' · Masa ', m.MasaNo,
                               N' · %', d.IndirimOrani, N' → %', i.IndirimOrani)
               WHEN ISNULL(d.MusteriID, 0) <> ISNULL(i.MusteriID, 0)
                   THEN CONCAT(N'Adisyon müşterisi güncellendi: ', i.AdisyonNo, N' · Masa ', m.MasaNo)
               ELSE CONCAT(N'Adisyon güncellendi: ', i.AdisyonNo, N' · Masa ', m.MasaNo,
                           N' · Durum: ', d.Durum, N' → ', i.Durum,
                           N' · İndirim: %', d.IndirimOrani, N' → %', i.IndirimOrani)
           END,
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.AdisyonID = i.AdisyonID
    INNER JOIN dbo.Masalar AS m ON m.MasaID = i.MasaID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Adisyonlar_Delete
ON dbo.Adisyonlar
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Adisyonlar', 'DELETE', d.AdisyonID,
           CONCAT(N'Adisyon silindi: ', d.AdisyonNo, N' · Masa ', m.MasaNo),
           dbo.fn_AktifKullanici()
    FROM deleted AS d
    INNER JOIN dbo.Masalar AS m ON m.MasaID = d.MasaID;
END
GO

/* ====================================================================================
   3) SIPARISLER — INSERT / UPDATE / DELETE
   ==================================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_Siparisler_Insert
ON dbo.Siparisler
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    /* Kapalı veya iptal edilmiş adisyona sipariş eklenemez */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN dbo.Adisyonlar AS a ON a.AdisyonID = i.AdisyonID
               WHERE a.Durum <> 'Acik')
    BEGIN
        THROW 51020, N'Kapalı veya iptal edilmiş adisyona sipariş eklenemez.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Siparisler', 'INSERT', i.SiparisID,
           CONCAT(N'Yeni sipariş: ', mn.MenuAdi, N' x ', i.Adet,
                  N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')',
                  N' · Garson: ', ISNULL(g.AdSoyad, N'Belirtilmedi')),
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID = i.MenuID
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = i.AdisyonID
    INNER JOIN dbo.Masalar    AS m  ON m.MasaID = a.MasaID
    LEFT  JOIN dbo.Garsonlar  AS g  ON g.GarsonID = i.GarsonID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Siparisler_Update
ON dbo.Siparisler
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    /* Siparişin adisyonu (satış başlığı) değiştirilemez */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN deleted  AS d ON d.SiparisID = i.SiparisID
               WHERE d.AdisyonID <> i.AdisyonID)
    BEGIN
        THROW 51021, N'Sipariş başka bir adisyona taşınamaz.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Siparisler', 'UPDATE', i.SiparisID,
           CASE
               WHEN d.Durum <> i.Durum AND i.Durum = 'ServisEdildi'
                   THEN CONCAT(N'Sipariş teslim edildi: ', mn.MenuAdi, N' x ', i.Adet,
                               N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')')
               WHEN d.Durum <> i.Durum AND i.Durum = 'Iptal'
                   THEN CONCAT(N'Sipariş iptal edildi: ', mn.MenuAdi, N' x ', i.Adet,
                               N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')')
               WHEN d.Durum <> i.Durum AND i.Durum = 'Hazirlaniyor'
                   THEN CONCAT(N'Sipariş yeniden hazırlanıyor: ', mn.MenuAdi, N' x ', i.Adet,
                               N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')')
               WHEN d.Adet <> i.Adet
                   THEN CONCAT(N'Sipariş adedi güncellendi: ', mn.MenuAdi, N' ',
                               d.Adet, N' → ', i.Adet, N' · Masa ', m.MasaNo)
               ELSE CONCAT(N'Sipariş güncellendi: ', mn.MenuAdi, N' · Masa ', m.MasaNo,
                           N' (', a.AdisyonNo, N')',
                           CASE WHEN d.BirimFiyat <> i.BirimFiyat
                                THEN N' · Fiyat: ' + CONVERT(NVARCHAR(20), d.BirimFiyat) +
                                     N' ₺ → ' + CONVERT(NVARCHAR(20), i.BirimFiyat) + N' ₺'
                                ELSE N'' END)
           END,
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.SiparisID = i.SiparisID
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID = i.MenuID
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = i.AdisyonID
    INNER JOIN dbo.Masalar    AS m  ON m.MasaID = a.MasaID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Siparisler_Delete
ON dbo.Siparisler
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Siparisler', 'DELETE', d.SiparisID,
           CONCAT(N'Sipariş silindi: ', mn.MenuAdi, N' x ', d.Adet,
                  N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')'),
           dbo.fn_AktifKullanici()
    FROM deleted AS d
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID = d.MenuID
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = d.AdisyonID
    INNER JOIN dbo.Masalar    AS m  ON m.MasaID = a.MasaID;
END
GO

/* ====================================================================================
   4) MUSTERILER — INSTEAD OF DELETE (Soft Delete)
   - Fiziksel silme yapılmaz; müşteri kaydı maskelenerek pasife alınır.
   - Böylece geçmiş adisyonlar (FK) bozulmaz, KVKK benzeri veri maskeleme sağlanır.
   ==================================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_Musteriler_InsteadOf_Delete
ON dbo.Musteriler
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    /* Silmeden önce kimin silindiğini logla */
    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Musteriler', 'DELETE', d.MusteriID,
           CONCAT(N'Müşteri silindi (bilgileri maskelendi): ', d.Ad, N' ', d.Soyad,
                  N' · Telefon: ', d.Telefon),
           dbo.fn_AktifKullanici()
    FROM deleted AS d;

    /* Fiziksel DELETE yerine maskeleme + pasife alma */
    UPDATE m
       SET m.Ad       = N'Silinmis',
           m.Soyad    = N'Musteri',
           m.Telefon  = RIGHT('900000000000000' + CAST(m.MusteriID AS VARCHAR(10)), 15),
           m.Email    = NULL,
           m.Adres    = NULL,
           m.AktifMi  = 0,
           m.SilindiMi = 1
    FROM dbo.Musteriler AS m
    INNER JOIN deleted  AS d ON d.MusteriID = m.MusteriID
    WHERE m.SilindiMi = 0;
END
GO

PRINT '✔ 10 trigger + fn_AktifKullanici oluşturuldu (9 AFTER + 1 INSTEAD OF DELETE).';
GO

/* ==================================================================================
   KAYNAK: View/01_vw_AdisyonOzet.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_AdisyonOzet
  AMAÇ       : Adisyon bazında ürün adedi, brüt tutar, indirim ve net tutarı hesaplar.
  NOT        : Toplam tutar tabloda SAKLANMAZ; 3N gereği burada siparişlerden türetilir.
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_AdisyonOzet
AS
WITH SiparisOzet AS
(
    SELECT  s.AdisyonID,
            COUNT(*)                    AS UrunCesidi,
            SUM(s.Adet)                 AS ToplamAdet,
            SUM(s.Adet * s.BirimFiyat)  AS BrutTutar
    FROM dbo.Siparisler AS s
    WHERE s.Durum <> 'Iptal'
    GROUP BY s.AdisyonID
)
SELECT  a.AdisyonID,
        a.AdisyonNo,
        a.MasaID,
        m.MasaNo,
        m.Bolum,
        a.MusteriID,
        CONCAT(mu.Ad, N' ', mu.Soyad)                                   AS MusteriAdSoyad,
        a.AcilisTarihi,
        a.KapanisTarihi,
        a.Durum,
        a.IndirimOrani,
        a.Aciklama,
        ISNULL(so.UrunCesidi, 0)                                        AS UrunCesidi,
        ISNULL(so.ToplamAdet, 0)                                        AS ToplamAdet,
        CAST(ISNULL(so.BrutTutar, 0) AS DECIMAL(12,2))                  AS BrutTutar,
        CAST(ISNULL(so.BrutTutar, 0) * a.IndirimOrani / 100.0
             AS DECIMAL(12,2))                                          AS IndirimTutari,
        CAST(ISNULL(so.BrutTutar, 0) * (1 - a.IndirimOrani / 100.0)
             AS DECIMAL(12,2))                                          AS NetTutar
FROM dbo.Adisyonlar AS a
INNER JOIN dbo.Masalar    AS m  ON m.MasaID   = a.MasaID
LEFT  JOIN dbo.Musteriler AS mu ON mu.MusteriID = a.MusteriID
LEFT  JOIN SiparisOzet    AS so ON so.AdisyonID = a.AdisyonID;
GO

/* ==================================================================================
   KAYNAK: View/02_vw_AktifAdisyonlar.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_AktifAdisyonlar
  AMAÇ       : Halen açık (Durum = 'Acik') adisyonları ve anlık tutarlarını listeler.
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_AktifAdisyonlar
AS
SELECT  AdisyonID,
        AdisyonNo,
        MasaNo,
        Bolum,
        MusteriID,
        MusteriAdSoyad,
        AcilisTarihi,
        DATEDIFF(MINUTE, AcilisTarihi, SYSDATETIME()) AS AcikKalmaSuresiDk,
        UrunCesidi,
        ToplamAdet,
        BrutTutar,
        IndirimTutari,
        NetTutar
FROM dbo.vw_AdisyonOzet
WHERE Durum = 'Acik';
GO

/* ==================================================================================
   KAYNAK: View/03_vw_EnPahaliMenuler.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_EnPahaliMenuler
  AMAÇ       : En pahalı 10 menüyü kategori, fiyat sırası ve en uygun tedarik fiyatıyla
               listeler. (Özel sorgu: "en pahalı ürün/menü")
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_EnPahaliMenuler
AS
SELECT  TOP (10)
        DENSE_RANK() OVER (ORDER BY mn.Fiyat DESC) AS FiyatSirasi,
        mn.MenuID,
        mn.MenuAdi,
        k.KategoriAdi,
        mn.Fiyat,
        mn.HazirlamaSuresiDk,
        mn.AktifMi,
        (SELECT MIN(tm.TedarikFiyati)
         FROM dbo.TedarikciMenuler AS tm
         WHERE tm.MenuID = mn.MenuID)                  AS EnUygunTedarikFiyati
FROM dbo.Menuler AS mn
INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
ORDER BY mn.Fiyat DESC, mn.MenuAdi;
GO

/* ==================================================================================
   KAYNAK: View/04_vw_MusteriSiparisOzeti.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_MusteriSiparisOzeti
  AMAÇ       : Müşteri bazında adisyon sayısı, ürün adedi, toplam harcama ve
               "en çok sipariş/ürün alan müşteri" sıralamalarını üretir.
  NOT        : İptal adisyon ve iptal siparişler hesaba katılmaz.
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_MusteriSiparisOzeti
AS
SELECT  mu.MusteriID,
        CONCAT(mu.Ad, N' ', mu.Soyad)                                  AS MusteriAdSoyad,
        mu.Telefon,
        mu.Email,
        COUNT(DISTINCT a.AdisyonID)                                    AS AdisyonSayisi,
        ISNULL(SUM(s.Adet), 0)                                         AS UrunAdedi,
        CAST(ISNULL(SUM(s.Adet * s.BirimFiyat), 0) AS DECIMAL(12,2))   AS ToplamHarcama,
        MAX(a.AcilisTarihi)                                            AS SonZiyaretTarihi,
        DENSE_RANK() OVER (ORDER BY ISNULL(SUM(s.Adet), 0) DESC)       AS UrunAdediSirasi,
        DENSE_RANK() OVER (ORDER BY ISNULL(SUM(s.Adet * s.BirimFiyat), 0) DESC) AS HarcamaSirasi
FROM dbo.Musteriler AS mu
LEFT JOIN dbo.Adisyonlar AS a
       ON a.MusteriID = mu.MusteriID
      AND a.Durum <> 'Iptal'
LEFT JOIN dbo.Siparisler AS s
       ON s.AdisyonID = a.AdisyonID
      AND s.Durum <> 'Iptal'
WHERE mu.SilindiMi = 0
GROUP BY mu.MusteriID, mu.Ad, mu.Soyad, mu.Telefon, mu.Email;
GO

/* ==================================================================================
   KAYNAK: View/05_vw_MenuSatisPerformansi.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_MenuSatisPerformansi
  AMAÇ       : Menü bazında sipariş sayısı, satılan adet, ciro ve satış sırası.
               (Özel sorgu: "en çok satan ürün/menü")
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_MenuSatisPerformansi
AS
SELECT  mn.MenuID,
        mn.MenuAdi,
        k.KategoriAdi,
        mn.Fiyat                                                       AS ListeFiyati,
        COUNT(s.SiparisID)                                             AS SiparisSayisi,
        ISNULL(SUM(s.Adet), 0)                                         AS SatilanAdet,
        CAST(ISNULL(SUM(s.Adet * s.BirimFiyat), 0) AS DECIMAL(12,2))   AS Ciro,
        DENSE_RANK() OVER (ORDER BY ISNULL(SUM(s.Adet), 0) DESC)       AS SatisSirasi
FROM dbo.Menuler AS mn
INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
LEFT JOIN dbo.Siparisler AS s
       ON s.MenuID = mn.MenuID
      AND s.Durum <> 'Iptal'
GROUP BY mn.MenuID, mn.MenuAdi, k.KategoriAdi, mn.Fiyat;
GO

/* ==================================================================================
   KAYNAK: View/06_vw_KategoriSatisOzeti.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_KategoriSatisOzeti
  AMAÇ       : Kategori bazında menü sayısı, satılan adet ve ciro.
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_KategoriSatisOzeti
AS
SELECT  k.KategoriID,
        k.KategoriAdi,
        COUNT(DISTINCT mn.MenuID)                                      AS MenuSayisi,
        COUNT(s.SiparisID)                                             AS SiparisSayisi,
        ISNULL(SUM(s.Adet), 0)                                         AS SatilanAdet,
        CAST(ISNULL(SUM(s.Adet * s.BirimFiyat), 0) AS DECIMAL(12,2))   AS Ciro
FROM dbo.Kategoriler AS k
LEFT JOIN dbo.Menuler AS mn ON mn.KategoriID = k.KategoriID
LEFT JOIN dbo.Siparisler AS s
       ON s.MenuID = mn.MenuID
      AND s.Durum <> 'Iptal'
GROUP BY k.KategoriID, k.KategoriAdi;
GO

/* ==================================================================================
   KAYNAK: View/07_vw_GunlukSatisRaporu.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_GunlukSatisRaporu
  AMAÇ       : Gün bazında adisyon sayısı, ürün adedi, brüt ciro, indirim ve net ciro.
  NOT        : Adisyon toplamları vw_AdisyonOzet üzerinden gelir (tek doğruluk kaynağı).
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_GunlukSatisRaporu
AS
SELECT  CAST(AcilisTarihi AS DATE)                                     AS Gun,
        COUNT(*)                                                       AS AdisyonSayisi,
        SUM(ToplamAdet)                                                AS UrunAdedi,
        CAST(SUM(BrutTutar)    AS DECIMAL(12,2))                       AS BrutCiro,
        CAST(SUM(IndirimTutari) AS DECIMAL(12,2))                      AS IndirimTutari,
        CAST(SUM(NetTutar)     AS DECIMAL(12,2))                       AS NetCiro,
        CAST(AVG(NetTutar)     AS DECIMAL(12,2))                       AS OrtalamaAdisyon
FROM dbo.vw_AdisyonOzet
WHERE Durum <> 'Iptal'
GROUP BY CAST(AcilisTarihi AS DATE);
GO

/* ==================================================================================
   KAYNAK: View/08_vw_TedarikciFiyatKarsilastirma.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_TedarikciFiyatKarsilastirma
  AMAÇ       : Her menü için tedarikçi fiyatlarını, fiyat sırasını, en düşük fiyatı ve
               en uygun tedarikçiye göre farkı gösterir. (Tedarikçi fiyat analizi)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_TedarikciFiyatKarsilastirma
AS
SELECT  mn.MenuID,
        mn.MenuAdi,
        k.KategoriAdi,
        t.TedarikciID,
        t.FirmaAdi,
        tm.TedarikFiyati,
        tm.TedarikSuresiGun,
        RANK() OVER (PARTITION BY mn.MenuID
                     ORDER BY tm.TedarikFiyati ASC, tm.TedarikSuresiGun ASC) AS FiyatSirasi,
        MIN(tm.TedarikFiyati) OVER (PARTITION BY mn.MenuID)                 AS EnDusukTedarikFiyati,
        CAST(tm.TedarikFiyati
             - MIN(tm.TedarikFiyati) OVER (PARTITION BY mn.MenuID)
             AS DECIMAL(10,2))                                              AS EnDusugeGoreFark
FROM dbo.TedarikciMenuler AS tm
INNER JOIN dbo.Menuler      AS mn ON mn.MenuID      = tm.MenuID
INNER JOIN dbo.Kategoriler  AS k  ON k.KategoriID   = mn.KategoriID
INNER JOIN dbo.Tedarikciler AS t  ON t.TedarikciID  = tm.TedarikciID;
GO

/* ==================================================================================
   KAYNAK: View/09_vw_AylikSatisRaporu.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_AylikSatisRaporu
  AMAÇ       : Ay bazında adisyon, ürün adedi, brüt/indirim/net ciro.
               (Özel sorgu 7'nin view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_AylikSatisRaporu
AS
SELECT  FORMAT(AcilisTarihi, 'yyyy-MM')                         AS Ay,
        COUNT(*)                                                AS AdisyonSayisi,
        SUM(ToplamAdet)                                         AS UrunAdedi,
        CAST(SUM(BrutTutar)     AS DECIMAL(12,2))               AS BrutCiro,
        CAST(SUM(IndirimTutari) AS DECIMAL(12,2))               AS IndirimTutari,
        CAST(SUM(NetTutar)      AS DECIMAL(12,2))               AS NetCiro
FROM dbo.vw_AdisyonOzet
WHERE Durum <> 'Iptal'
GROUP BY FORMAT(AcilisTarihi, 'yyyy-MM');
GO

/* ==================================================================================
   KAYNAK: View/10_vw_SatisKPI.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_SatisKPI
  AMAÇ       : Tek satırda genel işletme göstergeleri (adisyon, ürün, ciro, ortalama).
               (Özel sorgu 8'in view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_SatisKPI
AS
SELECT  COUNT(*)                                                AS ToplamAdisyon,
        SUM(CASE WHEN Durum = 'Acik'   THEN 1 ELSE 0 END)       AS AcikAdisyon,
        SUM(CASE WHEN Durum = 'Kapali' THEN 1 ELSE 0 END)       AS KapaliAdisyon,
        SUM(ToplamAdet)                                         AS ToplamUrun,
        CAST(SUM(BrutTutar) AS DECIMAL(12,2))                   AS ToplamBrutCiro,
        CAST(SUM(NetTutar)  AS DECIMAL(12,2))                   AS ToplamNetCiro,
        CAST(AVG(NetTutar)  AS DECIMAL(12,2))                   AS OrtalamaAdisyonTutari
FROM dbo.vw_AdisyonOzet
WHERE Durum <> 'Iptal';
GO

/* ==================================================================================
   KAYNAK: View/11_vw_SatilmayanMenuler.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_SatilmayanMenuler
  AMAÇ       : Hiç (iptal olmayan) sipariş almamış menüleri listeler.
               (Özel sorgu 10'un view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_SatilmayanMenuler
AS
SELECT  mn.MenuID,
        mn.MenuAdi,
        k.KategoriAdi,
        mn.Fiyat,
        mn.AktifMi
FROM dbo.Menuler AS mn
INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
WHERE NOT EXISTS (SELECT 1
                  FROM dbo.Siparisler AS s
                  WHERE s.MenuID = mn.MenuID AND s.Durum <> 'Iptal');
GO

/* ==================================================================================
   KAYNAK: View/12_vw_IndirimAnalizi.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_IndirimAnalizi
  AMAÇ       : İndirim oranına göre kapanmış adisyon sayısı ve ciro analizi.
               (Özel sorgu 12a'nın view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_IndirimAnalizi
AS
SELECT  IndirimOrani,
        COUNT(*)                                  AS AdisyonSayisi,
        CAST(SUM(BrutTutar)     AS DECIMAL(12,2)) AS BrutCiro,
        CAST(SUM(IndirimTutari) AS DECIMAL(12,2)) AS ToplamIndirim,
        CAST(SUM(NetTutar)      AS DECIMAL(12,2)) AS NetCiro
FROM dbo.vw_AdisyonOzet
WHERE Durum = 'Kapali'
GROUP BY IndirimOrani;
GO

/* ==================================================================================
   KAYNAK: View/13_vw_Son30GunMusteriHarcama.sql
   ================================================================================== */
/**************************************************************************************
  VIEW       : dbo.vw_Son30GunMusteriHarcama
  AMAÇ       : Son 30 gün içinde harcama yapan müşteriler, adisyon/ürün adedi, harcama
               ve harcama sırası. (Özel sorgu 12b'nin view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_Son30GunMusteriHarcama
AS
SELECT  mu.MusteriID,
        CONCAT(mu.Ad, N' ', mu.Soyad)                                  AS Musteri,
        COUNT(DISTINCT a.AdisyonID)                                    AS AdisyonSayisi,
        SUM(s.Adet)                                                    AS UrunAdedi,
        CAST(SUM(s.Adet * s.BirimFiyat) AS DECIMAL(12,2))              AS Harcama,
        DENSE_RANK() OVER (ORDER BY SUM(s.Adet * s.BirimFiyat) DESC)   AS HarcamaSirasi
FROM dbo.Musteriler AS mu
INNER JOIN dbo.Adisyonlar AS a
        ON a.MusteriID = mu.MusteriID
       AND a.AcilisTarihi >= DATEADD(DAY, -30, SYSDATETIME())
       AND a.Durum <> 'Iptal'
INNER JOIN dbo.Siparisler AS s
        ON s.AdisyonID = a.AdisyonID
       AND s.Durum <> 'Iptal'
GROUP BY mu.MusteriID, mu.Ad, mu.Soyad;
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/01_Musteriler.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/01_Musteriler.sql
  TABLO : dbo.Musteriler  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : Silme SP'si fiziksel silmez; INSTEAD OF DELETE trigger'ı soft delete yapar.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ================================ 1) EKLE ======================================== */
CREATE OR ALTER PROCEDURE dbo.sp_Musteriler_Ekle
    @Ad            NVARCHAR(50),
    @Soyad         NVARCHAR(50),
    @Telefon       VARCHAR(15),
    @Email         NVARCHAR(120) = NULL,
    @Adres         NVARCHAR(250) = NULL,
    @YeniMusteriID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @Ad      = LTRIM(RTRIM(@Ad));
        SET @Soyad   = LTRIM(RTRIM(@Soyad));
        SET @Telefon = LTRIM(RTRIM(@Telefon));

        IF @Ad IS NULL OR LEN(@Ad) < 2 OR @Soyad IS NULL OR LEN(@Soyad) < 2
            THROW 52101, N'Ad ve soyad en az 2 karakter olmalıdır.', 1;

        IF @Telefon IS NULL OR LEN(@Telefon) < 10
            THROW 52102, N'Telefon en az 10 karakter olmalıdır.', 1;

        IF @Email IS NOT NULL AND @Email NOT LIKE '%_@_%._%'
            THROW 52103, N'Geçersiz e-posta adresi.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Musteriler WHERE Telefon = @Telefon)
            THROW 52104, N'Bu telefon numarası ile kayıtlı bir müşteri zaten var.', 1;

        INSERT INTO dbo.Musteriler (Ad, Soyad, Telefon, Email, Adres)
        VALUES (@Ad, @Soyad, @Telefon, @Email, @Adres);

        SET @YeniMusteriID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniMusteriID AS MusteriID, N'Müşteri başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ================================ 2) LISTELE ===================================== */
CREATE OR ALTER PROCEDURE dbo.sp_Musteriler_Listele
    @Arama       NVARCHAR(100) = NULL,
    @SadeceAktif BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  mu.MusteriID,
            mu.Ad,
            mu.Soyad,
            CONCAT(mu.Ad, N' ', mu.Soyad)                   AS AdSoyad,
            mu.Telefon,
            mu.Email,
            mu.Adres,
            mu.AktifMi,
            mu.KayitTarihi,
            COUNT(a.AdisyonID)                              AS AdisyonSayisi
    FROM dbo.Musteriler AS mu
    LEFT JOIN dbo.Adisyonlar AS a
           ON a.MusteriID = mu.MusteriID
          AND a.Durum <> 'Iptal'
    WHERE mu.SilindiMi = 0
      AND (@SadeceAktif = 0 OR mu.AktifMi = 1)
      AND (@Arama IS NULL OR @Arama = N''
           OR mu.Ad LIKE N'%' + @Arama + N'%'
           OR mu.Soyad LIKE N'%' + @Arama + N'%'
           OR mu.Telefon LIKE N'%' + @Arama + N'%'
           OR ISNULL(mu.Email, N'') LIKE N'%' + @Arama + N'%')
    GROUP BY mu.MusteriID, mu.Ad, mu.Soyad, mu.Telefon, mu.Email,
             mu.Adres, mu.AktifMi, mu.KayitTarihi
    ORDER BY mu.MusteriID;
END
GO

/* ================================ 3) GUNCELLE ==================================== */
CREATE OR ALTER PROCEDURE dbo.sp_Musteriler_Guncelle
    @MusteriID INT,
    @Ad        NVARCHAR(50),
    @Soyad     NVARCHAR(50),
    @Telefon   VARCHAR(15),
    @Email     NVARCHAR(120) = NULL,
    @Adres     NVARCHAR(250) = NULL,
    @AktifMi   BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @Ad      = LTRIM(RTRIM(@Ad));
        SET @Soyad   = LTRIM(RTRIM(@Soyad));
        SET @Telefon = LTRIM(RTRIM(@Telefon));

        IF NOT EXISTS (SELECT 1 FROM dbo.Musteriler WHERE MusteriID = @MusteriID AND SilindiMi = 0)
            THROW 52105, N'Güncellenecek müşteri bulunamadı (veya silinmiş).', 1;

        IF @Ad IS NULL OR LEN(@Ad) < 2 OR @Soyad IS NULL OR LEN(@Soyad) < 2
            THROW 52101, N'Ad ve soyad en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Musteriler WHERE Telefon = @Telefon AND MusteriID <> @MusteriID)
            THROW 52104, N'Bu telefon numarası başka bir müşteride kayıtlı.', 1;

        UPDATE dbo.Musteriler
           SET Ad = @Ad, Soyad = @Soyad, Telefon = @Telefon,
               Email = @Email, Adres = @Adres, AktifMi = @AktifMi
         WHERE MusteriID = @MusteriID AND SilindiMi = 0;

        SELECT @MusteriID AS MusteriID, N'Müşteri başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ================================ 4) SIL ========================================= */
CREATE OR ALTER PROCEDURE dbo.sp_Musteriler_Sil
    @MusteriID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Musteriler WHERE MusteriID = @MusteriID AND SilindiMi = 0)
            THROW 52105, N'Silinecek müşteri bulunamadı (veya zaten silinmiş).', 1;

        DELETE FROM dbo.Musteriler WHERE MusteriID = @MusteriID;

        SELECT @MusteriID AS MusteriID,
               N'Müşteri soft-delete edildi (fiziksel silinmedi).' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Musteriler_Ekle / Listele / Guncelle / Sil hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/02_Kategoriler.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/02_Kategoriler.sql
  TABLO : dbo.Kategoriler  →  Ekle / Listele / Guncelle / Sil (4 SP)
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Kategoriler_Ekle
    @KategoriAdi     NVARCHAR(60),
    @Aciklama        NVARCHAR(250) = NULL,
    @AktifMi         BIT = 1,
    @YeniKategoriID  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @KategoriAdi = LTRIM(RTRIM(@KategoriAdi));

        IF @KategoriAdi IS NULL OR LEN(@KategoriAdi) < 2
            THROW 52201, N'Kategori adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Kategoriler WHERE KategoriAdi = @KategoriAdi)
            THROW 52202, N'Bu kategori adı zaten kayıtlı.', 1;

        INSERT INTO dbo.Kategoriler (KategoriAdi, Aciklama, AktifMi)
        VALUES (@KategoriAdi, @Aciklama, @AktifMi);

        SET @YeniKategoriID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniKategoriID AS KategoriID, N'Kategori başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Kategoriler_Listele
    @Arama       NVARCHAR(60) = NULL,
    @SadeceAktif BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  k.KategoriID,
            k.KategoriAdi,
            k.Aciklama,
            k.AktifMi,
            k.OlusturmaTarihi,
            (SELECT COUNT(*) FROM dbo.Menuler AS m WHERE m.KategoriID = k.KategoriID) AS MenuSayisi
    FROM dbo.Kategoriler AS k
    WHERE (@SadeceAktif = 0 OR k.AktifMi = 1)
      AND (@Arama IS NULL OR @Arama = N'' OR k.KategoriAdi LIKE N'%' + @Arama + N'%')
    ORDER BY k.KategoriAdi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Kategoriler_Guncelle
    @KategoriID  INT,
    @KategoriAdi NVARCHAR(60),
    @Aciklama    NVARCHAR(250) = NULL,
    @AktifMi     BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @KategoriAdi = LTRIM(RTRIM(@KategoriAdi));

        IF NOT EXISTS (SELECT 1 FROM dbo.Kategoriler WHERE KategoriID = @KategoriID)
            THROW 52203, N'Güncellenecek kategori bulunamadı.', 1;

        IF @KategoriAdi IS NULL OR LEN(@KategoriAdi) < 2
            THROW 52201, N'Kategori adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Kategoriler
                   WHERE KategoriAdi = @KategoriAdi AND KategoriID <> @KategoriID)
            THROW 52202, N'Bu kategori adı başka bir kayıtta kullanılıyor.', 1;

        UPDATE dbo.Kategoriler
           SET KategoriAdi = @KategoriAdi, Aciklama = @Aciklama, AktifMi = @AktifMi
         WHERE KategoriID = @KategoriID;

        SELECT @KategoriID AS KategoriID, N'Kategori başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Kategoriler_Sil
    @KategoriID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Kategoriler WHERE KategoriID = @KategoriID)
            THROW 52203, N'Silinecek kategori bulunamadı.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Menuler WHERE KategoriID = @KategoriID)
            THROW 52204, N'Bu kategoriye bağlı menüler var. Önce menüleri silin veya taşıyın.', 1;

        DELETE FROM dbo.Kategoriler WHERE KategoriID = @KategoriID;

        SELECT @KategoriID AS KategoriID, N'Kategori silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Kategoriler_Ekle / Listele / Guncelle / Sil hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/03_Menuler.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/03_Menuler.sql
  TABLO : dbo.Menuler  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : Fiyat 0'dan büyük olmalı; aynı kategoride menü adı tekrar edemez.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Menuler_Ekle
    @KategoriID        INT,
    @MenuAdi           NVARCHAR(100),
    @Fiyat             DECIMAL(10,2),
    @Aciklama          NVARCHAR(300) = NULL,
    @HazirlamaSuresiDk SMALLINT = 20,
    @AktifMi           BIT = 1,
    @YeniMenuID        INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @MenuAdi = LTRIM(RTRIM(@MenuAdi));

        IF NOT EXISTS (SELECT 1 FROM dbo.Kategoriler WHERE KategoriID = @KategoriID)
            THROW 52301, N'Menünün bağlanacağı kategori bulunamadı.', 1;

        IF @MenuAdi IS NULL OR LEN(@MenuAdi) < 2
            THROW 52302, N'Menü adı en az 2 karakter olmalıdır.', 1;

        IF @Fiyat IS NULL OR @Fiyat <= 0
            THROW 52303, N'Menü fiyatı 0''dan büyük olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Menuler WHERE KategoriID = @KategoriID AND MenuAdi = @MenuAdi)
            THROW 52304, N'Bu kategoride aynı adlı bir menü zaten var.', 1;

        INSERT INTO dbo.Menuler (KategoriID, MenuAdi, Aciklama, Fiyat, HazirlamaSuresiDk, AktifMi)
        VALUES (@KategoriID, @MenuAdi, @Aciklama, @Fiyat, @HazirlamaSuresiDk, @AktifMi);

        SET @YeniMenuID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniMenuID AS MenuID, N'Menü başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Menuler_Listele
    @Arama       NVARCHAR(100) = NULL,
    @KategoriID  INT = NULL,
    @SadeceAktif BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  mn.MenuID,
            mn.MenuAdi,
            mn.KategoriID,
            k.KategoriAdi,
            mn.Aciklama,
            mn.Fiyat,
            mn.HazirlamaSuresiDk,
            mn.AktifMi,
            mn.OlusturmaTarihi,
            (SELECT COUNT(*) FROM dbo.TedarikciMenuler AS tm WHERE tm.MenuID = mn.MenuID) AS TedarikciSayisi,
            (SELECT ISNULL(SUM(s.Adet), 0)
             FROM dbo.Siparisler AS s
             WHERE s.MenuID = mn.MenuID AND s.Durum <> 'Iptal')                          AS ToplamSatilanAdet
    FROM dbo.Menuler AS mn
    INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
    WHERE (@KategoriID IS NULL OR mn.KategoriID = @KategoriID)
      AND (@SadeceAktif = 0 OR mn.AktifMi = 1)
      AND (@Arama IS NULL OR @Arama = N''
           OR mn.MenuAdi LIKE N'%' + @Arama + N'%'
           OR ISNULL(mn.Aciklama, N'') LIKE N'%' + @Arama + N'%')
    ORDER BY k.KategoriAdi, mn.MenuAdi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Menuler_Guncelle
    @MenuID            INT,
    @KategoriID        INT,
    @MenuAdi           NVARCHAR(100),
    @Fiyat             DECIMAL(10,2),
    @Aciklama          NVARCHAR(300) = NULL,
    @HazirlamaSuresiDk SMALLINT = 20,
    @AktifMi           BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @MenuAdi = LTRIM(RTRIM(@MenuAdi));

        IF NOT EXISTS (SELECT 1 FROM dbo.Menuler WHERE MenuID = @MenuID)
            THROW 52305, N'Güncellenecek menü bulunamadı.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Kategoriler WHERE KategoriID = @KategoriID)
            THROW 52301, N'Menünün bağlanacağı kategori bulunamadı.', 1;

        IF @Fiyat IS NULL OR @Fiyat <= 0
            THROW 52303, N'Menü fiyatı 0''dan büyük olmalıdır.', 1;

        IF @MenuAdi IS NULL OR LEN(@MenuAdi) < 2
            THROW 52302, N'Menü adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Menuler
                   WHERE KategoriID = @KategoriID AND MenuAdi = @MenuAdi AND MenuID <> @MenuID)
            THROW 52304, N'Bu kategoride aynı adlı başka bir menü var.', 1;

        UPDATE dbo.Menuler
           SET KategoriID = @KategoriID, MenuAdi = @MenuAdi, Fiyat = @Fiyat,
               Aciklama = @Aciklama, HazirlamaSuresiDk = @HazirlamaSuresiDk, AktifMi = @AktifMi
         WHERE MenuID = @MenuID;

        SELECT @MenuID AS MenuID, N'Menü başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Menuler_Sil
    @MenuID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Menuler WHERE MenuID = @MenuID)
            THROW 52305, N'Silinecek menü bulunamadı.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Siparisler WHERE MenuID = @MenuID)
            THROW 52306, N'Bu menüye ait sipariş kayıtları var; geçmiş satışlar silinemez. Menüyü pasife alabilirsiniz.', 1;

        IF EXISTS (SELECT 1 FROM dbo.TedarikciMenuler WHERE MenuID = @MenuID)
            THROW 52307, N'Bu menüye bağlı tedarikçi kayıtları var. Önce tedarikçi-menü bağlantılarını silin.', 1;

        DELETE FROM dbo.Menuler WHERE MenuID = @MenuID;

        SELECT @MenuID AS MenuID, N'Menü silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Menuler_Ekle / Listele / Guncelle / Sil hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/04_Tedarikciler.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/04_Tedarikciler.sql
  TABLO : dbo.Tedarikciler  →  Ekle / Listele / Guncelle / Sil (4 SP)
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Tedarikciler_Ekle
    @FirmaAdi        NVARCHAR(120),
    @YetkiliKisi     NVARCHAR(100) = NULL,
    @Telefon         VARCHAR(15) = NULL,
    @Email           NVARCHAR(120) = NULL,
    @Adres           NVARCHAR(250) = NULL,
    @VergiNo         VARCHAR(11) = NULL,
    @YeniTedarikciID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @FirmaAdi = LTRIM(RTRIM(@FirmaAdi));

        IF @FirmaAdi IS NULL OR LEN(@FirmaAdi) < 2
            THROW 52401, N'Tedarikçi firma adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Tedarikciler WHERE FirmaAdi = @FirmaAdi)
            THROW 52402, N'Bu firma adı ile kayıtlı bir tedarikçi zaten var.', 1;

        INSERT INTO dbo.Tedarikciler (FirmaAdi, YetkiliKisi, Telefon, Email, Adres, VergiNo)
        VALUES (@FirmaAdi, @YetkiliKisi, @Telefon, @Email, @Adres, @VergiNo);

        SET @YeniTedarikciID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniTedarikciID AS TedarikciID, N'Tedarikçi başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Tedarikciler_Listele
    @Arama       NVARCHAR(120) = NULL,
    @SadeceAktif BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  t.TedarikciID,
            t.FirmaAdi,
            t.YetkiliKisi,
            t.Telefon,
            t.Email,
            t.Adres,
            t.VergiNo,
            t.AktifMi,
            t.KayitTarihi,
            (SELECT COUNT(*) FROM dbo.TedarikciMenuler AS tm WHERE tm.TedarikciID = t.TedarikciID) AS MenuSayisi
    FROM dbo.Tedarikciler AS t
    WHERE (@SadeceAktif = 0 OR t.AktifMi = 1)
      AND (@Arama IS NULL OR @Arama = N''
           OR t.FirmaAdi LIKE N'%' + @Arama + N'%'
           OR ISNULL(t.YetkiliKisi, N'') LIKE N'%' + @Arama + N'%'
           OR ISNULL(t.Telefon, N'') LIKE N'%' + @Arama + N'%')
    ORDER BY t.FirmaAdi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Tedarikciler_Guncelle
    @TedarikciID INT,
    @FirmaAdi    NVARCHAR(120),
    @YetkiliKisi NVARCHAR(100) = NULL,
    @Telefon     VARCHAR(15) = NULL,
    @Email       NVARCHAR(120) = NULL,
    @Adres       NVARCHAR(250) = NULL,
    @VergiNo     VARCHAR(11) = NULL,
    @AktifMi     BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @FirmaAdi = LTRIM(RTRIM(@FirmaAdi));

        IF NOT EXISTS (SELECT 1 FROM dbo.Tedarikciler WHERE TedarikciID = @TedarikciID)
            THROW 52403, N'Güncellenecek tedarikçi bulunamadı.', 1;

        IF @FirmaAdi IS NULL OR LEN(@FirmaAdi) < 2
            THROW 52401, N'Tedarikçi firma adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Tedarikciler
                   WHERE FirmaAdi = @FirmaAdi AND TedarikciID <> @TedarikciID)
            THROW 52402, N'Bu firma adı başka bir tedarikçide kayıtlı.', 1;

        UPDATE dbo.Tedarikciler
           SET FirmaAdi = @FirmaAdi, YetkiliKisi = @YetkiliKisi, Telefon = @Telefon,
               Email = @Email, Adres = @Adres, VergiNo = @VergiNo, AktifMi = @AktifMi
         WHERE TedarikciID = @TedarikciID;

        SELECT @TedarikciID AS TedarikciID, N'Tedarikçi başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Tedarikciler_Sil
    @TedarikciID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Tedarikciler WHERE TedarikciID = @TedarikciID)
            THROW 52403, N'Silinecek tedarikçi bulunamadı.', 1;

        IF EXISTS (SELECT 1 FROM dbo.TedarikciMenuler WHERE TedarikciID = @TedarikciID)
            THROW 52404, N'Bu tedarikçiye bağlı menü/fiyat kayıtları var. Önce bağlantıları silin.', 1;

        DELETE FROM dbo.Tedarikciler WHERE TedarikciID = @TedarikciID;

        SELECT @TedarikciID AS TedarikciID, N'Tedarikçi silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Tedarikciler_Ekle / Listele / Guncelle / Sil hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/05_Masalar.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/05_Masalar.sql
  TABLO : dbo.Masalar  →  Ekle / Listele / Guncelle / Sil (4 SP)
          + RezerveEt / RezerveKaldir (2 SP — masa kartındaki sarı "REZERVE" durumu)
  NOT   : Rezervasyon yalnızca BOŞ masaya yapılabilir; masa doluysa engellenir.
          Adisyon açıldığında (sp_Adisyonlar_Ekle) rezervasyon otomatik kalkar.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Masalar_Ekle
    @MasaNo       VARCHAR(10),
    @Kapasite     TINYINT,
    @Bolum        NVARCHAR(40),
    @AktifMi      BIT = 1,
    @YeniMasaID   INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @MasaNo = LTRIM(RTRIM(@MasaNo));
        SET @Bolum  = LTRIM(RTRIM(@Bolum));

        IF @MasaNo IS NULL OR LEN(@MasaNo) = 0
            THROW 52501, N'Masa numarası boş olamaz.', 1;

        IF @Kapasite IS NULL OR @Kapasite < 1 OR @Kapasite > 30
            THROW 52502, N'Masa kapasitesi 1 ile 30 arasında olmalıdır.', 1;

        IF @Bolum IS NULL OR LEN(@Bolum) < 2
            THROW 52503, N'Masa bölümü en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Masalar WHERE MasaNo = @MasaNo)
            THROW 52504, N'Bu masa numarası zaten kayıtlı.', 1;

        INSERT INTO dbo.Masalar (MasaNo, Kapasite, Bolum, AktifMi)
        VALUES (@MasaNo, @Kapasite, @Bolum, @AktifMi);

        SET @YeniMasaID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniMasaID AS MasaID, N'Masa başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Masalar_Listele
    @Bolum       NVARCHAR(40) = NULL,
    @SadeceAktif BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  m.MasaID,
            m.MasaNo,
            m.Kapasite,
            m.Bolum,
            m.AktifMi,
            CASE WHEN a.AdisyonID IS NOT NULL THEN N'Dolu'
                 WHEN m.RezerveMi = 1 THEN N'Rezerve'
                 ELSE N'Bos' END AS DolulukDurumu,
            m.RezerveMi,
            m.RezerveSaat,
            m.RezerveNot,
            a.AdisyonID,
            a.AdisyonNo,
            a.AcilisTarihi
    FROM dbo.Masalar AS m
    LEFT JOIN dbo.Adisyonlar AS a
           ON a.MasaID = m.MasaID
          AND a.Durum = 'Acik'
    WHERE (@Bolum IS NULL OR @Bolum = N'' OR m.Bolum = @Bolum)
      AND (@SadeceAktif = 0 OR m.AktifMi = 1)
    ORDER BY m.Bolum, m.MasaNo;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Masalar_Guncelle
    @MasaID      INT,
    @MasaNo      VARCHAR(10),
    @Kapasite    TINYINT,
    @Bolum       NVARCHAR(40),
    @AktifMi     BIT = 1,
    @RezerveMi   BIT = NULL,
    @RezerveSaat DATETIME2(0) = NULL,
    @RezerveNot  NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @MasaNo = LTRIM(RTRIM(@MasaNo));
        SET @Bolum  = LTRIM(RTRIM(@Bolum));

        IF NOT EXISTS (SELECT 1 FROM dbo.Masalar WHERE MasaID = @MasaID)
            THROW 52505, N'Güncellenecek masa bulunamadı.', 1;

        IF @MasaNo IS NULL OR LEN(@MasaNo) = 0
            THROW 52501, N'Masa numarası boş olamaz.', 1;

        IF @Kapasite IS NULL OR @Kapasite < 1 OR @Kapasite > 30
            THROW 52502, N'Masa kapasitesi 1 ile 30 arasında olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Masalar WHERE MasaNo = @MasaNo AND MasaID <> @MasaID)
            THROW 52504, N'Bu masa numarası başka bir masada kullanılıyor.', 1;

        /* Rezervasyon alanları yalnızca açıkça gönderilirse değişir (geriye dönük uyumlu). */
        UPDATE dbo.Masalar
           SET MasaNo       = @MasaNo,
               Kapasite     = @Kapasite,
               Bolum        = @Bolum,
               AktifMi      = @AktifMi,
               RezerveMi    = ISNULL(@RezerveMi, RezerveMi),
               RezerveSaat  = CASE WHEN @RezerveMi = 0 THEN NULL
                                   ELSE ISNULL(@RezerveSaat, RezerveSaat) END,
               RezerveNot   = CASE WHEN @RezerveMi = 0 THEN NULL
                                   ELSE COALESCE(@RezerveNot, RezerveNot) END
         WHERE MasaID = @MasaID;

        SELECT @MasaID AS MasaID, N'Masa başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Masalar_Sil
    @MasaID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Masalar WHERE MasaID = @MasaID)
            THROW 52505, N'Silinecek masa bulunamadı.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE MasaID = @MasaID)
            THROW 52506, N'Bu masaya ait adisyon kayıtları var; masa silinemez, pasife alınabilir.', 1;

        DELETE FROM dbo.Masalar WHERE MasaID = @MasaID;

        SELECT @MasaID AS MasaID, N'Masa silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ------------------------------------------------------------------------------------
   REZERVASYON — boş masayı önceden ayır / ayırmayı kaldır
   ------------------------------------------------------------------------------------ */
CREATE OR ALTER PROCEDURE dbo.sp_Masalar_RezerveEt
    @MasaID      INT,
    @RezerveSaat DATETIME2(0) = NULL,
    @RezerveNot  NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        DECLARE @MasaNo VARCHAR(10), @AktifMi BIT;

        SELECT @MasaNo = MasaNo, @AktifMi = AktifMi
        FROM dbo.Masalar
        WHERE MasaID = @MasaID;

        IF @MasaNo IS NULL OR @AktifMi = 0
            THROW 52511, N'Masa bulunamadı veya pasif durumda.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE MasaID = @MasaID AND Durum = 'Acik')
            THROW 52512, N'Dolu masaya rezervasyon yapılamaz; önce hesabı kapatın.', 1;

        IF @RezerveSaat IS NOT NULL AND @RezerveSaat < DATEADD(MINUTE, -5, SYSDATETIME())
            THROW 52513, N'Rezervasyon saati geçmişte olamaz.', 1;

        SET @RezerveNot = NULLIF(LTRIM(RTRIM(@RezerveNot)), N'');

        UPDATE dbo.Masalar
           SET RezerveMi   = 1,
               RezerveSaat = @RezerveSaat,
               RezerveNot  = @RezerveNot
         WHERE MasaID = @MasaID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Masalar', 'UPDATE', @MasaID,
                CONCAT(N'Masa rezerve edildi: ', @MasaNo,
                       CASE WHEN @RezerveSaat IS NOT NULL
                            THEN N' · Saat: ' + CONVERT(NVARCHAR(5), @RezerveSaat, 108) ELSE N'' END,
                       CASE WHEN @RezerveNot IS NOT NULL
                            THEN N' · Not: ' + @RezerveNot ELSE N'' END),
                dbo.fn_AktifKullanici());

        SELECT @MasaID AS MasaID, N'Masa rezerve edildi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Masalar_RezerveKaldir
    @MasaID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        DECLARE @MasaNo VARCHAR(10), @RezerveMi BIT;

        SELECT @MasaNo = MasaNo, @RezerveMi = RezerveMi
        FROM dbo.Masalar
        WHERE MasaID = @MasaID;

        IF @MasaNo IS NULL
            THROW 52511, N'Masa bulunamadı.', 1;

        IF @RezerveMi = 0
            THROW 52514, N'Bu masada aktif rezervasyon yok.', 1;

        UPDATE dbo.Masalar
           SET RezerveMi   = 0,
               RezerveSaat = NULL,
               RezerveNot  = NULL
         WHERE MasaID = @MasaID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Masalar', 'UPDATE', @MasaID,
                CONCAT(N'Masa rezervasyonu kaldırıldı: ', @MasaNo),
                dbo.fn_AktifKullanici());

        SELECT @MasaID AS MasaID, N'Masa rezervasyonu kaldırıldı.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Masalar_Ekle / Listele / Guncelle / Sil + RezerveEt / RezerveKaldir hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/06_Adisyonlar.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/06_Adisyonlar.sql
  TABLO : dbo.Adisyonlar  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : Bir masada aynı anda tek açık adisyon olabilir (filtreli unique index).
          Kapalı adisyon yeniden açılamaz (trigger + SP kontrolü).
          Silme işlemi önce sipariş satırlarını, sonra adisyonu siler (transaction).
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Adisyonlar_Ekle
    @MasaID          INT,
    @MusteriID       INT = NULL,
    @IndirimOrani    DECIMAL(5,2) = 0,
    @Aciklama        NVARCHAR(250) = NULL,
    @YeniAdisyonID   INT = NULL OUTPUT,
    @YeniAdisyonNo   VARCHAR(10) = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Masalar WHERE MasaID = @MasaID AND AktifMi = 1)
            THROW 52601, N'Masa bulunamadı veya pasif durumda.', 1;

        IF @MusteriID IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM dbo.Musteriler WHERE MusteriID = @MusteriID AND SilindiMi = 0)
            THROW 52602, N'Müşteri bulunamadı veya silinmiş.', 1;

        IF @IndirimOrani IS NULL OR @IndirimOrani < 0 OR @IndirimOrani > 100
            THROW 52603, N'İndirim oranı 0 ile 100 arasında olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE MasaID = @MasaID AND Durum = 'Acik')
            THROW 52604, N'Bu masada zaten açık bir adisyon var. Önce onu kapatın.', 1;

        INSERT INTO dbo.Adisyonlar (MusteriID, MasaID, IndirimOrani, Aciklama)
        VALUES (@MusteriID, @MasaID, @IndirimOrani, @Aciklama);

        /* Rezerve masa için adisyon açıldıysa rezervasyon otomatik kalkar (masa artık dolu). */
        DECLARE @RezerveMi BIT = 0, @MasaNoLog VARCHAR(10) = NULL;
        SELECT @RezerveMi = RezerveMi, @MasaNoLog = MasaNo
        FROM dbo.Masalar
        WHERE MasaID = @MasaID;

        UPDATE dbo.Masalar
           SET RezerveMi = 0, RezerveSaat = NULL, RezerveNot = NULL
         WHERE MasaID = @MasaID AND RezerveMi = 1;

        SET @YeniAdisyonID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniAdisyonNo = AdisyonNo
        FROM dbo.Adisyonlar
        WHERE AdisyonID = @YeniAdisyonID;

        IF @RezerveMi = 1
            INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
            VALUES (N'Masalar', 'UPDATE', @MasaID,
                    CONCAT(N'Masa rezervasyonu kaldırıldı: ', @MasaNoLog,
                           N' · Adisyon açıldı (', @YeniAdisyonNo, N')'),
                    dbo.fn_AktifKullanici());

        SELECT @YeniAdisyonID AS AdisyonID, @YeniAdisyonNo AS AdisyonNo,
               N'Adisyon başarıyla açıldı.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Adisyonlar_Listele
    @Durum     VARCHAR(10) = NULL,
    @MasaID    INT = NULL,
    @MusteriID INT = NULL,
    @Baslangic DATETIME2(0) = NULL,
    @Bitis     DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  AdisyonID, AdisyonNo, MasaID, MasaNo, Bolum, MusteriID, MusteriAdSoyad,
            AcilisTarihi, KapanisTarihi, Durum, IndirimOrani, Aciklama, UrunCesidi, ToplamAdet,
            BrutTutar, IndirimTutari, NetTutar
    FROM dbo.vw_AdisyonOzet
    WHERE (@Durum IS NULL OR Durum = @Durum)
      AND (@MasaID IS NULL OR MasaID = @MasaID)
      AND (@MusteriID IS NULL OR MusteriID = @MusteriID)
      AND (@Baslangic IS NULL OR AcilisTarihi >= @Baslangic)
      AND (@Bitis IS NULL OR AcilisTarihi < DATEADD(DAY, 1, @Bitis))
    ORDER BY AcilisTarihi DESC, AdisyonID DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Adisyonlar_Guncelle
    @AdisyonID    INT,
    @MasaID       INT,
    @MusteriID    INT = NULL,
    @IndirimOrani DECIMAL(5,2) = 0,
    @Durum        VARCHAR(10) = 'Acik',
    @Aciklama     NVARCHAR(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE AdisyonID = @AdisyonID)
            THROW 52605, N'Güncellenecek adisyon bulunamadı.', 1;

        IF @Durum NOT IN ('Acik', 'Kapali', 'Iptal')
            THROW 52606, N'Geçersiz adisyon durumu (Acik / Kapali / Iptal olmalı).', 1;

        IF @IndirimOrani IS NULL OR @IndirimOrani < 0 OR @IndirimOrani > 100
            THROW 52603, N'İndirim oranı 0 ile 100 arasında olmalıdır.', 1;

        IF @MusteriID IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM dbo.Musteriler WHERE MusteriID = @MusteriID AND SilindiMi = 0)
            THROW 52602, N'Müşteri bulunamadı veya silinmiş.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE AdisyonID = @AdisyonID AND MasaID <> @MasaID)
            THROW 52607, N'Adisyon başka bir masaya taşınamaz; yeni adisyon açın.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Adisyonlar
                   WHERE AdisyonID = @AdisyonID AND Durum IN ('Kapali', 'Iptal') AND @Durum = 'Acik')
            THROW 52608, N'Kapanmış veya iptal edilmiş adisyon yeniden açılamaz.', 1;

        UPDATE dbo.Adisyonlar
           SET MusteriID    = @MusteriID,
               MasaID       = @MasaID,
               IndirimOrani = @IndirimOrani,
               Durum        = @Durum,
               Aciklama     = @Aciklama,
               KapanisTarihi = CASE WHEN @Durum = 'Acik' THEN NULL
                                    ELSE ISNULL(KapanisTarihi, SYSDATETIME()) END
         WHERE AdisyonID = @AdisyonID;

        SELECT @AdisyonID AS AdisyonID, @Durum AS Durum,
               N'Adisyon başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Adisyonlar_Sil
    @AdisyonID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE AdisyonID = @AdisyonID)
            THROW 52605, N'Silinecek adisyon bulunamadı.', 1;

        BEGIN TRANSACTION;

            DELETE FROM dbo.Siparisler WHERE AdisyonID = @AdisyonID;
            DELETE FROM dbo.Adisyonlar WHERE AdisyonID = @AdisyonID;

        COMMIT TRANSACTION;

        SELECT @AdisyonID AS AdisyonID,
               N'Adisyon ve bağlı sipariş satırları silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Adisyonlar_Ekle / Listele / Guncelle / Sil hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/07_Siparisler.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/07_Siparisler.sql
  TABLO : dbo.Siparisler  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : BirimFiyat verilmezse menünün güncel fiyatı kullanılır (satış anı fiyatı).
          @GarsonID verilirse siparişi alan garson kaydedilir (kim aldı?).
          Kapalı adisyona sipariş eklenemez / sipariş değiştirilemez.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Siparisler_Ekle
    @AdisyonID      INT,
    @MenuID         INT,
    @Adet           SMALLINT,
    @BirimFiyat     DECIMAL(10,2) = NULL,
    @Durum          VARCHAR(15) = 'Hazirlaniyor',
    @Notlar         NVARCHAR(200) = NULL,
    @GarsonID       INT = NULL,
    @YeniSiparisID  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE AdisyonID = @AdisyonID AND Durum = 'Acik')
            THROW 52701, N'Adisyon bulunamadı veya açık değil. Kapalı adisyona sipariş eklenemez.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Menuler WHERE MenuID = @MenuID AND AktifMi = 1)
            THROW 52702, N'Menü bulunamadı veya satışta değil.', 1;

        IF @Adet IS NULL OR @Adet < 1 OR @Adet > 50
            THROW 52703, N'Adet 1 ile 50 arasında olmalıdır.', 1;

        IF @Durum NOT IN ('Hazirlaniyor', 'ServisEdildi', 'Iptal')
            THROW 52704, N'Geçersiz sipariş durumu.', 1;

        IF @GarsonID IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE GarsonID = @GarsonID AND AktifMi = 1)
            THROW 52708, N'Siparişi alan garson bulunamadı veya pasif durumda.', 1;

        IF @BirimFiyat IS NULL
            SELECT @BirimFiyat = Fiyat FROM dbo.Menuler WHERE MenuID = @MenuID;

        IF @BirimFiyat IS NULL OR @BirimFiyat <= 0
            THROW 52705, N'Birim fiyat 0''dan büyük olmalıdır.', 1;

        INSERT INTO dbo.Siparisler (AdisyonID, MenuID, Adet, BirimFiyat, Durum, Notlar, GarsonID)
        VALUES (@AdisyonID, @MenuID, @Adet, @BirimFiyat, @Durum, @Notlar, @GarsonID);

        SET @YeniSiparisID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniSiparisID AS SiparisID,
               CAST(@Adet * @BirimFiyat AS DECIMAL(12,2)) AS SatirTutar,
               N'Sipariş başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Siparisler_Listele
    @AdisyonID INT = NULL,
    @Durum     VARCHAR(15) = NULL,
    @Baslangic DATETIME2(0) = NULL,
    @Bitis     DATETIME2(0) = NULL,
    @GarsonID  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  s.SiparisID,
            s.AdisyonID,
            a.AdisyonNo,
            a.MasaID,
            s.GarsonID,
            g.AdSoyad AS GarsonAdSoyad,
            s.MenuID,
            mn.MenuAdi,
            k.KategoriAdi,
            s.Adet,
            s.BirimFiyat,
            CAST(s.Adet * s.BirimFiyat AS DECIMAL(12,2)) AS SatirTutar,
            s.Durum,
            s.SiparisTarihi,
            s.Notlar
    FROM dbo.Siparisler AS s
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = s.AdisyonID
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID   = s.MenuID
    INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
    LEFT  JOIN dbo.Garsonlar  AS g  ON g.GarsonID  = s.GarsonID
    WHERE (@AdisyonID IS NULL OR s.AdisyonID = @AdisyonID)
      AND (@Durum IS NULL OR s.Durum = @Durum)
      AND (@GarsonID IS NULL OR s.GarsonID = @GarsonID)
      AND (@Baslangic IS NULL OR s.SiparisTarihi >= @Baslangic)
      AND (@Bitis IS NULL OR s.SiparisTarihi < DATEADD(DAY, 1, @Bitis))
    ORDER BY s.SiparisTarihi DESC, s.SiparisID DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Siparisler_Guncelle
    @SiparisID  INT,
    @Adet       SMALLINT,
    @BirimFiyat DECIMAL(10,2),
    @Durum      VARCHAR(15),
    @Notlar     NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Siparisler WHERE SiparisID = @SiparisID)
            THROW 52706, N'Güncellenecek sipariş bulunamadı.', 1;

        IF EXISTS (SELECT 1
                   FROM dbo.Siparisler AS s
                   INNER JOIN dbo.Adisyonlar AS a ON a.AdisyonID = s.AdisyonID
                   WHERE s.SiparisID = @SiparisID AND a.Durum <> 'Acik')
            THROW 52707, N'Kapalı adisyonun siparişleri değiştirilemez.', 1;

        IF @Adet IS NULL OR @Adet < 1 OR @Adet > 50
            THROW 52703, N'Adet 1 ile 50 arasında olmalıdır.', 1;

        IF @BirimFiyat IS NULL OR @BirimFiyat <= 0
            THROW 52705, N'Birim fiyat 0''dan büyük olmalıdır.', 1;

        IF @Durum NOT IN ('Hazirlaniyor', 'ServisEdildi', 'Iptal')
            THROW 52704, N'Geçersiz sipariş durumu.', 1;

        /* GarsonID bilinçli olarak güncellenmez: siparişi ilk alan garson korunur. */
        UPDATE dbo.Siparisler
           SET Adet = @Adet, BirimFiyat = @BirimFiyat, Durum = @Durum, Notlar = @Notlar
         WHERE SiparisID = @SiparisID;

        SELECT @SiparisID AS SiparisID, N'Sipariş başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Siparisler_Sil
    @SiparisID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Siparisler WHERE SiparisID = @SiparisID)
            THROW 52706, N'Silinecek sipariş bulunamadı.', 1;

        IF EXISTS (SELECT 1
                   FROM dbo.Siparisler AS s
                   INNER JOIN dbo.Adisyonlar AS a ON a.AdisyonID = s.AdisyonID
                   WHERE s.SiparisID = @SiparisID AND a.Durum <> 'Acik')
            THROW 52707, N'Kapalı adisyonun siparişleri silinemez.', 1;

        DELETE FROM dbo.Siparisler WHERE SiparisID = @SiparisID;

        SELECT @SiparisID AS SiparisID, N'Sipariş silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Siparisler_Ekle / Listele / Guncelle / Sil hazır (GarsonID destekli).';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/08_TedarikciMenuler.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/08_TedarikciMenuler.sql
  TABLO : dbo.TedarikciMenuler (N:N ara tablo, birleşik PK)
          →  Ekle / Listele / Guncelle / Sil (4 SP)
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_TedarikciMenuler_Ekle
    @TedarikciID      INT,
    @MenuID           INT,
    @TedarikFiyati    DECIMAL(10,2),
    @TedarikSuresiGun TINYINT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Tedarikciler WHERE TedarikciID = @TedarikciID)
            THROW 52801, N'Tedarikçi bulunamadı.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Menuler WHERE MenuID = @MenuID)
            THROW 52802, N'Menü bulunamadı.', 1;

        IF @TedarikFiyati IS NULL OR @TedarikFiyati <= 0
            THROW 52803, N'Tedarik fiyatı 0''dan büyük olmalıdır.', 1;

        IF @TedarikSuresiGun IS NULL OR @TedarikSuresiGun < 0 OR @TedarikSuresiGun > 365
            THROW 52804, N'Tedarik süresi 0-365 gün arasında olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.TedarikciMenuler
                   WHERE TedarikciID = @TedarikciID AND MenuID = @MenuID)
            THROW 52805, N'Bu tedarikçi–menü kaydı zaten var. Güncelleme SP''sini kullanın.', 1;

        INSERT INTO dbo.TedarikciMenuler (TedarikciID, MenuID, TedarikFiyati, TedarikSuresiGun)
        VALUES (@TedarikciID, @MenuID, @TedarikFiyati, @TedarikSuresiGun);

        SELECT @TedarikciID AS TedarikciID, @MenuID AS MenuID,
               N'Tedarikçi–menü kaydı eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TedarikciMenuler_Listele
    @TedarikciID INT = NULL,
    @MenuID      INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  tm.TedarikciID,
            t.FirmaAdi,
            tm.MenuID,
            mn.MenuAdi,
            k.KategoriAdi,
            tm.TedarikFiyati,
            mn.Fiyat AS MenuSatisFiyati,
            CAST(mn.Fiyat - tm.TedarikFiyati AS DECIMAL(10,2)) AS TahminiKar,
            tm.TedarikSuresiGun
    FROM dbo.TedarikciMenuler AS tm
    INNER JOIN dbo.Tedarikciler AS t  ON t.TedarikciID = tm.TedarikciID
    INNER JOIN dbo.Menuler      AS mn ON mn.MenuID     = tm.MenuID
    INNER JOIN dbo.Kategoriler  AS k  ON k.KategoriID  = mn.KategoriID
    WHERE (@TedarikciID IS NULL OR tm.TedarikciID = @TedarikciID)
      AND (@MenuID IS NULL OR tm.MenuID = @MenuID)
    ORDER BY t.FirmaAdi, mn.MenuAdi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TedarikciMenuler_Guncelle
    @TedarikciID      INT,
    @MenuID           INT,
    @TedarikFiyati    DECIMAL(10,2),
    @TedarikSuresiGun TINYINT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.TedarikciMenuler
                       WHERE TedarikciID = @TedarikciID AND MenuID = @MenuID)
            THROW 52806, N'Güncellenecek tedarikçi–menü kaydı bulunamadı.', 1;

        IF @TedarikFiyati IS NULL OR @TedarikFiyati <= 0
            THROW 52803, N'Tedarik fiyatı 0''dan büyük olmalıdır.', 1;

        IF @TedarikSuresiGun IS NULL OR @TedarikSuresiGun < 0 OR @TedarikSuresiGun > 365
            THROW 52804, N'Tedarik süresi 0-365 gün arasında olmalıdır.', 1;

        UPDATE dbo.TedarikciMenuler
           SET TedarikFiyati = @TedarikFiyati, TedarikSuresiGun = @TedarikSuresiGun
         WHERE TedarikciID = @TedarikciID AND MenuID = @MenuID;

        SELECT @TedarikciID AS TedarikciID, @MenuID AS MenuID,
               N'Tedarikçi–menü kaydı güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_TedarikciMenuler_Sil
    @TedarikciID INT,
    @MenuID      INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.TedarikciMenuler
                       WHERE TedarikciID = @TedarikciID AND MenuID = @MenuID)
            THROW 52806, N'Silinecek tedarikçi–menü kaydı bulunamadı.', 1;

        DELETE FROM dbo.TedarikciMenuler
         WHERE TedarikciID = @TedarikciID AND MenuID = @MenuID;

        SELECT @TedarikciID AS TedarikciID, @MenuID AS MenuID,
               N'Tedarikçi–menü kaydı silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_TedarikciMenuler_Ekle / Listele / Guncelle / Sil hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/09_IslemLoglari.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/09_IslemLoglari.sql
  TABLO : dbo.IslemLoglari (audit)  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : Tablo normalde trigger'lar tarafından doldurulur. Bu SP'ler yönetim/raporlama
          ve tam CRUD kapsamı için sağlanmıştır; güncelleme yalnızca açıklama alanındadır.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_IslemLoglari_Ekle
    @TabloAdi  SYSNAME,
    @IslemTuru VARCHAR(10),
    @KayitID   INT = NULL,
    @Aciklama  NVARCHAR(400) = NULL,
    @Kullanici NVARCHAR(128) = NULL,
    @YeniLogID BIGINT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF @TabloAdi IS NULL OR LEN(LTRIM(RTRIM(@TabloAdi))) = 0
            THROW 52901, N'Tablo adı boş olamaz.', 1;

        IF @IslemTuru NOT IN ('INSERT', 'UPDATE', 'DELETE')
            THROW 52902, N'İşlem türü INSERT / UPDATE / DELETE olmalıdır.', 1;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (@TabloAdi, @IslemTuru, @KayitID, @Aciklama,
                COALESCE(NULLIF(LTRIM(RTRIM(@Kullanici)), N''), dbo.fn_AktifKullanici()));

        SET @YeniLogID = CAST(SCOPE_IDENTITY() AS BIGINT);

        SELECT @YeniLogID AS LogID, N'Log kaydı eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_IslemLoglari_Listele
    @TabloAdi  SYSNAME = NULL,
    @IslemTuru VARCHAR(10) = NULL,
    @Baslangic DATETIME2(0) = NULL,
    @Bitis     DATETIME2(0) = NULL,
    @Top       INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @Top IS NULL OR @Top < 1 SET @Top = 100;
    IF @Top > 1000 SET @Top = 1000;

    SELECT TOP (@Top)
            LogID, TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici, LogTarihi
    FROM dbo.IslemLoglari
    WHERE (@TabloAdi IS NULL OR TabloAdi = @TabloAdi)
      AND (@IslemTuru IS NULL OR IslemTuru = @IslemTuru)
      AND (@Baslangic IS NULL OR LogTarihi >= @Baslangic)
      AND (@Bitis IS NULL OR LogTarihi < DATEADD(DAY, 1, @Bitis))
    ORDER BY LogID DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_IslemLoglari_Guncelle
    @LogID    BIGINT,
    @Aciklama NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.IslemLoglari WHERE LogID = @LogID)
            THROW 52903, N'Güncellenecek log kaydı bulunamadı.', 1;

        UPDATE dbo.IslemLoglari SET Aciklama = @Aciklama WHERE LogID = @LogID;

        SELECT @LogID AS LogID, N'Log açıklaması güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_IslemLoglari_Sil
    @LogID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.IslemLoglari WHERE LogID = @LogID)
            THROW 52903, N'Silinecek log kaydı bulunamadı.', 1;

        DELETE FROM dbo.IslemLoglari WHERE LogID = @LogID;

        SELECT @LogID AS LogID, N'Log kaydı silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_IslemLoglari_Ekle / Listele / Guncelle / Sil hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/10_Garsonlar.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/10_Garsonlar.sql
  TABLO : dbo.Garsonlar  →  Ekle / Listele / Guncelle / Sil (4 SP)
          + Dogrula / SifreDegistir (2 SP — uygulamaya giriş ve şifre yönetimi)
  NOT   : Şifreler düz metin saklanmaz; SHA-256 özeti (SifreHash) tutulur.
          Yeni personelin varsayılan şifresi 1234'tür.
          Garson silinmek istenirse geçmiş siparişler korunur; silme yerine pasife alınır.
          Listele, her garsonun toplam aldığı sipariş satırı sayısını da döndürür.
          Tüm değişiklikler IslemLoglari'na kullanıcı adıyla yazılır.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_Ekle
    @AdSoyad       NVARCHAR(60),
    @AktifMi       BIT = 1,
    @Sifre         NVARCHAR(60) = NULL,
    @YeniGarsonID  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @AdSoyad = LTRIM(RTRIM(@AdSoyad));
        SET @Sifre   = NULLIF(LTRIM(RTRIM(@Sifre)), N'');

        IF @AdSoyad IS NULL OR LEN(@AdSoyad) < 2
            THROW 52801, N'Garson adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE AdSoyad = @AdSoyad)
            THROW 52802, N'Bu garson adı zaten kayıtlı.', 1;

        IF @Sifre IS NULL SET @Sifre = N'1234';

        IF LEN(@Sifre) < 4
            THROW 52805, N'Şifre en az 4 karakter olmalıdır.', 1;

        INSERT INTO dbo.Garsonlar (AdSoyad, SifreHash, AktifMi)
        VALUES (@AdSoyad, HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), @Sifre)), ISNULL(@AktifMi, 1));

        SET @YeniGarsonID = CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Garsonlar', 'INSERT', @YeniGarsonID,
                CONCAT(N'Yeni personel eklendi: ', @AdSoyad,
                       CASE WHEN ISNULL(@AktifMi, 1) = 1 THEN N' (aktif)' ELSE N' (pasif)' END),
                dbo.fn_AktifKullanici());

        SELECT @YeniGarsonID AS GarsonID, N'Garson başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_Listele
    @SadeceAktif BIT = 0,
    @Arama       NVARCHAR(60) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Desen NVARCHAR(70) = CASE WHEN NULLIF(LTRIM(RTRIM(@Arama)), N'') IS NULL
                                      THEN NULL ELSE N'%' + LTRIM(RTRIM(@Arama)) + N'%' END;

    /* SifreHash bilinçli olarak döndürülmez (girovda/ekranda görünmesin). */
    SELECT  g.GarsonID,
            g.AdSoyad,
            g.AktifMi,
            g.KayitTarihi,
            (SELECT COUNT(*) FROM dbo.Siparisler AS s WHERE s.GarsonID = g.GarsonID) AS SiparisSayisi
    FROM dbo.Garsonlar AS g
    WHERE (@SadeceAktif = 0 OR g.AktifMi = 1)
      AND (@Desen IS NULL OR g.AdSoyad LIKE @Desen)
    ORDER BY g.AdSoyad;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_Guncelle
    @GarsonID INT,
    @AdSoyad  NVARCHAR(60),
    @AktifMi  BIT = 1,
    @Sifre    NVARCHAR(60) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE GarsonID = @GarsonID)
            THROW 52803, N'Güncellenecek garson bulunamadı.', 1;

        SET @AdSoyad = LTRIM(RTRIM(@AdSoyad));
        SET @Sifre   = NULLIF(LTRIM(RTRIM(@Sifre)), N'');

        IF @AdSoyad IS NULL OR LEN(@AdSoyad) < 2
            THROW 52801, N'Garson adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE AdSoyad = @AdSoyad AND GarsonID <> @GarsonID)
            THROW 52802, N'Bu garson adı zaten kayıtlı.', 1;

        IF @Sifre IS NOT NULL AND LEN(@Sifre) < 4
            THROW 52805, N'Şifre en az 4 karakter olmalıdır.', 1;

        DECLARE @EskiAd NVARCHAR(60), @EskiAktif BIT;
        SELECT @EskiAd = AdSoyad, @EskiAktif = AktifMi
        FROM dbo.Garsonlar
        WHERE GarsonID = @GarsonID;

        UPDATE dbo.Garsonlar
           SET AdSoyad    = @AdSoyad,
               AktifMi    = ISNULL(@AktifMi, 1),
               SifreHash  = CASE WHEN @Sifre IS NULL THEN SifreHash
                                 ELSE HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), @Sifre)) END
         WHERE GarsonID = @GarsonID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Garsonlar', 'UPDATE', @GarsonID,
                CONCAT(N'Personel güncellendi: ', @EskiAd,
                       CASE WHEN @EskiAd <> @AdSoyad THEN N' → ' + @AdSoyad ELSE N'' END,
                       CASE WHEN @EskiAktif <> ISNULL(@AktifMi, 1)
                            THEN N' · Durum: ' + CASE WHEN ISNULL(@AktifMi, 1) = 1 THEN N'aktif' ELSE N'pasif' END
                            ELSE N'' END,
                       CASE WHEN @Sifre IS NOT NULL THEN N' · Şifre yenilendi' ELSE N'' END),
                dbo.fn_AktifKullanici());

        SELECT @GarsonID AS GarsonID, N'Garson başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_Sil
    @GarsonID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE GarsonID = @GarsonID)
            THROW 52803, N'Silinecek garson bulunamadı.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Siparisler WHERE GarsonID = @GarsonID)
            THROW 52804, N'Bu garsona ait sipariş kayıtları var; garson silinemez, pasife alınabilir.', 1;

        DECLARE @AdSoyad NVARCHAR(60);
        SELECT @AdSoyad = AdSoyad FROM dbo.Garsonlar WHERE GarsonID = @GarsonID;

        DELETE FROM dbo.Garsonlar WHERE GarsonID = @GarsonID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Garsonlar', 'DELETE', @GarsonID,
                CONCAT(N'Personel silindi: ', @AdSoyad),
                dbo.fn_AktifKullanici());

        SELECT @GarsonID AS GarsonID, N'Garson silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ------------------------------------------------------------------------------------
   GİRİŞ DOĞRULAMA — ad soyad + şifre kontrolü (şifre özet üzerinden karşılaştırılır)
   ------------------------------------------------------------------------------------ */
CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_Dogrula
    @AdSoyad NVARCHAR(60),
    @Sifre   NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;

    SET @AdSoyad = LTRIM(RTRIM(@AdSoyad));
    SET @Sifre   = LTRIM(RTRIM(@Sifre));

    DECLARE @GarsonID INT = NULL, @AktifMi BIT = NULL, @SifreHash VARBINARY(32) = NULL;

    SELECT @GarsonID = GarsonID, @AktifMi = AktifMi, @SifreHash = SifreHash
    FROM dbo.Garsonlar
    WHERE AdSoyad = @AdSoyad;

    IF @GarsonID IS NULL
    BEGIN
        SELECT CAST(0 AS BIT) AS Basarili, N'Ad soyad veya şifre hatalı.' AS Mesaj,
               CAST(NULL AS INT) AS GarsonID, CAST(NULL AS NVARCHAR(60)) AS AdSoyad;
        RETURN;
    END

    IF @Sifre IS NULL OR @SifreHash <> HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), @Sifre))
    BEGIN
        SELECT CAST(0 AS BIT) AS Basarili, N'Ad soyad veya şifre hatalı.' AS Mesaj,
               CAST(NULL AS INT) AS GarsonID, CAST(NULL AS NVARCHAR(60)) AS AdSoyad;
        RETURN;
    END

    IF @AktifMi = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS Basarili, N'Bu personel hesabı pasif durumda. Patronunuza başvurun.' AS Mesaj,
               CAST(NULL AS INT) AS GarsonID, CAST(NULL AS NVARCHAR(60)) AS AdSoyad;
        RETURN;
    END

    SELECT CAST(1 AS BIT) AS Basarili, N'Giriş başarılı.' AS Mesaj,
           @GarsonID AS GarsonID, @AdSoyad AS AdSoyad;
END
GO

/* ------------------------------------------------------------------------------------
   ŞİFRE DEĞİŞTİR — giriş yapmış personel kendi şifresini değiştirir
   ------------------------------------------------------------------------------------ */
CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_SifreDegistir
    @GarsonID  INT,
    @EskiSifre NVARCHAR(60),
    @YeniSifre NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        DECLARE @AdSoyad NVARCHAR(60), @SifreHash VARBINARY(32);

        SELECT @AdSoyad = AdSoyad, @SifreHash = SifreHash
        FROM dbo.Garsonlar
        WHERE GarsonID = @GarsonID;

        IF @AdSoyad IS NULL
            THROW 52803, N'Garson bulunamadı.', 1;

        SET @YeniSifre = LTRIM(RTRIM(@YeniSifre));

        IF @YeniSifre IS NULL OR LEN(@YeniSifre) < 4
            THROW 52805, N'Yeni şifre en az 4 karakter olmalıdır.', 1;

        IF @EskiSifre IS NULL
           OR @SifreHash <> HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), LTRIM(RTRIM(@EskiSifre))))
            THROW 52806, N'Mevcut şifre hatalı.', 1;

        UPDATE dbo.Garsonlar
           SET SifreHash = HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), @YeniSifre))
         WHERE GarsonID = @GarsonID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Garsonlar', 'UPDATE', @GarsonID,
                CONCAT(N'Personel kendi şifresini değiştirdi: ', @AdSoyad),
                dbo.fn_AktifKullanici());

        SELECT @GarsonID AS GarsonID, N'Şifreniz başarıyla değiştirildi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Garsonlar_Ekle / Listele / Guncelle / Sil + Dogrula / SifreDegistir hazır.';
GO

/* ==================================================================================
   KAYNAK: Stored Procedure/11_MasaHaritasi.sql
   ================================================================================== */
/**************************************************************************************
  DOSYA : Stored Procedure/11_MasaHaritasi.sql
  AMAÇ  : Garson ekranının iki ana sorgusu:
            1) sp_MasaHaritasi   → her masa için tek satırlık özet (boş/dolu, tutar,
                                   teslim edilen / bekleyen sipariş, garson, saat)
            2) sp_AyinCalisani   → seçili ayda garsonların sipariş performansı sıralaması
                                   (ilk satır = ayın çalışanı; yalnızca patron görür)
  NOT   : Toplam tutarlar hesaplanarak döner; tabloda saklanmaz (3N).
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_MasaHaritasi
    @SadeceAktif BIT = 1,
    @Bolum       NVARCHAR(40) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH AcikAdisyon AS
    (
        SELECT a.AdisyonID, a.AdisyonNo, a.MasaID, a.MusteriID,
               a.AcilisTarihi, a.IndirimOrani
        FROM dbo.Adisyonlar AS a
        WHERE a.Durum = 'Acik'
    ),
    SiparisOzet AS
    (
        SELECT s.AdisyonID,
               SUM(CASE WHEN s.Durum <> 'Iptal' THEN 1 ELSE 0 END)                              AS SiparisKalem,
               ISNULL(SUM(CASE WHEN s.Durum <> 'Iptal' THEN s.Adet ELSE 0 END), 0)              AS ToplamAdet,
               ISNULL(SUM(CASE WHEN s.Durum = 'ServisEdildi' THEN s.Adet ELSE 0 END), 0)        AS TeslimEdilenAdet,
               ISNULL(SUM(CASE WHEN s.Durum = 'Hazirlaniyor' THEN s.Adet ELSE 0 END), 0)        AS BekleyenAdet,
               SUM(CASE WHEN s.Durum = 'Hazirlaniyor' THEN 1 ELSE 0 END)                         AS BekleyenKalem,
               ISNULL(SUM(CASE WHEN s.Durum <> 'Iptal' THEN s.Adet * s.BirimFiyat ELSE 0 END), 0) AS BrutTutar,
               MAX(s.SiparisTarihi)                                                             AS SonSiparisTarihi
        FROM dbo.Siparisler AS s
        INNER JOIN AcikAdisyon AS a ON a.AdisyonID = s.AdisyonID
        GROUP BY s.AdisyonID
    ),
    AdisyonGarson AS
    (
        SELECT s.AdisyonID,
               STUFF((
                   SELECT DISTINCT N', ' + g.AdSoyad
                   FROM dbo.Siparisler AS s2
                   INNER JOIN dbo.Garsonlar AS g ON g.GarsonID = s2.GarsonID
                   WHERE s2.AdisyonID = s.AdisyonID AND s2.Durum <> 'Iptal'
                   ORDER BY N', ' + g.AdSoyad
                   FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'') AS GarsonAdSoyad
        FROM dbo.Siparisler AS s
        INNER JOIN AcikAdisyon AS a ON a.AdisyonID = s.AdisyonID
        GROUP BY s.AdisyonID
    )
    SELECT  m.MasaID,
            m.MasaNo,
            m.Kapasite,
            m.Bolum,
            m.AktifMi,
            CASE WHEN a.AdisyonID IS NOT NULL THEN 'Dolu'
                 WHEN m.RezerveMi = 1 THEN 'Rezerve'
                 ELSE 'Bos' END                                                             AS Durum,
            m.RezerveMi,
            m.RezerveSaat,
            m.RezerveNot,
            a.AdisyonID,
            a.AdisyonNo,
            a.AcilisTarihi,
            a.MusteriID,
            CASE WHEN mu.MusteriID IS NULL THEN NULL
                 ELSE mu.Ad + N' ' + mu.Soyad END                                            AS MusteriAdSoyad,
            CAST(ISNULL(a.IndirimOrani, 0) AS DECIMAL(5,2))                                  AS IndirimOrani,
            ISNULL(o.SiparisKalem, 0)                                                        AS SiparisKalem,
            ISNULL(o.ToplamAdet, 0)                                                          AS ToplamAdet,
            ISNULL(o.TeslimEdilenAdet, 0)                                                    AS TeslimEdilenAdet,
            ISNULL(o.BekleyenAdet, 0)                                                        AS BekleyenAdet,
            ISNULL(o.BekleyenKalem, 0)                                                       AS BekleyenKalem,
            CAST(ISNULL(o.BrutTutar, 0) AS DECIMAL(12,2))                                    AS BrutTutar,
            CAST(ISNULL(o.BrutTutar, 0) * (1 - ISNULL(a.IndirimOrani, 0) / 100.0)
                 AS DECIMAL(12,2))                                                           AS NetTutar,
            o.SonSiparisTarihi,
            g.GarsonAdSoyad,
            CASE WHEN a.AdisyonID IS NULL AND m.RezerveMi = 1     THEN 'Rezerve'
                 WHEN a.AdisyonID IS NULL                          THEN 'Bos'
                 WHEN ISNULL(o.SiparisKalem, 0) = 0                THEN 'SiparisYok'
                 WHEN ISNULL(o.BekleyenKalem, 0) = 0               THEN 'TeslimEdildi'
                 ELSE 'Hazirlaniyor' END                                                     AS ServisDurumu
    FROM dbo.Masalar AS m
    LEFT JOIN AcikAdisyon  AS a  ON a.MasaID   = m.MasaID
    LEFT JOIN dbo.Musteriler AS mu ON mu.MusteriID = a.MusteriID
    LEFT JOIN SiparisOzet  AS o  ON o.AdisyonID = a.AdisyonID
    LEFT JOIN AdisyonGarson AS g ON g.AdisyonID = a.AdisyonID
    WHERE (@SadeceAktif = 0 OR m.AktifMi = 1)
      AND (@Bolum IS NULL OR @Bolum = N'' OR m.Bolum = @Bolum)
    ORDER BY m.Bolum, m.MasaNo;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_AyinCalisani
    @Yil INT = NULL,
    @Ay  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Yil IS NULL SET @Yil = YEAR(SYSDATETIME());
    IF @Ay  IS NULL SET @Ay  = MONTH(SYSDATETIME());

    IF @Yil < 2000 OR @Yil > 2100 OR @Ay IS NULL OR @Ay < 1 OR @Ay > 12
        THROW 52901, N'Geçersiz yıl veya ay.', 1;

    DECLARE @Baslangic DATETIME2(0) = DATEFROMPARTS(@Yil, @Ay, 1);
    DECLARE @Bitis     DATETIME2(0) = DATEADD(MONTH, 1, @Baslangic);

    ;WITH Performans AS
    (
        SELECT  g.GarsonID,
                g.AdSoyad,
                g.AktifMi,
                COUNT(s.SiparisID)                                                    AS SiparisSayisi,
                ISNULL(SUM(s.Adet), 0)                                                AS ToplamAdet,
                CAST(ISNULL(SUM(s.Adet * s.BirimFiyat), 0) AS DECIMAL(12,2))          AS Ciro
        FROM dbo.Garsonlar AS g
        LEFT JOIN dbo.Siparisler AS s
               ON s.GarsonID = g.GarsonID
              AND s.SiparisTarihi >= @Baslangic
              AND s.SiparisTarihi <  @Bitis
              AND s.Durum <> 'Iptal'
        GROUP BY g.GarsonID, g.AdSoyad, g.AktifMi
    )
    SELECT  ROW_NUMBER() OVER (ORDER BY SiparisSayisi DESC, ToplamAdet DESC, Ciro DESC, AdSoyad) AS Sira,
            GarsonID,
            AdSoyad,
            AktifMi,
            SiparisSayisi,
            ToplamAdet,
            Ciro,
            @Yil        AS Yil,
            @Ay         AS Ay,
            @Baslangic  AS Baslangic,
            @Bitis      AS Bitis
    FROM Performans
    ORDER BY Sira;
END
GO
PRINT '✔ sp_MasaHaritasi / sp_AyinCalisani hazır.';
GO

/* ==================================================================================
   KAYNAK: Kurulum/04_Ornek_Veriler.sql
   ================================================================================== */
/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Kurulum/04_Ornek_Veriler.sql
  AMAÇ       : Sunum ve test için gerçekçi örnek veri yüklemek.
  SIRALAMA   : Tablolar + trigger'lar + view'lar + SP'ler kurulduktan sonra çalıştırın.
  NOT        : Veri zaten yüklüyse (Adisyonlar doluysa) script hiçbir şey yapmaz.
               Adisyonlar önce AÇIK olarak eklenir, siparişler girilir, sonra durumları
               güncellenir; böylece "kapalı adisyona sipariş" trigger'ına takılmayız.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

IF EXISTS (SELECT 1 FROM dbo.Adisyonlar)
BEGIN
    PRINT 'ℹ Mevcut örnek veriler temizleniyor (yeniden yükleme)...';

    DELETE FROM dbo.IslemLoglari;
    DELETE FROM dbo.TedarikciMenuler;
    DELETE FROM dbo.Siparisler;
    DELETE FROM dbo.Adisyonlar;
    DELETE FROM dbo.Masalar;
    DELETE FROM dbo.Musteriler;
    DELETE FROM dbo.Tedarikciler;
    DELETE FROM dbo.Menuler;
    DELETE FROM dbo.Kategoriler;
    DELETE FROM dbo.Garsonlar;

    DBCC CHECKIDENT ('dbo.Kategoriler',      RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Menuler',          RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Musteriler',       RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Tedarikciler',     RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Masalar',          RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Garsonlar',        RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Adisyonlar',       RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Siparisler',       RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.IslemLoglari',     RESEED, 0) WITH NO_INFOMSGS;
END
GO

/* ------------------------------------------------------------------------------------
   1) KATEGORİLER
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Kategoriler (KategoriAdi, Aciklama)
VALUES (N'Çorbalar',      N'Sıcak başlangıç çorbaları'),
       (N'Ana Yemekler',  N'Izgara ve güveç çeşitleri'),
       (N'Pizzalar',      N'Taş fırın pizzaları'),
       (N'Salatalar',     N'Taze mevsim salataları'),
       (N'Tatlılar',      N'Ev yapımı tatlılar'),
       (N'İçecekler',     N'Sıcak ve soğuk içecekler');
GO

/* ------------------------------------------------------------------------------------
   2) MENULER
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Menuler (KategoriID, MenuAdi, Aciklama, Fiyat, HazirlamaSuresiDk)
SELECT k.KategoriID, v.MenuAdi, v.Aciklama, v.Fiyat, v.Sure
FROM (VALUES
        (N'Çorbalar',     N'Mercimek Çorbası',  N'Kırmızı mercimek, tereyağı',        65.00, 10),
        (N'Çorbalar',     N'Ezogelin Çorbası',  N'Bulgur ve nane ile',                70.00, 12),
        (N'Çorbalar',     N'Tavuk Suyu Çorbası',N'Ev yapımı tavuk suyu',              75.00, 12),
        (N'Ana Yemekler', N'Izgara Köfte',      N'Dana kıyma, püre ile',             210.00, 25),
        (N'Ana Yemekler', N'Tavuk Şiş',         N'Marine tavuk, pilav ile',          195.00, 25),
        (N'Ana Yemekler', N'Etli Güveç',        N'Kuzu eti, sebze güveç',            230.00, 35),
        (N'Ana Yemekler', N'Karnıyarık',        N'Patlıcan, kıyma, pilav',           180.00, 30),
        (N'Pizzalar',     N'Margarita Pizza',   N'Domates, mozzarella, fesleğen',    160.00, 18),
        (N'Pizzalar',     N'Sucuklu Pizza',     N'Sucuk, kaşar, biber',              190.00, 18),
        (N'Pizzalar',     N'Karışık Pizza',     N'Sucuk, sosis, mantar, zeytin',     220.00, 20),
        (N'Salatalar',    N'Sezar Salata',      N'Marul, tavuk, parmesan',           145.00, 12),
        (N'Salatalar',    N'Çoban Salata',      N'Domates, salatalık, soğan',         95.00, 10),
        (N'Tatlılar',     N'Sütlaç',            N'Fırın sütlaç',                      85.00,  8),
        (N'Tatlılar',     N'Baklava',           N'Antep fıstıklı',                   120.00,  5),
        (N'Tatlılar',     N'Cheesecake',        N'Frambuazlı cheesecake',            110.00,  8),
        (N'İçecekler',    N'Ayran',             N'Ev yapımı ayran',                   25.00,  2),
        (N'İçecekler',    N'Limonata',          N'Taze limonata',                     45.00,  3),
        (N'İçecekler',    N'Türk Kahvesi',      N'Geleneksel Türk kahvesi',           55.00,  6),
        (N'İçecekler',    N'Çay',               N'Demli çay',                         20.00,  3)
     ) AS v (KategoriAdi, MenuAdi, Aciklama, Fiyat, Sure)
INNER JOIN dbo.Kategoriler AS k ON k.KategoriAdi = v.KategoriAdi;
GO

/* ------------------------------------------------------------------------------------
   3) MUSTERILER
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Musteriler (Ad, Soyad, Telefon, Email, Adres)
VALUES (N'Ahmet',  N'Yılmaz',  '05321112233', N'ahmet.yilmaz@example.com',  N'Kadıköy, İstanbul'),
       (N'Ayşe',   N'Demir',   '05322223344', N'ayse.demir@example.com',    N'Beşiktaş, İstanbul'),
       (N'Emre',   N'Kaya',    '05333334455', N'emre.kaya@example.com',     N'Şişli, İstanbul'),
       (N'Zeynep', N'Çelik',   '05344445566', N'zeynep.celik@example.com',  N'Üsküdar, İstanbul'),
       (N'Murat',  N'Aydın',   '05355556677', N'murat.aydin@example.com',   N'Bakırköy, İstanbul'),
       (N'Elif',   N'Şahin',   '05366667788', N'elif.sahin@example.com',    N'Maltepe, İstanbul'),
       (N'Can',    N'Öztürk',  '05377778899', N'can.ozturk@example.com',    N'Ataşehir, İstanbul'),
       (N'Deniz',  N'Arslan',  '05388889900', N'deniz.arslan@example.com',  N'Bostancı, İstanbul');
GO

/* ------------------------------------------------------------------------------------
   4) TEDARIKCILER
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Tedarikciler (FirmaAdi, YetkiliKisi, Telefon, Email, Adres, VergiNo)
VALUES (N'Anadolu Gıda',      N'Mehmet Aksoy',  '02161112233', N'siparis@anadolugida.com',  N'Kartal, İstanbul',  '1234567890'),
       (N'Ege Taze Sebze',    N'Fatma Yıldız',  '02324445566', N'satis@egetaze.com',        N'Bornova, İzmir',    '2345678901'),
       (N'Marmara Et',        N'Hasan Kılıç',   '02247778899', N'siparis@marmaraet.com',    N'Gemlik, Bursa',     '3456789012'),
       (N'Batı İçecek',       N'Selin Acar',    '02129990011', N'bayi@batiicecek.com',      N'Bağcılar, İstanbul','4567890123'),
       (N'Tatlı Dünyası',     N'Gülşen Erdem',  '02125556677', N'satis@tatlidunyasi.com',   N'Şişli, İstanbul',   '5678901234');
GO

/* ------------------------------------------------------------------------------------
   5) MASALAR
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Masalar (MasaNo, Kapasite, Bolum)
VALUES ('A1', 4, N'Salon'), ('A2', 4, N'Salon'), ('A3', 2, N'Salon'), ('A4', 6, N'Salon'),
       ('A5', 4, N'Salon'),
       ('B1', 4, N'Bahçe'), ('B2', 6, N'Bahçe'), ('B3', 2, N'Bahçe'), ('B4', 4, N'Bahçe'),
       ('T1', 4, N'Teras'), ('T2', 4, N'Teras'), ('T3', 8, N'Teras'), ('T4', 4, N'Teras');
GO

/* ---- Örnek rezervasyonlar (masa kartında sarı "REZERVE" durumu görünsün diye) ------ */
UPDATE dbo.Masalar
   SET RezerveMi   = 1,
       RezerveSaat = DATEADD(HOUR, 2, CAST(SYSDATETIME() AS DATETIME2(0))),
       RezerveNot  = N'Yılmaz Ailesi'
 WHERE MasaNo = 'B2';

UPDATE dbo.Masalar
   SET RezerveMi   = 1,
       RezerveSaat = DATEADD(HOUR, 3, CAST(SYSDATETIME() AS DATETIME2(0))),
       RezerveNot  = N'Kerem Bey (6 kişi)'
 WHERE MasaNo = 'T2';
GO

/* ------------------------------------------------------------------------------------
   5b) GARSONLAR (Personel)
   - Siparişi alan garson Siparisler.GarsonID ile kaydedilir.
   - "Ayın çalışanı" = seçili ayda en çok sipariş satırı alan garson (sp_AyinCalisani).
   - Tüm personelin başlangıç giriş şifresi: 1234 (SHA-256 özeti olarak saklanır).
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Garsonlar (AdSoyad, SifreHash)
VALUES (N'Ayşe Demir',   HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), N'1234'))),
       (N'Mehmet Kaya',  HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), N'1234'))),
       (N'Zeynep Çelik', HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), N'1234'))),
       (N'Emre Şahin',   HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), N'1234')));
GO

/* ------------------------------------------------------------------------------------
   6) ADISYONLAR
   - Hepsi önce 'Acik' eklenir (trigger + sipariş kolaylığı), sonra durum güncellenir.
   - IDENTITY_INSERT ile sabit ID / AdisyonNo verilir; sonra sequence ileri alınır.
   - Kapanmış adisyonlar: GunOnce gün önce, Saat:xx'te açılmış ve SureDk sonra kapanmıştır.
   - Açık adisyonlar (9, 10, 11): kurulum anından DakikaOnce dakika önce açılmıştır; böylece
     gün içinde hangi saatte kurulursa kurulsun "Açılış" geçmişte kalır ve hesap kapatma
     (KapanisTarihi >= AcilisTarihi) check kısıtına takılmaz.
   ------------------------------------------------------------------------------------ */
SET IDENTITY_INSERT dbo.Adisyonlar ON;

INSERT INTO dbo.Adisyonlar
    (AdisyonID, AdisyonNo, MusteriID, MasaID, AcilisTarihi, KapanisTarihi, Durum, IndirimOrani, Aciklama)
SELECT  v.AdisyonID, v.AdisyonNo, mu.MusteriID, m.MasaID, x.Acilis,
        NULL, 'Acik', v.IndirimOrani, v.Aciklama
FROM (VALUES
        ( 1, 'AD-01001', '05321112233', 'A1', 6, 13,  95,  10, N'Öğle servisi',        0),
        ( 2, 'AD-01002', '05322223344', 'A2', 6, 19, 110,   0, N'Akşam yemeği',        0),
        ( 3, 'AD-01003', '05333334455', 'B1', 5, 12,  70,   5, N'İş yemeği',           0),
        ( 4, 'AD-01004', '05344445566', 'A3', 4, 18, 120,   0, N'Aile yemeği',         0),
        ( 5, 'AD-01005', '05355556677', 'T1', 3, 20,  85,   0, NULL,                   0),
        ( 6, 'AD-01006', '05366667788', 'A4', 2, 13,  60,   0, N'Müşteri iptal etti',  0),
        ( 7, 'AD-01007', '05377778899', 'B2', 2, 19, 100,  15, N'Doğum günü',          0),
        ( 8, 'AD-01008', '05388889900', 'T2', 1, 12,  75,   0, NULL,                   0),
        ( 9, 'AD-01009', '05321112233', 'A5', 0, 11,   0,   0, N'Öğle servisi (açık)', 165),
        (10, 'AD-01010', NULL,          'T3', 0, 12,   0,   0, N'Rezervasyon (açık)',   90),
        (11, 'AD-01011', '05333334455', 'B4', 0, 12,   0,   0, N'İş yemeği (açık)',     60),
        (12, 'AD-01012', '05322223344', 'T4', 1, 20,  90,  10, N'Akşam yemeği',        0)
     ) AS v (AdisyonID, AdisyonNo, Telefon, MasaNo, GunOnce, Saat, SureDk, IndirimOrani, Aciklama, DakikaOnce)
LEFT JOIN dbo.Musteriler AS mu ON mu.Telefon = v.Telefon
INNER JOIN dbo.Masalar   AS m  ON m.MasaNo   = v.MasaNo
CROSS APPLY (SELECT CASE WHEN v.DakikaOnce > 0
                         THEN DATEADD(MINUTE, -v.DakikaOnce, CAST(SYSDATETIME() AS DATETIME2(0)))
                         ELSE DATEADD(HOUR, v.Saat,
                              DATEADD(DAY, -v.GunOnce,
                              CAST(CAST(SYSDATETIME() AS DATE) AS DATETIME2(0))))
                    END AS Acilis) AS x;

SET IDENTITY_INSERT dbo.Adisyonlar OFF;
GO

/* ---- Siparişler (adisyonlar henüz AÇIK iken eklenir) ------------------------------
   Garson ataması adisyon bazındadır: her adisyonu tek garson almıştır.
   (Ayşe 5 adisyon / 18 kalem, Mehmet 3 / 8, Zeynep 3 / 8, Emre 1 / 2)
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Siparisler (AdisyonID, MenuID, Adet, BirimFiyat, Durum, SiparisTarihi, Notlar, GarsonID)
SELECT v.AdisyonID, mn.MenuID, v.Adet, mn.Fiyat, v.Durum,
       DATEADD(MINUTE, v.Dakika, a.AcilisTarihi), v.Notlar, g.GarsonID
FROM (VALUES
        ( 1, N'Mercimek Çorbası',   2, 10, 'ServisEdildi',  NULL),
        ( 1, N'Izgara Köfte',       2, 25, 'ServisEdildi',  NULL),
        ( 1, N'Ayran',              2, 30, 'ServisEdildi',  NULL),
        ( 2, N'Sezar Salata',       1, 10, 'ServisEdildi',  NULL),
        ( 2, N'Karışık Pizza',      2, 20, 'ServisEdildi',  N'İnce hamur'),
        ( 2, N'Limonata',           2, 25, 'ServisEdildi',  NULL),
        ( 2, N'Baklava',            1, 60, 'ServisEdildi',  NULL),
        ( 3, N'Tavuk Şiş',          3, 15, 'ServisEdildi',  NULL),
        ( 3, N'Ayran',              3, 20, 'ServisEdildi',  NULL),
        ( 4, N'Etli Güveç',         2, 20, 'ServisEdildi',  NULL),
        ( 4, N'Çoban Salata',       2, 22, 'ServisEdildi',  NULL),
        ( 4, N'Sütlaç',             2, 70, 'ServisEdildi',  NULL),
        ( 5, N'Karnıyarık',         1, 18, 'ServisEdildi',  NULL),
        ( 5, N'Baklava',            1, 45, 'ServisEdildi',  NULL),
        ( 5, N'Türk Kahvesi',       2, 50, 'ServisEdildi',  NULL),
        ( 6, N'Margarita Pizza',    1, 15, 'Iptal',         N'Müşteri vazgeçti'),
        ( 6, N'Ayran',              1, 16, 'Iptal',         NULL),
        ( 7, N'Karışık Pizza',      3, 18, 'ServisEdildi',  NULL),
        ( 7, N'Sezar Salata',       2, 20, 'ServisEdildi',  NULL),
        ( 7, N'Cheesecake',         3, 65, 'ServisEdildi',  N'Mumlu servis'),
        ( 7, N'Limonata',           4, 70, 'ServisEdildi',  NULL),
        ( 8, N'Ezogelin Çorbası',   2, 10, 'ServisEdildi',  NULL),
        ( 8, N'Tavuk Şiş',          2, 20, 'ServisEdildi',  NULL),
        ( 8, N'Çay',                2, 25, 'ServisEdildi',  NULL),
        ( 9, N'Mercimek Çorbası',   1,  5, 'ServisEdildi',  NULL),
        ( 9, N'Izgara Köfte',       1, 15, 'Hazirlaniyor',  NULL),
        ( 9, N'Ayran',              1, 16, 'Hazirlaniyor',  NULL),
        (10, N'Sucuklu Pizza',      2, 10, 'Hazirlaniyor',  N'Az acılı'),
        (10, N'Çoban Salata',       1, 12, 'Hazirlaniyor',  NULL),
        (10, N'Limonata',           2, 15, 'Hazirlaniyor',  NULL),
        (11, N'Tavuk Şiş',          2, 12, 'Hazirlaniyor',  NULL),
        (11, N'Sezar Salata',       1, 14, 'Hazirlaniyor',  NULL),
        (12, N'Ezogelin Çorbası',   2, 10, 'ServisEdildi',  NULL),
        (12, N'Etli Güveç',         2, 25, 'ServisEdildi',  NULL),
        (12, N'Cheesecake',         1, 70, 'ServisEdildi',  NULL),
        (12, N'Çay',                4, 75, 'ServisEdildi',  NULL)
     ) AS v (AdisyonID, MenuAdi, Adet, Dakika, Durum, Notlar)
INNER JOIN dbo.Menuler    AS mn ON mn.MenuAdi  = v.MenuAdi
INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = v.AdisyonID
INNER JOIN dbo.Garsonlar  AS g  ON g.AdSoyad   = CASE
                                       WHEN v.AdisyonID IN (1, 2, 7, 8, 12) THEN N'Ayşe Demir'
                                       WHEN v.AdisyonID IN (3, 4, 9)        THEN N'Mehmet Kaya'
                                       WHEN v.AdisyonID IN (5, 6, 10)       THEN N'Zeynep Çelik'
                                       ELSE N'Emre Şahin'
                                   END;
GO

/* ---- Adisyonların nihai durumları (Açık olanlar açık kalır) ------------------------ */
UPDATE a
   SET a.Durum = v.Durum,
       a.KapanisTarihi = CASE WHEN v.Durum = 'Acik' THEN NULL
                              ELSE DATEADD(MINUTE, v.SureDk, a.AcilisTarihi) END
FROM dbo.Adisyonlar AS a
INNER JOIN (VALUES
        ( 1, 'Kapali',  95),
        ( 2, 'Kapali', 110),
        ( 3, 'Kapali',  70),
        ( 4, 'Kapali', 120),
        ( 5, 'Kapali',  85),
        ( 6, 'Iptal',   60),
        ( 7, 'Kapali', 100),
        ( 8, 'Kapali',  75),
        ( 9, 'Acik',     0),
        (10, 'Acik',     0),
        (11, 'Acik',     0),
        (12, 'Kapali',  90)
     ) AS v (AdisyonID, Durum, SureDk) ON v.AdisyonID = a.AdisyonID;
GO

/* Sequence / identity ileri alınır */
DBCC CHECKIDENT ('dbo.Adisyonlar', RESEED, 12) WITH NO_INFOMSGS;
ALTER SEQUENCE dbo.SQ_AdisyonNo RESTART WITH 1013;
GO

/* ------------------------------------------------------------------------------------
   7) TEDARIKCI–MENU FİYAT LİSTESİ (N:N)
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.TedarikciMenuler (TedarikciID, MenuID, TedarikFiyati, TedarikSuresiGun)
SELECT t.TedarikciID, mn.MenuID, v.TedarikFiyati, v.SureGun
FROM (VALUES
        (N'Anadolu Gıda',   N'Mercimek Çorbası',   32.00, 1),
        (N'Anadolu Gıda',   N'Ezogelin Çorbası',   36.00, 1),
        (N'Anadolu Gıda',   N'Izgara Köfte',      135.00, 1),
        (N'Ege Taze Sebze', N'Çoban Salata',       42.00, 1),
        (N'Ege Taze Sebze', N'Sezar Salata',       70.00, 1),
        (N'Ege Taze Sebze', N'Karnıyarık',         95.00, 1),
        (N'Marmara Et',     N'Izgara Köfte',      140.00, 2),
        (N'Marmara Et',     N'Etli Güveç',        150.00, 2),
        (N'Marmara Et',     N'Tavuk Şiş',         120.00, 2),
        (N'Batı İçecek',    N'Ayran',              12.00, 1),
        (N'Batı İçecek',    N'Limonata',           22.00, 1),
        (N'Batı İçecek',    N'Çay',                 8.00, 1),
        (N'Tatlı Dünyası',  N'Baklava',            65.00, 2),
        (N'Tatlı Dünyası',  N'Sütlaç',             40.00, 1),
        (N'Tatlı Dünyası',  N'Cheesecake',         58.00, 2),
        (N'Anadolu Gıda',   N'Margarita Pizza',    88.00, 1),
        (N'Anadolu Gıda',   N'Sucuklu Pizza',     105.00, 1)
     ) AS v (FirmaAdi, MenuAdi, TedarikFiyati, SureGun)
INNER JOIN dbo.Tedarikciler AS t  ON t.FirmaAdi = v.FirmaAdi
INNER JOIN dbo.Menuler      AS mn ON mn.MenuAdi = v.MenuAdi;
GO

/* Seed sırasında oluşan trigger loglarını temizle → sunumda temiz audit başlangıcı */
DELETE FROM dbo.IslemLoglari;
DBCC CHECKIDENT ('dbo.IslemLoglari', RESEED, 0) WITH NO_INFOMSGS;
GO

PRINT '✔ Örnek veriler yüklendi (6 kategori, 19 menü, 8 müşteri, 5 tedarikçi, 13 masa, 4 garson, 12 adisyon, 36 sipariş, 17 tedarik bağlantısı).';
GO

