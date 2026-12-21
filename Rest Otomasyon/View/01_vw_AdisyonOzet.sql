/**************************************************************************************
  VIEW       : dbo.vw_AdisyonOzet
  AMAÇ       : Adisyon bazında ürün adedi, brüt tutar, indirim ve net tutarı hesaplar.
  NOT        : Toplam tutar tabloda SAKLANMAZ; 3N gereği burada siparişlerden türetilir.
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_AdisyonOzet
AS
WITH SiparisOzet AS
(
    SELECT  s.AdisyonID,
            COUNT(*)                    AS UrunCesidi,
            SUM(s.Adet)                 AS ToplamAdet,
            SUM(s.Adet * s.BirimFiyat)  AS BrutTutar
    FROM dbo.Siparisler AS s
    WHERE s.Durum <> 'Iptal'
    GROUP BY s.AdisyonID
)
SELECT  a.AdisyonID,
        a.AdisyonNo,
        a.MasaID,
        m.MasaNo,
        m.Bolum,
        a.MusteriID,
        CONCAT(mu.Ad, N' ', mu.Soyad)                                   AS MusteriAdSoyad,
        a.AcilisTarihi,
        a.KapanisTarihi,
        a.Durum,
        a.IndirimOrani,
        a.Aciklama,
        ISNULL(so.UrunCesidi, 0)                                        AS UrunCesidi,
        ISNULL(so.ToplamAdet, 0)                                        AS ToplamAdet,
        CAST(ISNULL(so.BrutTutar, 0) AS DECIMAL(12,2))                  AS BrutTutar,
        CAST(ISNULL(so.BrutTutar, 0) * a.IndirimOrani / 100.0
             AS DECIMAL(12,2))                                          AS IndirimTutari,
        CAST(ISNULL(so.BrutTutar, 0) * (1 - a.IndirimOrani / 100.0)
             AS DECIMAL(12,2))                                          AS NetTutar
FROM dbo.Adisyonlar AS a
INNER JOIN dbo.Masalar    AS m  ON m.MasaID   = a.MasaID
LEFT  JOIN dbo.Musteriler AS mu ON mu.MusteriID = a.MusteriID
LEFT  JOIN SiparisOzet    AS so ON so.AdisyonID = a.AdisyonID;
GO
