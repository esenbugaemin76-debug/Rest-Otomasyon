/**************************************************************************************
  DOSYA : Stored Procedure/07_Siparisler.sql
  TABLO : dbo.Siparisler  →  Ekle / Listele / Guncelle / Sil (4 SP)
  NOT   : BirimFiyat verilmezse menünün güncel fiyatı kullanılır (satış anı fiyatı).
          @GarsonID verilirse siparişi alan garson kaydedilir (kim aldı?).
          Kapalı adisyona sipariş eklenemez / sipariş değiştirilemez.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_Siparisler_Ekle
    @AdisyonID      INT,
    @MenuID         INT,
    @Adet           SMALLINT,
    @BirimFiyat     DECIMAL(10,2) = NULL,
    @Durum          VARCHAR(15) = 'Hazirlaniyor',
    @Notlar         NVARCHAR(200) = NULL,
    @GarsonID       INT = NULL,
    @YeniSiparisID  INT = NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Adisyonlar WHERE AdisyonID = @AdisyonID AND Durum = 'Acik')
            THROW 52701, N'Adisyon bulunamadı veya açık değil. Kapalı adisyona sipariş eklenemez.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Menuler WHERE MenuID = @MenuID AND AktifMi = 1)
            THROW 52702, N'Menü bulunamadı veya satışta değil.', 1;

        IF @Adet IS NULL OR @Adet < 1 OR @Adet > 50
            THROW 52703, N'Adet 1 ile 50 arasında olmalıdır.', 1;

        IF @Durum NOT IN ('Hazirlaniyor', 'ServisEdildi', 'Iptal')
            THROW 52704, N'Geçersiz sipariş durumu.', 1;

        IF @GarsonID IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM dbo.Garsonlar WHERE GarsonID = @GarsonID AND AktifMi = 1)
            THROW 52708, N'Siparişi alan garson bulunamadı veya pasif durumda.', 1;

        IF @BirimFiyat IS NULL
            SELECT @BirimFiyat = Fiyat FROM dbo.Menuler WHERE MenuID = @MenuID;

        IF @BirimFiyat IS NULL OR @BirimFiyat <= 0
            THROW 52705, N'Birim fiyat 0''dan büyük olmalıdır.', 1;

        INSERT INTO dbo.Siparisler (AdisyonID, MenuID, Adet, BirimFiyat, Durum, Notlar, GarsonID)
        VALUES (@AdisyonID, @MenuID, @Adet, @BirimFiyat, @Durum, @Notlar, @GarsonID);

        SET @YeniSiparisID = CAST(SCOPE_IDENTITY() AS INT);

        SELECT @YeniSiparisID AS SiparisID,
               CAST(@Adet * @BirimFiyat AS DECIMAL(12,2)) AS SatirTutar,
               N'Sipariş başarıyla eklendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Siparisler_Listele
    @AdisyonID INT = NULL,
    @Durum     VARCHAR(15) = NULL,
    @Baslangic DATETIME2(0) = NULL,
    @Bitis     DATETIME2(0) = NULL,
    @GarsonID  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  s.SiparisID,
            s.AdisyonID,
            a.AdisyonNo,
            a.MasaID,
            s.GarsonID,
            g.AdSoyad AS GarsonAdSoyad,
            s.MenuID,
            mn.MenuAdi,
            k.KategoriAdi,
            s.Adet,
            s.BirimFiyat,
            CAST(s.Adet * s.BirimFiyat AS DECIMAL(12,2)) AS SatirTutar,
            s.Durum,
            s.SiparisTarihi,
            s.Notlar
    FROM dbo.Siparisler AS s
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = s.AdisyonID
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID   = s.MenuID
    INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
    LEFT  JOIN dbo.Garsonlar  AS g  ON g.GarsonID  = s.GarsonID
    WHERE (@AdisyonID IS NULL OR s.AdisyonID = @AdisyonID)
      AND (@Durum IS NULL OR s.Durum = @Durum)
      AND (@GarsonID IS NULL OR s.GarsonID = @GarsonID)
      AND (@Baslangic IS NULL OR s.SiparisTarihi >= @Baslangic)
      AND (@Bitis IS NULL OR s.SiparisTarihi < DATEADD(DAY, 1, @Bitis))
    ORDER BY s.SiparisTarihi DESC, s.SiparisID DESC;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Siparisler_Guncelle
    @SiparisID  INT,
    @Adet       SMALLINT,
    @BirimFiyat DECIMAL(10,2),
    @Durum      VARCHAR(15),
    @Notlar     NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Siparisler WHERE SiparisID = @SiparisID)
            THROW 52706, N'Güncellenecek sipariş bulunamadı.', 1;

        IF EXISTS (SELECT 1
                   FROM dbo.Siparisler AS s
                   INNER JOIN dbo.Adisyonlar AS a ON a.AdisyonID = s.AdisyonID
                   WHERE s.SiparisID = @SiparisID AND a.Durum <> 'Acik')
            THROW 52707, N'Kapalı adisyonun siparişleri değiştirilemez.', 1;

        IF @Adet IS NULL OR @Adet < 1 OR @Adet > 50
            THROW 52703, N'Adet 1 ile 50 arasında olmalıdır.', 1;

        IF @BirimFiyat IS NULL OR @BirimFiyat <= 0
            THROW 52705, N'Birim fiyat 0''dan büyük olmalıdır.', 1;

        IF @Durum NOT IN ('Hazirlaniyor', 'ServisEdildi', 'Iptal')
            THROW 52704, N'Geçersiz sipariş durumu.', 1;

        /* GarsonID bilinçli olarak güncellenmez: siparişi ilk alan garson korunur. */
        UPDATE dbo.Siparisler
           SET Adet = @Adet, BirimFiyat = @BirimFiyat, Durum = @Durum, Notlar = @Notlar
         WHERE SiparisID = @SiparisID;

        SELECT @SiparisID AS SiparisID, N'Sipariş başarıyla güncellendi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_Siparisler_Sil
    @SiparisID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Siparisler WHERE SiparisID = @SiparisID)
            THROW 52706, N'Silinecek sipariş bulunamadı.', 1;

        IF EXISTS (SELECT 1
                   FROM dbo.Siparisler AS s
                   INNER JOIN dbo.Adisyonlar AS a ON a.AdisyonID = s.AdisyonID
                   WHERE s.SiparisID = @SiparisID AND a.Durum <> 'Acik')
            THROW 52707, N'Kapalı adisyonun siparişleri silinemez.', 1;

        DELETE FROM dbo.Siparisler WHERE SiparisID = @SiparisID;

        SELECT @SiparisID AS SiparisID, N'Sipariş silindi.' AS Mesaj;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
PRINT '✔ sp_Siparisler_Ekle / Listele / Guncelle / Sil hazır (GarsonID destekli).';
GO
