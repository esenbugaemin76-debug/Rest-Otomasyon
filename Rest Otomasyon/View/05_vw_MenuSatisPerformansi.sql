/**************************************************************************************
  VIEW       : dbo.vw_MenuSatisPerformansi
  AMAÇ       : Menü bazında sipariş sayısı, satılan adet, ciro ve satış sırası.
               (Özel sorgu: "en çok satan ürün/menü")
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_MenuSatisPerformansi
AS
SELECT  mn.MenuID,
        mn.MenuAdi,
        k.KategoriAdi,
        mn.Fiyat                                                       AS ListeFiyati,
        COUNT(s.SiparisID)                                             AS SiparisSayisi,
        ISNULL(SUM(s.Adet), 0)                                         AS SatilanAdet,
        CAST(ISNULL(SUM(s.Adet * s.BirimFiyat), 0) AS DECIMAL(12,2))   AS Ciro,
        DENSE_RANK() OVER (ORDER BY ISNULL(SUM(s.Adet), 0) DESC)       AS SatisSirasi
FROM dbo.Menuler AS mn
INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
LEFT JOIN dbo.Siparisler AS s
       ON s.MenuID = mn.MenuID
      AND s.Durum <> 'Iptal'
GROUP BY mn.MenuID, mn.MenuAdi, k.KategoriAdi, mn.Fiyat;
GO
