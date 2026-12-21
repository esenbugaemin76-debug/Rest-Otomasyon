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
