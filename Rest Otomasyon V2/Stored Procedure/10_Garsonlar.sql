/**************************************************************************************
  DOSYA : Stored Procedure/10_Garsonlar.sql
  TABLO : dbo.Garsonlar  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : Garson silinmek istenirse geçmiş siparişler korunur; silme yerine pasife alınır.
          Listele, her garsonun toplam aldığı sipariş satırı sayısını da döndürür.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_Ekle
    @AdSoyad       NVARCHAR(60),
    @AktifMi       BIT = 1,
    @YeniGarsonID  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @AdSoyad = LTRIM(RTRIM(@AdSoyad));

        IF @AdSoyad IS NULL OR LEN(@AdSoyad) < 2
            THROW 52801, N'Garson adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE AdSoyad = @AdSoyad)
            THROW 52802, N'Bu garson adı zaten kayıtlı.', 1;

        INSERT INTO dbo.Garsonlar (AdSoyad, AktifMi)
        VALUES (@AdSoyad, ISNULL(@AktifMi, 1));

        SET @YeniGarsonID = CAST(SCOPE_IDENTITY() AS INT);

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
    @AktifMi  BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE GarsonID = @GarsonID)
            THROW 52803, N'Güncellenecek garson bulunamadı.', 1;

        SET @AdSoyad = LTRIM(RTRIM(@AdSoyad));

        IF @AdSoyad IS NULL OR LEN(@AdSoyad) < 2
            THROW 52801, N'Garson adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE AdSoyad = @AdSoyad AND GarsonID <> @GarsonID)
            THROW 52802, N'Bu garson adı zaten kayıtlı.', 1;

        UPDATE dbo.Garsonlar
           SET AdSoyad = @AdSoyad, AktifMi = ISNULL(@AktifMi, 1)
         WHERE GarsonID = @GarsonID;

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

        DELETE FROM dbo.Garsonlar WHERE GarsonID = @GarsonID;

        SELECT @GarsonID AS GarsonID, N'Garson silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Garsonlar_Ekle / Listele / Guncelle / Sil hazır.';
GO
