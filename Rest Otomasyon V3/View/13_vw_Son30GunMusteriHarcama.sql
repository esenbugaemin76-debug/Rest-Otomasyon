/**************************************************************************************
  VIEW       : dbo.vw_Son30GunMusteriHarcama
  AMAÇ       : Son 30 gün içinde harcama yapan müşteriler, adisyon/ürün adedi, harcama
               ve harcama sırası. (Özel sorgu 12b'nin view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_Son30GunMusteriHarcama
AS
SELECT  mu.MusteriID,
        CONCAT(mu.Ad, N' ', mu.Soyad)                                  AS Musteri,
        COUNT(DISTINCT a.AdisyonID)                                    AS AdisyonSayisi,
        SUM(s.Adet)                                                    AS UrunAdedi,
        CAST(SUM(s.Adet * s.BirimFiyat) AS DECIMAL(12,2))              AS Harcama,
        DENSE_RANK() OVER (ORDER BY SUM(s.Adet * s.BirimFiyat) DESC)   AS HarcamaSirasi
FROM dbo.Musteriler AS mu
INNER JOIN dbo.Adisyonlar AS a
        ON a.MusteriID = mu.MusteriID
       AND a.AcilisTarihi >= DATEADD(DAY, -30, SYSDATETIME())
       AND a.Durum <> 'Iptal'
INNER JOIN dbo.Siparisler AS s
        ON s.AdisyonID = a.AdisyonID
       AND s.Durum <> 'Iptal'
GROUP BY mu.MusteriID, mu.Ad, mu.Soyad;
GO
