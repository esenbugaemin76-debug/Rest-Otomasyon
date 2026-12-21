/**************************************************************************************
  VIEW       : dbo.vw_KategoriSatisOzeti
  AMAÇ       : Kategori bazında menü sayısı, satılan adet ve ciro.
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_KategoriSatisOzeti
AS
SELECT  k.KategoriID,
        k.KategoriAdi,
        COUNT(DISTINCT mn.MenuID)                                      AS MenuSayisi,
        COUNT(s.SiparisID)                                             AS SiparisSayisi,
        ISNULL(SUM(s.Adet), 0)                                         AS SatilanAdet,
        CAST(ISNULL(SUM(s.Adet * s.BirimFiyat), 0) AS DECIMAL(12,2))   AS Ciro
FROM dbo.Kategoriler AS k
LEFT JOIN dbo.Menuler AS mn ON mn.KategoriID = k.KategoriID
LEFT JOIN dbo.Siparisler AS s
       ON s.MenuID = mn.MenuID
      AND s.Durum <> 'Iptal'
GROUP BY k.KategoriID, k.KategoriAdi;
GO
