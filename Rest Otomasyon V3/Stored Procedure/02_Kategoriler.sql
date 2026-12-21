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
