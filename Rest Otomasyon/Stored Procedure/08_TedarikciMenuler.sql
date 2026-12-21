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
