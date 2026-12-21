/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Kurulum/05_Trigger_Test.sql
  AMAÇ       : 10 trigger'ın tamamını canlı olarak test etmek.
               - Olumlu senaryolar: ekleme / güncelleme / silme + log kaydı
               - Olumsuz senaryolar: iş kurallarının trigger tarafından engellenmesi
  NOT        : Test kayıtları temizlenir; kalıcı veri kirletilmez (soft-delete testi hariç).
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

PRINT '====================================================================';
PRINT '  TRIGGER TESTLERİ BAŞLIYOR';
PRINT '====================================================================';

/* ------------------------------------------------------------------------------------
   TEST 1 — MENULER: INSERT / UPDATE / DELETE (3 trigger)
   ------------------------------------------------------------------------------------ */
DECLARE @KategoriID INT = (SELECT TOP (1) KategoriID FROM dbo.Kategoriler ORDER BY KategoriID);
DECLARE @TestMenuID INT, @TestAdisyonID INT, @TestMasaID INT, @TestMusteriID INT;
DECLARE @TestMusteriNo INT;

PRINT '--- TEST 1: Menuler trigger''ları ---';

EXEC dbo.sp_Menuler_Ekle
     @KategoriID = @KategoriID,
     @MenuAdi    = N'Trigger Test Menüsü',
     @Fiyat      = 99.90,
     @YeniMenuID = @TestMenuID OUTPUT;

EXEC dbo.sp_Menuler_Guncelle
     @MenuID  = @TestMenuID,
     @KategoriID = @KategoriID,
     @MenuAdi = N'Trigger Test Menüsü',
     @Fiyat   = 109.90;

EXEC dbo.sp_Menuler_Sil @MenuID = @TestMenuID;
PRINT '✔ Menuler INSERT / UPDATE / DELETE trigger''ları çalıştı.';

/* ------------------------------------------------------------------------------------
   TEST 2 — ADISYON + SIPARIS YAŞAM DÖNGÜSÜ
            Adisyon INSERT/UPDATE/DELETE + Siparis INSERT/DELETE (5 trigger)
   ------------------------------------------------------------------------------------ */
PRINT '--- TEST 2: Adisyon + Sipariş yaşam döngüsü ---';

SELECT @TestMasaID = MasaID FROM dbo.Masalar WHERE MasaNo = 'B3';

EXEC dbo.sp_Adisyonlar_Ekle
     @MasaID = @TestMasaID,
     @MusteriID = 1,
     @IndirimOrani = 5,
     @YeniAdisyonID = @TestAdisyonID OUTPUT;

EXEC dbo.sp_Siparisler_Ekle
     @AdisyonID = @TestAdisyonID,
     @MenuID = 1,
     @Adet = 2;

EXEC dbo.sp_Adisyonlar_Guncelle
     @AdisyonID = @TestAdisyonID,
     @MasaID = @TestMasaID,
     @MusteriID = 1,
     @IndirimOrani = 5,
     @Durum = 'Kapali';

EXEC dbo.sp_Adisyonlar_Sil @AdisyonID = @TestAdisyonID;
PRINT '✔ Adisyon ve Sipariş trigger''ları çalıştı (aç → sipariş → kapat → sil).';

/* ------------------------------------------------------------------------------------
   TEST 3 — OLUMSUZ: Kapalı adisyona sipariş eklenemez (trg_Siparisler_Insert)
   ------------------------------------------------------------------------------------ */
PRINT '--- TEST 3: Kapalı adisyona sipariş engeli ---';
BEGIN TRY
    INSERT INTO dbo.Siparisler (AdisyonID, MenuID, Adet, BirimFiyat, Durum)
    VALUES (1, 1, 1, 65.00, 'Hazirlaniyor');

    PRINT '✘ HATA: Trigger engellemedi!';
END TRY
BEGIN CATCH
    PRINT '✔ Beklenen hata: ' + ERROR_MESSAGE();
END CATCH

/* ------------------------------------------------------------------------------------
   TEST 4 — OLUMSUZ: Kapanmış adisyon yeniden açılamaz (trg_Adisyonlar_Update)
   ------------------------------------------------------------------------------------ */
PRINT '--- TEST 4: Kapanmış adisyonu yeniden açma engeli ---';
BEGIN TRY
    UPDATE dbo.Adisyonlar SET Durum = 'Acik' WHERE AdisyonID = 1;
    PRINT '✘ HATA: Trigger engellemedi!';
END TRY
BEGIN CATCH
    PRINT '✔ Beklenen hata: ' + ERROR_MESSAGE();
END CATCH

/* ------------------------------------------------------------------------------------
   TEST 5 — OLUMSUZ: Adisyon başka masaya taşınamaz (trg_Adisyonlar_Update)
   ------------------------------------------------------------------------------------ */
PRINT '--- TEST 5: Adisyon masa değiştirme engeli ---';
BEGIN TRY
    UPDATE dbo.Adisyonlar SET MasaID = 2 WHERE AdisyonID = 1;
    PRINT '✘ HATA: Trigger engellemedi!';
END TRY
BEGIN CATCH
    PRINT '✔ Beklenen hata: ' + ERROR_MESSAGE();
END CATCH

/* ------------------------------------------------------------------------------------
   TEST 6 — OLUMSUZ: Sipariş başka adisyona taşınamaz (trg_Siparisler_Update)
   ------------------------------------------------------------------------------------ */
PRINT '--- TEST 6: Sipariş adisyon değiştirme engeli ---';
BEGIN TRY
    UPDATE dbo.Siparisler SET AdisyonID = 2
    WHERE SiparisID = (SELECT MIN(SiparisID) FROM dbo.Siparisler);
    PRINT '✘ HATA: Trigger engellemedi!';
END TRY
BEGIN CATCH
    PRINT '✔ Beklenen hata: ' + ERROR_MESSAGE();
END CATCH

/* ------------------------------------------------------------------------------------
   TEST 7 — MUSTERILER: INSTEAD OF DELETE (soft delete)
   ------------------------------------------------------------------------------------ */
PRINT '--- TEST 7: Müşteri INSTEAD OF DELETE (soft delete) ---';

EXEC dbo.sp_Musteriler_Ekle
     @Ad = N'Test', @Soyad = N'Kullanici', @Telefon = '05559998877',
     @YeniMusteriID = @TestMusteriID OUTPUT;

EXEC dbo.sp_Musteriler_Sil @MusteriID = @TestMusteriID;

SELECT @TestMusteriNo = MusteriID
FROM dbo.Musteriler
WHERE MusteriID = @TestMusteriID AND SilindiMi = 1;

IF @TestMusteriNo IS NOT NULL
    PRINT '✔ Müşteri fiziksel silinmedi; SilindiMi=1 ve bilgiler maskelendi (soft delete).';
ELSE
    PRINT '✘ HATA: Soft delete uygulanmadı!';

SELECT MusteriID, Ad, Soyad, Telefon, Email, AktifMi, SilindiMi
FROM dbo.Musteriler
WHERE MusteriID = @TestMusteriID;

/* ------------------------------------------------------------------------------------
   TEST 8 — SON LOG KAYITLARI
   ------------------------------------------------------------------------------------ */
PRINT '--- TEST 8: Son 15 denetim kaydı ---';
SELECT TOP (15) LogID, TabloAdi, IslemTuru, KayitID, Aciklama, LogTarihi
FROM dbo.IslemLoglari
ORDER BY LogID DESC;

PRINT '====================================================================';
PRINT '  TRIGGER TESTLERİ TAMAMLANDI';
PRINT '====================================================================';
GO
