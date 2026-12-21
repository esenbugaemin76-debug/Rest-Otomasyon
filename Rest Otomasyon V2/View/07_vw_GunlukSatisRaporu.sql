/**************************************************************************************
  VIEW       : dbo.vw_GunlukSatisRaporu
  AMAÇ       : Gün bazında adisyon sayısı, ürün adedi, brüt ciro, indirim ve net ciro.
  NOT        : Adisyon toplamları vw_AdisyonOzet üzerinden gelir (tek doğruluk kaynağı).
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_GunlukSatisRaporu
AS
SELECT  CAST(AcilisTarihi AS DATE)                                     AS Gun,
        COUNT(*)                                                       AS AdisyonSayisi,
        SUM(ToplamAdet)                                                AS UrunAdedi,
        CAST(SUM(BrutTutar)    AS DECIMAL(12,2))                       AS BrutCiro,
        CAST(SUM(IndirimTutari) AS DECIMAL(12,2))                      AS IndirimTutari,
        CAST(SUM(NetTutar)     AS DECIMAL(12,2))                       AS NetCiro,
        CAST(AVG(NetTutar)     AS DECIMAL(12,2))                       AS OrtalamaAdisyon
FROM dbo.vw_AdisyonOzet
WHERE Durum <> 'Iptal'
GROUP BY CAST(AcilisTarihi AS DATE);
GO
