/**************************************************************************************
  DOSYA : Stored Procedure/11_MasaHaritasi.sql
  AMAÇ  : Garson ekranının iki ana sorgusu:
            1) sp_MasaHaritasi   → her masa için tek satırlık özet (boş/dolu, tutar,
                                   teslim edilen / bekleyen sipariş, garson, saat)
            2) sp_AyinCalisani   → seçili ayda garsonların sipariş performansı sıralaması
                                   (ilk satır = ayın çalışanı; yalnızca patron görür)
  NOT   : Toplam tutarlar hesaplanarak döner; tabloda saklanmaz (3N).
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_MasaHaritasi
    @SadeceAktif BIT = 1,
    @Bolum       NVARCHAR(40) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH AcikAdisyon AS
    (
        SELECT a.AdisyonID, a.AdisyonNo, a.MasaID, a.MusteriID,
               a.AcilisTarihi, a.IndirimOrani
        FROM dbo.Adisyonlar AS a
        WHERE a.Durum = 'Acik'
    ),
    SiparisOzet AS
    (
        SELECT s.AdisyonID,
               SUM(CASE WHEN s.Durum <> 'Iptal' THEN 1 ELSE 0 END)                              AS SiparisKalem,
               ISNULL(SUM(CASE WHEN s.Durum <> 'Iptal' THEN s.Adet ELSE 0 END), 0)              AS ToplamAdet,
               ISNULL(SUM(CASE WHEN s.Durum = 'ServisEdildi' THEN s.Adet ELSE 0 END), 0)        AS TeslimEdilenAdet,
               ISNULL(SUM(CASE WHEN s.Durum = 'Hazirlaniyor' THEN s.Adet ELSE 0 END), 0)        AS BekleyenAdet,
               SUM(CASE WHEN s.Durum = 'Hazirlaniyor' THEN 1 ELSE 0 END)                         AS BekleyenKalem,
               ISNULL(SUM(CASE WHEN s.Durum <> 'Iptal' THEN s.Adet * s.BirimFiyat ELSE 0 END), 0) AS BrutTutar,
               MAX(s.SiparisTarihi)                                                             AS SonSiparisTarihi
        FROM dbo.Siparisler AS s
        INNER JOIN AcikAdisyon AS a ON a.AdisyonID = s.AdisyonID
        GROUP BY s.AdisyonID
    ),
    AdisyonGarson AS
    (
        SELECT s.AdisyonID,
               STUFF((
                   SELECT DISTINCT N', ' + g.AdSoyad
                   FROM dbo.Siparisler AS s2
                   INNER JOIN dbo.Garsonlar AS g ON g.GarsonID = s2.GarsonID
                   WHERE s2.AdisyonID = s.AdisyonID AND s2.Durum <> 'Iptal'
                   ORDER BY N', ' + g.AdSoyad
                   FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 2, N'') AS GarsonAdSoyad
        FROM dbo.Siparisler AS s
        INNER JOIN AcikAdisyon AS a ON a.AdisyonID = s.AdisyonID
        GROUP BY s.AdisyonID
    )
    SELECT  m.MasaID,
            m.MasaNo,
            m.Kapasite,
            m.Bolum,
            m.AktifMi,
            CASE WHEN a.AdisyonID IS NOT NULL THEN 'Dolu'
                 WHEN m.RezerveMi = 1 THEN 'Rezerve'
                 ELSE 'Bos' END                                                             AS Durum,
            m.RezerveMi,
            m.RezerveSaat,
            m.RezerveNot,
            a.AdisyonID,
            a.AdisyonNo,
            a.AcilisTarihi,
            a.MusteriID,
            CASE WHEN mu.MusteriID IS NULL THEN NULL
                 ELSE mu.Ad + N' ' + mu.Soyad END                                            AS MusteriAdSoyad,
            CAST(ISNULL(a.IndirimOrani, 0) AS DECIMAL(5,2))                                  AS IndirimOrani,
            ISNULL(o.SiparisKalem, 0)                                                        AS SiparisKalem,
            ISNULL(o.ToplamAdet, 0)                                                          AS ToplamAdet,
            ISNULL(o.TeslimEdilenAdet, 0)                                                    AS TeslimEdilenAdet,
            ISNULL(o.BekleyenAdet, 0)                                                        AS BekleyenAdet,
            ISNULL(o.BekleyenKalem, 0)                                                       AS BekleyenKalem,
            CAST(ISNULL(o.BrutTutar, 0) AS DECIMAL(12,2))                                    AS BrutTutar,
            CAST(ISNULL(o.BrutTutar, 0) * (1 - ISNULL(a.IndirimOrani, 0) / 100.0)
                 AS DECIMAL(12,2))                                                           AS NetTutar,
            o.SonSiparisTarihi,
            g.GarsonAdSoyad,
            CASE WHEN a.AdisyonID IS NULL AND m.RezerveMi = 1     THEN 'Rezerve'
                 WHEN a.AdisyonID IS NULL                          THEN 'Bos'
                 WHEN ISNULL(o.SiparisKalem, 0) = 0                THEN 'SiparisYok'
                 WHEN ISNULL(o.BekleyenKalem, 0) = 0               THEN 'TeslimEdildi'
                 ELSE 'Hazirlaniyor' END                                                     AS ServisDurumu
    FROM dbo.Masalar AS m
    LEFT JOIN AcikAdisyon  AS a  ON a.MasaID   = m.MasaID
    LEFT JOIN dbo.Musteriler AS mu ON mu.MusteriID = a.MusteriID
    LEFT JOIN SiparisOzet  AS o  ON o.AdisyonID = a.AdisyonID
    LEFT JOIN AdisyonGarson AS g ON g.AdisyonID = a.AdisyonID
    WHERE (@SadeceAktif = 0 OR m.AktifMi = 1)
      AND (@Bolum IS NULL OR @Bolum = N'' OR m.Bolum = @Bolum)
    ORDER BY m.Bolum, m.MasaNo;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_AyinCalisani
    @Yil INT = NULL,
    @Ay  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Yil IS NULL SET @Yil = YEAR(SYSDATETIME());
    IF @Ay  IS NULL SET @Ay  = MONTH(SYSDATETIME());

    IF @Yil < 2000 OR @Yil > 2100 OR @Ay IS NULL OR @Ay < 1 OR @Ay > 12
        THROW 52901, N'Geçersiz yıl veya ay.', 1;

    DECLARE @Baslangic DATETIME2(0) = DATEFROMPARTS(@Yil, @Ay, 1);
    DECLARE @Bitis     DATETIME2(0) = DATEADD(MONTH, 1, @Baslangic);

    ;WITH Performans AS
    (
        SELECT  g.GarsonID,
                g.AdSoyad,
                g.AktifMi,
                COUNT(s.SiparisID)                                                    AS SiparisSayisi,
                ISNULL(SUM(s.Adet), 0)                                                AS ToplamAdet,
                CAST(ISNULL(SUM(s.Adet * s.BirimFiyat), 0) AS DECIMAL(12,2))          AS Ciro
        FROM dbo.Garsonlar AS g
        LEFT JOIN dbo.Siparisler AS s
               ON s.GarsonID = g.GarsonID
              AND s.SiparisTarihi >= @Baslangic
              AND s.SiparisTarihi <  @Bitis
              AND s.Durum <> 'Iptal'
        GROUP BY g.GarsonID, g.AdSoyad, g.AktifMi
    )
    SELECT  ROW_NUMBER() OVER (ORDER BY SiparisSayisi DESC, ToplamAdet DESC, Ciro DESC, AdSoyad) AS Sira,
            GarsonID,
            AdSoyad,
            AktifMi,
            SiparisSayisi,
            ToplamAdet,
            Ciro,
            @Yil        AS Yil,
            @Ay         AS Ay,
            @Baslangic  AS Baslangic,
            @Bitis      AS Bitis
    FROM Performans
    ORDER BY Sira;
END
GO
PRINT '✔ sp_MasaHaritasi / sp_AyinCalisani hazır.';
GO
