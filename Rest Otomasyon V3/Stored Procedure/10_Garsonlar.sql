/**************************************************************************************
  DOSYA : Stored Procedure/10_Garsonlar.sql
  TABLO : dbo.Garsonlar  →  Ekle / Listele / Guncelle / Sil (4 SP)
          + Dogrula / SifreDegistir (2 SP — uygulamaya giriş ve şifre yönetimi)
  NOT   : Şifreler düz metin saklanmaz; SHA-256 özeti (SifreHash) tutulur.
          Yeni personelin varsayılan şifresi 1234'tür.
          Garson silinmek istenirse geçmiş siparişler korunur; silme yerine pasife alınır.
          Listele, her garsonun toplam aldığı sipariş satırı sayısını da döndürür.
          Tüm değişiklikler IslemLoglari'na kullanıcı adıyla yazılır.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_Ekle
    @AdSoyad       NVARCHAR(60),
    @AktifMi       BIT = 1,
    @Sifre         NVARCHAR(60) = NULL,
    @YeniGarsonID  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        SET @AdSoyad = LTRIM(RTRIM(@AdSoyad));
        SET @Sifre   = NULLIF(LTRIM(RTRIM(@Sifre)), N'');

        IF @AdSoyad IS NULL OR LEN(@AdSoyad) < 2
            THROW 52801, N'Garson adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE AdSoyad = @AdSoyad)
            THROW 52802, N'Bu garson adı zaten kayıtlı.', 1;

        IF @Sifre IS NULL SET @Sifre = N'1234';

        IF LEN(@Sifre) < 4
            THROW 52805, N'Şifre en az 4 karakter olmalıdır.', 1;

        INSERT INTO dbo.Garsonlar (AdSoyad, SifreHash, AktifMi)
        VALUES (@AdSoyad, HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), @Sifre)), ISNULL(@AktifMi, 1));

        SET @YeniGarsonID = CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Garsonlar', 'INSERT', @YeniGarsonID,
                CONCAT(N'Yeni personel eklendi: ', @AdSoyad,
                       CASE WHEN ISNULL(@AktifMi, 1) = 1 THEN N' (aktif)' ELSE N' (pasif)' END),
                dbo.fn_AktifKullanici());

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

    /* SifreHash bilinçli olarak döndürülmez (girovda/ekranda görünmesin). */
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
    @AktifMi  BIT = 1,
    @Sifre    NVARCHAR(60) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE GarsonID = @GarsonID)
            THROW 52803, N'Güncellenecek garson bulunamadı.', 1;

        SET @AdSoyad = LTRIM(RTRIM(@AdSoyad));
        SET @Sifre   = NULLIF(LTRIM(RTRIM(@Sifre)), N'');

        IF @AdSoyad IS NULL OR LEN(@AdSoyad) < 2
            THROW 52801, N'Garson adı en az 2 karakter olmalıdır.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE AdSoyad = @AdSoyad AND GarsonID <> @GarsonID)
            THROW 52802, N'Bu garson adı zaten kayıtlı.', 1;

        IF @Sifre IS NOT NULL AND LEN(@Sifre) < 4
            THROW 52805, N'Şifre en az 4 karakter olmalıdır.', 1;

        DECLARE @EskiAd NVARCHAR(60), @EskiAktif BIT;
        SELECT @EskiAd = AdSoyad, @EskiAktif = AktifMi
        FROM dbo.Garsonlar
        WHERE GarsonID = @GarsonID;

        UPDATE dbo.Garsonlar
           SET AdSoyad    = @AdSoyad,
               AktifMi    = ISNULL(@AktifMi, 1),
               SifreHash  = CASE WHEN @Sifre IS NULL THEN SifreHash
                                 ELSE HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), @Sifre)) END
         WHERE GarsonID = @GarsonID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Garsonlar', 'UPDATE', @GarsonID,
                CONCAT(N'Personel güncellendi: ', @EskiAd,
                       CASE WHEN @EskiAd <> @AdSoyad THEN N' → ' + @AdSoyad ELSE N'' END,
                       CASE WHEN @EskiAktif <> ISNULL(@AktifMi, 1)
                            THEN N' · Durum: ' + CASE WHEN ISNULL(@AktifMi, 1) = 1 THEN N'aktif' ELSE N'pasif' END
                            ELSE N'' END,
                       CASE WHEN @Sifre IS NOT NULL THEN N' · Şifre yenilendi' ELSE N'' END),
                dbo.fn_AktifKullanici());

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

        DECLARE @AdSoyad NVARCHAR(60);
        SELECT @AdSoyad = AdSoyad FROM dbo.Garsonlar WHERE GarsonID = @GarsonID;

        DELETE FROM dbo.Garsonlar WHERE GarsonID = @GarsonID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Garsonlar', 'DELETE', @GarsonID,
                CONCAT(N'Personel silindi: ', @AdSoyad),
                dbo.fn_AktifKullanici());

        SELECT @GarsonID AS GarsonID, N'Garson silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

