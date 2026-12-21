/**************************************************************************************
  DOSYA : Stored Procedure/09_IslemLoglari.sql
  TABLO : dbo.IslemLoglari (audit)  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : Tablo normalde trigger'lar tarafından doldurulur. Bu SP'ler yönetim/raporlama
          ve tam CRUD kapsamı için sağlanmıştır; güncelleme yalnızca açıklama alanındadır.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_IslemLoglari_Ekle
    @TabloAdi  SYSNAME,
    @IslemTuru VARCHAR(10),
    @KayitID   INT = NULL,
    @Aciklama  NVARCHAR(400) = NULL,
    @Kullanici NVARCHAR(128) = NULL,
    @YeniLogID BIGINT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF @TabloAdi IS NULL OR LEN(LTRIM(RTRIM(@TabloAdi))) = 0
            THROW 52901, N'Tablo adı boş olamaz.', 1;

        IF @IslemTuru NOT IN ('INSERT', 'UPDATE', 'DELETE')
            THROW 52902, N'İşlem türü INSERT / UPDATE / DELETE olmalıdır.', 1;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (@TabloAdi, @IslemTuru, @KayitID, @Aciklama,
                COALESCE(NULLIF(LTRIM(RTRIM(@Kullanici)), N''), dbo.fn_AktifKullanici()));

        SET @YeniLogID = CAST(SCOPE_IDENTITY() AS BIGINT);

        SELECT @YeniLogID AS LogID, N'Log kaydı eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_IslemLoglari_Listele
    @TabloAdi  SYSNAME = NULL,
    @IslemTuru VARCHAR(10) = NULL,
    @Baslangic DATETIME2(0) = NULL,
    @Bitis     DATETIME2(0) = NULL,
    @Top       INT = 100
AS
BEGIN
    SET NOCOUNT ON;

    IF @Top IS NULL OR @Top < 1 SET @Top = 100;
    IF @Top > 1000 SET @Top = 1000;

    SELECT TOP (@Top)
            LogID, TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici, LogTarihi
    FROM dbo.IslemLoglari
    WHERE (@TabloAdi IS NULL OR TabloAdi = @TabloAdi)
      AND (@IslemTuru IS NULL OR IslemTuru = @IslemTuru)
      AND (@Baslangic IS NULL OR LogTarihi >= @Baslangic)
      AND (@Bitis IS NULL OR LogTarihi < DATEADD(DAY, 1, @Bitis))
    ORDER BY LogID DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_IslemLoglari_Guncelle
    @LogID    BIGINT,
    @Aciklama NVARCHAR(400) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.IslemLoglari WHERE LogID = @LogID)
            THROW 52903, N'Güncellenecek log kaydı bulunamadı.', 1;

        UPDATE dbo.IslemLoglari SET Aciklama = @Aciklama WHERE LogID = @LogID;

        SELECT @LogID AS LogID, N'Log açıklaması güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_IslemLoglari_Sil
    @LogID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.IslemLoglari WHERE LogID = @LogID)
            THROW 52903, N'Silinecek log kaydı bulunamadı.', 1;

        DELETE FROM dbo.IslemLoglari WHERE LogID = @LogID;

        SELECT @LogID AS LogID, N'Log kaydı silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_IslemLoglari_Ekle / Listele / Guncelle / Sil hazır.';
GO
