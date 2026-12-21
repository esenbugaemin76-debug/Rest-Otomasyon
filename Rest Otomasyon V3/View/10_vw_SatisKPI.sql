/**************************************************************************************
  VIEW       : dbo.vw_SatisKPI
  AMAÇ       : Tek satırda genel işletme göstergeleri (adisyon, ürün, ciro, ortalama).
               (Özel sorgu 8'in view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_SatisKPI
AS
SELECT  COUNT(*)                                                AS ToplamAdisyon,
        SUM(CASE WHEN Durum = 'Acik'   THEN 1 ELSE 0 END)       AS AcikAdisyon,
        SUM(CASE WHEN Durum = 'Kapali' THEN 1 ELSE 0 END)       AS KapaliAdisyon,
        SUM(ToplamAdet)                                         AS ToplamUrun,
        CAST(SUM(BrutTutar) AS DECIMAL(12,2))                   AS ToplamBrutCiro,
        CAST(SUM(NetTutar)  AS DECIMAL(12,2))                   AS ToplamNetCiro,
        CAST(AVG(NetTutar)  AS DECIMAL(12,2))                   AS OrtalamaAdisyonTutari
FROM dbo.vw_AdisyonOzet
WHERE Durum <> 'Iptal';
GO
