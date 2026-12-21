/**************************************************************************************
  DOSYA : Stored Procedure/04_Tedarikciler.sql
  TABLO : dbo.Tedarikciler  →  Ekle / Listele / Guncelle / Sil (4 SP)
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Tedarikciler_Ekle
    @FirmaAdi        NVARCHAR(120),
    @YetkiliKisi     NVARCHAR(100) = NULL,
    @Telefon         VARCHAR(15) = NULL,
    @Email           NVARCHAR(120) = NULL,
    @Adres           NVARCHAR(250) = NULL,
    @VergiNo         VARCHAR(11) = NULL,
    @YeniTedarikciID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @FirmaAdi = LTRIM(RTRIM(@FirmaAdi));

        IF @FirmaAdi IS NULL OR LEN(@FirmaAdi) < 2
            THROW 52401, N'Tedarikçi firma adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Tedarikciler WHERE FirmaAdi = @FirmaAdi)
            THROW 52402, N'Bu firma adı ile kayıtlı bir tedarikçi zaten var.', 1;

        INSERT INTO dbo.Tedarikciler (FirmaAdi, YetkiliKisi, Telefon, Email, Adres, VergiNo)
        VALUES (@FirmaAdi, @YetkiliKisi, @Telefon, @Email, @Adres, @VergiNo);

        SET @YeniTedarikciID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniTedarikciID AS TedarikciID, N'Tedarikçi başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Tedarikciler_Listele
    @Arama       NVARCHAR(120) = NULL,
    @SadeceAktif BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  t.TedarikciID,
            t.FirmaAdi,
            t.YetkiliKisi,
            t.Telefon,
            t.Email,
            t.Adres,
            t.VergiNo,
            t.AktifMi,
            t.KayitTarihi,
            (SELECT COUNT(*) FROM dbo.TedarikciMenuler AS tm WHERE tm.TedarikciID = t.TedarikciID) AS MenuSayisi
    FROM dbo.Tedarikciler AS t
    WHERE (@SadeceAktif = 0 OR t.AktifMi = 1)
      AND (@Arama IS NULL OR @Arama = N''
           OR t.FirmaAdi LIKE N'%' + @Arama + N'%'
           OR ISNULL(t.YetkiliKisi, N'') LIKE N'%' + @Arama + N'%'
           OR ISNULL(t.Telefon, N'') LIKE N'%' + @Arama + N'%')
    ORDER BY t.FirmaAdi;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Tedarikciler_Guncelle
    @TedarikciID INT,
    @FirmaAdi    NVARCHAR(120),
    @YetkiliKisi NVARCHAR(100) = NULL,
    @Telefon     VARCHAR(15) = NULL,
    @Email       NVARCHAR(120) = NULL,
    @Adres       NVARCHAR(250) = NULL,
    @VergiNo     VARCHAR(11) = NULL,
    @AktifMi     BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @FirmaAdi = LTRIM(RTRIM(@FirmaAdi));

        IF NOT EXISTS (SELECT 1 FROM dbo.Tedarikciler WHERE TedarikciID = @TedarikciID)
            THROW 52403, N'Güncellenecek tedarikçi bulunamadı.', 1;

        IF @FirmaAdi IS NULL OR LEN(@FirmaAdi) < 2
            THROW 52401, N'Tedarikçi firma adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Tedarikciler
                   WHERE FirmaAdi = @FirmaAdi AND TedarikciID <> @TedarikciID)
            THROW 52402, N'Bu firma adı başka bir tedarikçide kayıtlı.', 1;

        UPDATE dbo.Tedarikciler
           SET FirmaAdi = @FirmaAdi, YetkiliKisi = @YetkiliKisi, Telefon = @Telefon,
               Email = @Email, Adres = @Adres, VergiNo = @VergiNo, AktifMi = @AktifMi
         WHERE TedarikciID = @TedarikciID;

        SELECT @TedarikciID AS TedarikciID, N'Tedarikçi başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Tedarikciler_Sil
    @TedarikciID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Tedarikciler WHERE TedarikciID = @TedarikciID)
            THROW 52403, N'Silinecek tedarikçi bulunamadı.', 1;

        IF EXISTS (SELECT 1 FROM dbo.TedarikciMenuler WHERE TedarikciID = @TedarikciID)
            THROW 52404, N'Bu tedarikçiye bağlı menü/fiyat kayıtları var. Önce bağlantıları silin.', 1;

        DELETE FROM dbo.Tedarikciler WHERE TedarikciID = @TedarikciID;

        SELECT @TedarikciID AS TedarikciID, N'Tedarikçi silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Tedarikciler_Ekle / Listele / Guncelle / Sil hazır.';
GO
