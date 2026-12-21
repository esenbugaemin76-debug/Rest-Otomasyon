/**************************************************************************************
  DOSYA : Stored Procedure/01_Musteriler.sql
  TABLO : dbo.Musteriler  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : Silme SP'si fiziksel silmez; INSTEAD OF DELETE trigger'ı soft delete yapar.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ================================ 1) EKLE ======================================== */
CREATE OR ALTER PROCEDURE dbo.sp_Musteriler_Ekle
    @Ad            NVARCHAR(50),
    @Soyad         NVARCHAR(50),
    @Telefon       VARCHAR(15),
    @Email         NVARCHAR(120) = NULL,
    @Adres         NVARCHAR(250) = NULL,
    @YeniMusteriID INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @Ad      = LTRIM(RTRIM(@Ad));
        SET @Soyad   = LTRIM(RTRIM(@Soyad));
        SET @Telefon = LTRIM(RTRIM(@Telefon));

        IF @Ad IS NULL OR LEN(@Ad) < 2 OR @Soyad IS NULL OR LEN(@Soyad) < 2
            THROW 52101, N'Ad ve soyad en az 2 karakter olmalıdır.', 1;

        IF @Telefon IS NULL OR LEN(@Telefon) < 10
            THROW 52102, N'Telefon en az 10 karakter olmalıdır.', 1;

        IF @Email IS NOT NULL AND @Email NOT LIKE '%_@_%._%'
            THROW 52103, N'Geçersiz e-posta adresi.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Musteriler WHERE Telefon = @Telefon)
            THROW 52104, N'Bu telefon numarası ile kayıtlı bir müşteri zaten var.', 1;

        INSERT INTO dbo.Musteriler (Ad, Soyad, Telefon, Email, Adres)
        VALUES (@Ad, @Soyad, @Telefon, @Email, @Adres);

        SET @YeniMusteriID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniMusteriID AS MusteriID, N'Müşteri başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ================================ 2) LISTELE ===================================== */
CREATE OR ALTER PROCEDURE dbo.sp_Musteriler_Listele
    @Arama       NVARCHAR(100) = NULL,
    @SadeceAktif BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  mu.MusteriID,
            mu.Ad,
            mu.Soyad,
            CONCAT(mu.Ad, N' ', mu.Soyad)                   AS AdSoyad,
            mu.Telefon,
            mu.Email,
            mu.Adres,
            mu.AktifMi,
            mu.KayitTarihi,
            COUNT(a.AdisyonID)                              AS AdisyonSayisi
    FROM dbo.Musteriler AS mu
    LEFT JOIN dbo.Adisyonlar AS a
           ON a.MusteriID = mu.MusteriID
          AND a.Durum <> 'Iptal'
    WHERE mu.SilindiMi = 0
      AND (@SadeceAktif = 0 OR mu.AktifMi = 1)
      AND (@Arama IS NULL OR @Arama = N''
           OR mu.Ad LIKE N'%' + @Arama + N'%'
           OR mu.Soyad LIKE N'%' + @Arama + N'%'
           OR mu.Telefon LIKE N'%' + @Arama + N'%'
           OR ISNULL(mu.Email, N'') LIKE N'%' + @Arama + N'%')
    GROUP BY mu.MusteriID, mu.Ad, mu.Soyad, mu.Telefon, mu.Email,
             mu.Adres, mu.AktifMi, mu.KayitTarihi
    ORDER BY mu.MusteriID;
END
GO

/* ================================ 3) GUNCELLE ==================================== */
CREATE OR ALTER PROCEDURE dbo.sp_Musteriler_Guncelle
    @MusteriID INT,
    @Ad        NVARCHAR(50),
    @Soyad     NVARCHAR(50),
    @Telefon   VARCHAR(15),
    @Email     NVARCHAR(120) = NULL,
    @Adres     NVARCHAR(250) = NULL,
    @AktifMi   BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @Ad      = LTRIM(RTRIM(@Ad));
        SET @Soyad   = LTRIM(RTRIM(@Soyad));
        SET @Telefon = LTRIM(RTRIM(@Telefon));

        IF NOT EXISTS (SELECT 1 FROM dbo.Musteriler WHERE MusteriID = @MusteriID AND SilindiMi = 0)
            THROW 52105, N'Güncellenecek müşteri bulunamadı (veya silinmiş).', 1;

        IF @Ad IS NULL OR LEN(@Ad) < 2 OR @Soyad IS NULL OR LEN(@Soyad) < 2
            THROW 52101, N'Ad ve soyad en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Musteriler WHERE Telefon = @Telefon AND MusteriID <> @MusteriID)
            THROW 52104, N'Bu telefon numarası başka bir müşteride kayıtlı.', 1;

        UPDATE dbo.Musteriler
           SET Ad = @Ad, Soyad = @Soyad, Telefon = @Telefon,
               Email = @Email, Adres = @Adres, AktifMi = @AktifMi
         WHERE MusteriID = @MusteriID AND SilindiMi = 0;

        SELECT @MusteriID AS MusteriID, N'Müşteri başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ================================ 4) SIL ========================================= */
CREATE OR ALTER PROCEDURE dbo.sp_Musteriler_Sil
    @MusteriID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Musteriler WHERE MusteriID = @MusteriID AND SilindiMi = 0)
            THROW 52105, N'Silinecek müşteri bulunamadı (veya zaten silinmiş).', 1;

        DELETE FROM dbo.Musteriler WHERE MusteriID = @MusteriID;

        SELECT @MusteriID AS MusteriID,
               N'Müşteri soft-delete edildi (fiziksel silinmedi).' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Musteriler_Ekle / Listele / Guncelle / Sil hazır.';
GO
