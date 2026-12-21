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
