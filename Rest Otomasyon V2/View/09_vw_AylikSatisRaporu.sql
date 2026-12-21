/**************************************************************************************
  VIEW       : dbo.vw_AylikSatisRaporu
  AMAÇ       : Ay bazında adisyon, ürün adedi, brüt/indirim/net ciro.
               (Özel sorgu 7'nin view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_AylikSatisRaporu
AS
SELECT  FORMAT(AcilisTarihi, 'yyyy-MM')                         AS Ay,
        COUNT(*)                                                AS AdisyonSayisi,
        SUM(ToplamAdet)                                         AS UrunAdedi,
        CAST(SUM(BrutTutar)     AS DECIMAL(12,2))               AS BrutCiro,
        CAST(SUM(IndirimTutari) AS DECIMAL(12,2))               AS IndirimTutari,
        CAST(SUM(NetTutar)      AS DECIMAL(12,2))               AS NetCiro
FROM dbo.vw_AdisyonOzet
WHERE Durum <> 'Iptal'
GROUP BY FORMAT(AcilisTarihi, 'yyyy-MM');
GO
