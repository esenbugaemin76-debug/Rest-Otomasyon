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