/* ------------------------------------------------------------------------------------
   GİRİŞ DOĞRULAMA — ad soyad + şifre kontrolü (şifre özet üzerinden karşılaştırılır)
   ------------------------------------------------------------------------------------ */
CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_Dogrula
    @AdSoyad NVARCHAR(60),
    @Sifre   NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;

    SET @AdSoyad = LTRIM(RTRIM(@AdSoyad));
    SET @Sifre   = LTRIM(RTRIM(@Sifre));

    DECLARE @GarsonID INT = NULL, @AktifMi BIT = NULL, @SifreHash VARBINARY(32) = NULL;

    SELECT @GarsonID = GarsonID, @AktifMi = AktifMi, @SifreHash = SifreHash
    FROM dbo.Garsonlar
    WHERE AdSoyad = @AdSoyad;

    IF @GarsonID IS NULL
    BEGIN
        SELECT CAST(0 AS BIT) AS Basarili, N'Ad soyad veya şifre hatalı.' AS Mesaj,
               CAST(NULL AS INT) AS GarsonID, CAST(NULL AS NVARCHAR(60)) AS AdSoyad;
        RETURN;
    END

    IF @Sifre IS NULL OR @SifreHash <> HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), @Sifre))
    BEGIN
        SELECT CAST(0 AS BIT) AS Basarili, N'Ad soyad veya şifre hatalı.' AS Mesaj,
               CAST(NULL AS INT) AS GarsonID, CAST(NULL AS NVARCHAR(60)) AS AdSoyad;
        RETURN;
    END

    IF @AktifMi = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS Basarili, N'Bu personel hesabı pasif durumda. Patronunuza başvurun.' AS Mesaj,
               CAST(NULL AS INT) AS GarsonID, CAST(NULL AS NVARCHAR(60)) AS AdSoyad;
        RETURN;
    END

    SELECT CAST(1 AS BIT) AS Basarili, N'Giriş başarılı.' AS Mesaj,
           @GarsonID AS GarsonID, @AdSoyad AS AdSoyad;
END
GO

/* ------------------------------------------------------------------------------------
   ŞİFRE DEĞİŞTİR — giriş yapmış personel kendi şifresini değiştirir
   ------------------------------------------------------------------------------------ */
CREATE OR ALTER PROCEDURE dbo.sp_Garsonlar_SifreDegistir
    @GarsonID  INT,
    @EskiSifre NVARCHAR(60),
    @YeniSifre NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        DECLARE @AdSoyad NVARCHAR(60), @SifreHash VARBINARY(32);

        SELECT @AdSoyad = AdSoyad, @SifreHash = SifreHash
        FROM dbo.Garsonlar
        WHERE GarsonID = @GarsonID;

        IF @AdSoyad IS NULL
            THROW 52803, N'Garson bulunamadı.', 1;

        SET @YeniSifre = LTRIM(RTRIM(@YeniSifre));

        IF @YeniSifre IS NULL OR LEN(@YeniSifre) < 4
            THROW 52805, N'Yeni şifre en az 4 karakter olmalıdır.', 1;

        IF @EskiSifre IS NULL
           OR @SifreHash <> HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), LTRIM(RTRIM(@EskiSifre))))
            THROW 52806, N'Mevcut şifre hatalı.', 1;

        UPDATE dbo.Garsonlar
           SET SifreHash = HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), @YeniSifre))
         WHERE GarsonID = @GarsonID;

        INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
        VALUES (N'Garsonlar', 'UPDATE', @GarsonID,
                CONCAT(N'Personel kendi şifresini değiştirdi: ', @AdSoyad),
                dbo.fn_AktifKullanici());

        SELECT @GarsonID AS GarsonID, N'Şifreniz başarıyla değiştirildi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Garsonlar_Ekle / Listele / Guncelle / Sil + Dogrula / SifreDegistir hazır.';
GO
