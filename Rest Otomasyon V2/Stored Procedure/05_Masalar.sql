/**************************************************************************************
  DOSYA : Stored Procedure/05_Masalar.sql
  TABLO : dbo.Masalar  →  Ekle / Listele / Guncelle / Sil (4 SP)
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
            CASE WHEN a.AdisyonID IS NULL THEN N'Bos' ELSE N'Dolu' END AS DolulukDurumu,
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
    @MasaID   INT,
    @MasaNo   VARCHAR(10),
    @Kapasite TINYINT,
    @Bolum    NVARCHAR(40),
    @AktifMi  BIT = 1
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

        UPDATE dbo.Masalar
           SET MasaNo = @MasaNo, Kapasite = @Kapasite, Bolum = @Bolum, AktifMi = @AktifMi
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
PRINT '✔ sp_Masalar_Ekle / Listele / Guncelle / Sil hazır.';
GO
