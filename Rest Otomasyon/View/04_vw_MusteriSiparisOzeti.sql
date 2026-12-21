/**************************************************************************************
  VIEW       : dbo.vw_MusteriSiparisOzeti
  AMAÇ       : Müşteri bazında adisyon sayısı, ürün adedi, toplam harcama ve
               "en çok sipariş/ürün alan müşteri" sıralamalarını üretir.
  NOT        : İptal adisyon ve iptal siparişler hesaba katılmaz.
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_MusteriSiparisOzeti
AS
SELECT  mu.MusteriID,
        CONCAT(mu.Ad, N' ', mu.Soyad)                                  AS MusteriAdSoyad,
        mu.Telefon,
        mu.Email,
        COUNT(DISTINCT a.AdisyonID)                                    AS AdisyonSayisi,
        ISNULL(SUM(s.Adet), 0)                                         AS UrunAdedi,
        CAST(ISNULL(SUM(s.Adet * s.BirimFiyat), 0) AS DECIMAL(12,2))   AS ToplamHarcama,
        MAX(a.AcilisTarihi)                                            AS SonZiyaretTarihi,
        DENSE_RANK() OVER (ORDER BY ISNULL(SUM(s.Adet), 0) DESC)       AS UrunAdediSirasi,
        DENSE_RANK() OVER (ORDER BY ISNULL(SUM(s.Adet * s.BirimFiyat), 0) DESC) AS HarcamaSirasi
FROM dbo.Musteriler AS mu
LEFT JOIN dbo.Adisyonlar AS a
       ON a.MusteriID = mu.MusteriID
      AND a.Durum <> 'Iptal'
LEFT JOIN dbo.Siparisler AS s
       ON s.AdisyonID = a.AdisyonID
      AND s.Durum <> 'Iptal'
WHERE mu.SilindiMi = 0
GROUP BY mu.MusteriID, mu.Ad, mu.Soyad, mu.Telefon, mu.Email;
GO
