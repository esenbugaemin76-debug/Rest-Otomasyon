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
