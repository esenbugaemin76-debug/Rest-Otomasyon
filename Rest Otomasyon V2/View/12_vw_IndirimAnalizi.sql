/**************************************************************************************
  VIEW       : dbo.vw_IndirimAnalizi
  AMAÇ       : İndirim oranına göre kapanmış adisyon sayısı ve ciro analizi.
               (Özel sorgu 12a'nın view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_IndirimAnalizi
AS
SELECT  IndirimOrani,
        COUNT(*)                                  AS AdisyonSayisi,
        CAST(SUM(BrutTutar)     AS DECIMAL(12,2)) AS BrutCiro,
        CAST(SUM(IndirimTutari) AS DECIMAL(12,2)) AS ToplamIndirim,
        CAST(SUM(NetTutar)      AS DECIMAL(12,2)) AS NetCiro
FROM dbo.vw_AdisyonOzet
WHERE Durum = 'Kapali'
GROUP BY IndirimOrani;
GO
