/**************************************************************************************
  DOSYA : Stored Procedure/05_Masalar.sql
  TABLO : dbo.Masalar  →  Ekle / Listele / Guncelle / Sil (4 SP)
          + RezerveEt / RezerveKaldir (2 SP — masa kartındaki sarı "REZERVE" durumu)
  NOT   : Rezervasyon yalnızca BOŞ masaya yapılabilir; masa doluysa engellenir.
          Adisyon açıldığında (sp_Adisyonlar_Ekle) rezervasyon otomatik kalkar.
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
            CASE WHEN a.AdisyonID IS NOT NULL THEN N'Dolu'
                 WHEN m.RezerveMi = 1 THEN N'Rezerve'
                 ELSE N'Bos' END AS DolulukDurumu,
            m.RezerveMi,
            m.RezerveSaat,
            m.RezerveNot,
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
    @MasaID      INT,
    @MasaNo      VARCHAR(10),
    @Kapasite    TINYINT,
    @Bolum       NVARCHAR(40),
    @AktifMi     BIT = 1,
    @RezerveMi   BIT = NULL,
    @RezerveSaat DATETIME2(0) = NULL,
    @RezerveNot  NVARCHAR(100) = NULL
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

        /* Rezervasyon alanları yalnızca açıkça gönderilirse değişir (geriye dönük uyumlu). */
        UPDATE dbo.Masalar
           SET MasaNo       = @MasaNo,
               Kapasite     = @Kapasite,
               Bolum        = @Bolum,
               AktifMi      = @AktifMi,
               RezerveMi    = ISNULL(@RezerveMi, RezerveMi),
               RezerveSaat  = CASE WHEN @RezerveMi = 0 THEN NULL
                                   ELSE ISNULL(@RezerveSaat, RezerveSaat) END,
               RezerveNot   = CASE WHEN @RezerveMi = 0 THEN NULL
                                   ELSE COALESCE(@RezerveNot, RezerveNot) END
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

/* ------------------------------------------------------------------------------------
   REZERVASYON — boş masayı önceden ayır / ayırmayı kaldır
   ------------------------------------------------------------------------------------ */
CREATE OR ALTER PROCEDURE dbo.sp_Masalar_RezerveEt
    @MasaID      INT,
    @RezerveSaat DATETIME2(0) = NULL,
    @RezerveNot  NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        DECLARE @MasaNo VARCHAR(10), @AktifMi BIT;

        SELECT @MasaNo = MasaNo, @AktifMi = AktifMi
        FROM dbo.Masalar
        WHERE MasaID = @MasaID;

        IF @MasaNo IS NULL OR @AktifMi = 0
            THROW 52511, N'Masa bulunamadı veya pasif durumda.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE MasaID = @MasaID AND Durum = 'Acik')
            THROW 52512, N'Dolu masaya rezervasyon yapılamaz; önce hesabı kapatın.', 1;

        IF @RezerveSaat IS NOT NULL AND @RezerveSaat < DATEADD(MINUTE, -5, SYSDATETIME())
            THROW 52513, N'Rezervasyon saati geçmişte olamaz.', 1;

        SET @RezerveNot = NULLIF(LTRIM(RTRIM(@RezerveNot)), N'');

        UPDATE dbo.Masalar
           SET RezerveMi   = 1,
               RezerveSaat = @RezerveSaat,
               RezerveNot  = @RezerveNot
         WHERE MasaID = @MasaID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Masalar', 'UPDATE', @MasaID,
                CONCAT(N'Masa rezerve edildi: ', @MasaNo,
                       CASE WHEN @RezerveSaat IS NOT NULL
                            THEN N' · Saat: ' + CONVERT(NVARCHAR(5), @RezerveSaat, 108) ELSE N'' END,
                       CASE WHEN @RezerveNot IS NOT NULL
                            THEN N' · Not: ' + @RezerveNot ELSE N'' END),
                dbo.fn_AktifKullanici());

        SELECT @MasaID AS MasaID, N'Masa rezerve edildi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Masalar_RezerveKaldir
    @MasaID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        DECLARE @MasaNo VARCHAR(10), @RezerveMi BIT;

        SELECT @MasaNo = MasaNo, @RezerveMi = RezerveMi
        FROM dbo.Masalar
        WHERE MasaID = @MasaID;

        IF @MasaNo IS NULL
            THROW 52511, N'Masa bulunamadı.', 1;

        IF @RezerveMi = 0
            THROW 52514, N'Bu masada aktif rezervasyon yok.', 1;

        UPDATE dbo.Masalar
           SET RezerveMi   = 0,
               RezerveSaat = NULL,
               RezerveNot  = NULL
         WHERE MasaID = @MasaID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Masalar', 'UPDATE', @MasaID,
                CONCAT(N'Masa rezervasyonu kaldırıldı: ', @MasaNo),
                dbo.fn_AktifKullanici());

        SELECT @MasaID AS MasaID, N'Masa rezervasyonu kaldırıldı.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Masalar_Ekle / Listele / Guncelle / Sil + RezerveEt / RezerveKaldir hazır.';
GO
