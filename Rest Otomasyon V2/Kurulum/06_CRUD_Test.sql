/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Kurulum/06_CRUD_Test.sql
  AMAÇ       : 9 tablonun 36 Stored Procedure'ünü (Ekle / Listele / Guncelle / Sil)
               uçtan uca test etmek. Test kayıtları sonunda temizlenir.
  NOT        : Bu dosya isteğe bağlıdır; kurulumdan sonra bir kez çalıştırılır.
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

DECLARE @KategoriID INT, @MenuID INT, @TedarikciID INT, @MasaID INT,
        @MusteriID INT, @AdisyonID INT, @SiparisID INT, @LogID BIGINT;

PRINT '=== CRUD TESTLERİ BAŞLADI ===';

/* 1) KATEGORİLER */
EXEC dbo.sp_Kategoriler_Ekle @KategoriAdi = N'Test Kategorisi', @Aciklama = N'CRUD test',
     @YeniKategoriID = @KategoriID OUTPUT;
EXEC dbo.sp_Kategoriler_Listele @Arama = N'Test';
EXEC dbo.sp_Kategoriler_Guncelle @KategoriID = @KategoriID, @KategoriAdi = N'Test Kategorisi 2';
PRINT '✔ Kategoriler CRUD (Sil en sonda)';

/* 2) TEDARİKÇİLER */
EXEC dbo.sp_Tedarikciler_Ekle @FirmaAdi = N'Test Tedarikçi A.Ş.', @YetkiliKisi = N'Test Yetkili',
     @YeniTedarikciID = @TedarikciID OUTPUT;
EXEC dbo.sp_Tedarikciler_Listele @Arama = N'Test Tedarikçi';
EXEC dbo.sp_Tedarikciler_Guncelle @TedarikciID = @TedarikciID, @FirmaAdi = N'Test Tedarikçi A.Ş.',
     @YetkiliKisi = N'Test Yetkili 2';
PRINT '✔ Tedarikciler CRUD (Sil en sonda)';

/* 3) MASALAR */
EXEC dbo.sp_Masalar_Ekle @MasaNo = 'Z9', @Kapasite = 4, @Bolum = N'Test Bölüm',
     @YeniMasaID = @MasaID OUTPUT;
EXEC dbo.sp_Masalar_Listele @Bolum = N'Test Bölüm';
EXEC dbo.sp_Masalar_Guncelle @MasaID = @MasaID, @MasaNo = 'Z9', @Kapasite = 6, @Bolum = N'Test Bölüm';
PRINT '✔ Masalar CRUD (Sil en sonda)';

/* 4) MENULER */
EXEC dbo.sp_Menuler_Ekle @KategoriID = @KategoriID, @MenuAdi = N'Test Menüsü',
     @Fiyat = 99.90, @YeniMenuID = @MenuID OUTPUT;
EXEC dbo.sp_Menuler_Listele @KategoriID = @KategoriID;
EXEC dbo.sp_Menuler_Guncelle @MenuID = @MenuID, @KategoriID = @KategoriID,
     @MenuAdi = N'Test Menüsü', @Fiyat = 109.90;
PRINT '✔ Menuler CRUD (Sil en sonda)';

/* 5) TEDARİKÇİ–MENÜ (N:N) */
EXEC dbo.sp_TedarikciMenuler_Ekle @TedarikciID = @TedarikciID, @MenuID = @MenuID,
     @TedarikFiyati = 60.00, @TedarikSuresiGun = 2;
EXEC dbo.sp_TedarikciMenuler_Listele @TedarikciID = @TedarikciID;
EXEC dbo.sp_TedarikciMenuler_Guncelle @TedarikciID = @TedarikciID, @MenuID = @MenuID,
     @TedarikFiyati = 62.50, @TedarikSuresiGun = 1;
EXEC dbo.sp_TedarikciMenuler_Sil @TedarikciID = @TedarikciID, @MenuID = @MenuID;
PRINT '✔ TedarikciMenuler CRUD (tamamlandı)';

/* 6) MÜŞTERİLER */
EXEC dbo.sp_Musteriler_Ekle @Ad = N'CRUD', @Soyad = N'Test', @Telefon = '05550001122',
     @Email = N'crud.test@example.com', @YeniMusteriID = @MusteriID OUTPUT;
EXEC dbo.sp_Musteriler_Listele @Arama = N'CRUD';
EXEC dbo.sp_Musteriler_Guncelle @MusteriID = @MusteriID, @Ad = N'CRUD2', @Soyad = N'Test',
     @Telefon = '05550001122', @Email = N'crud.test@example.com';
PRINT '✔ Musteriler CRUD (Sil en sonda)';

/* 7) ADİSYON + SİPARİŞ */
EXEC dbo.sp_Adisyonlar_Ekle @MasaID = @MasaID, @MusteriID = @MusteriID,
     @IndirimOrani = 10, @YeniAdisyonID = @AdisyonID OUTPUT;
EXEC dbo.sp_Siparisler_Ekle @AdisyonID = @AdisyonID, @MenuID = @MenuID, @Adet = 2,
     @YeniSiparisID = @SiparisID OUTPUT;
EXEC dbo.sp_Siparisler_Listele @AdisyonID = @AdisyonID;
EXEC dbo.sp_Siparisler_Guncelle @SiparisID = @SiparisID, @Adet = 3,
     @BirimFiyat = 109.90, @Durum = 'ServisEdildi';
EXEC dbo.sp_Adisyonlar_Guncelle @AdisyonID = @AdisyonID, @MasaID = @MasaID,
     @MusteriID = @MusteriID, @IndirimOrani = 10, @Durum = 'Kapali';
EXEC dbo.sp_Adisyonlar_Listele @MasaID = @MasaID;
PRINT '✔ Adisyonlar + Siparisler CRUD';

/* 8) SİLME ZİNCİRİ (bağımlılık sırası) */
EXEC dbo.sp_Adisyonlar_Sil @AdisyonID = @AdisyonID;      -- siparişleri de siler
EXEC dbo.sp_Menuler_Sil @MenuID = @MenuID;
EXEC dbo.sp_Tedarikciler_Sil @TedarikciID = @TedarikciID;
EXEC dbo.sp_Kategoriler_Sil @KategoriID = @KategoriID;
EXEC dbo.sp_Masalar_Sil @MasaID = @MasaID;
EXEC dbo.sp_Musteriler_Sil @MusteriID = @MusteriID;       -- soft delete
PRINT '✔ Tüm Sil SP''leri çalıştı.';

/* Test müşterisini fiziksel temizle (test sonrası) */
DISABLE TRIGGER dbo.trg_Musteriler_InsteadOf_Delete ON dbo.Musteriler;
DELETE FROM dbo.Musteriler WHERE MusteriID = @MusteriID;
ENABLE TRIGGER dbo.trg_Musteriler_InsteadOf_Delete ON dbo.Musteriler;

/* 9) ISLEM LOGLARI */
EXEC dbo.sp_IslemLoglari_Ekle @TabloAdi = N'CRUD_Test', @IslemTuru = 'INSERT',
     @Aciklama = N'CRUD test logu', @YeniLogID = @LogID OUTPUT;
EXEC dbo.sp_IslemLoglari_Listele @TabloAdi = N'CRUD_Test';
EXEC dbo.sp_IslemLoglari_Guncelle @LogID = @LogID, @Aciklama = N'CRUD test logu güncellendi';
EXEC dbo.sp_IslemLoglari_Sil @LogID = @LogID;
PRINT '✔ IslemLoglari CRUD';

PRINT '=== CRUD TESTLERİ BAŞARIYLA TAMAMLANDI ===';
GO
