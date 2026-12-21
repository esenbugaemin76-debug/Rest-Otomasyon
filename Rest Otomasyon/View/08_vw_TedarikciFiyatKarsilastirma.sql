/**************************************************************************************
  VIEW       : dbo.vw_TedarikciFiyatKarsilastirma
  AMAÇ       : Her menü için tedarikçi fiyatlarını, fiyat sırasını, en düşük fiyatı ve
               en uygun tedarikçiye göre farkı gösterir. (Tedarikçi fiyat analizi)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_TedarikciFiyatKarsilastirma
AS
SELECT  mn.MenuID,
        mn.MenuAdi,
        k.KategoriAdi,
        t.TedarikciID,
        t.FirmaAdi,
        tm.TedarikFiyati,
        tm.TedarikSuresiGun,
        RANK() OVER (PARTITION BY mn.MenuID
                     ORDER BY tm.TedarikFiyati ASC, tm.TedarikSuresiGun ASC) AS FiyatSirasi,
        MIN(tm.TedarikFiyati) OVER (PARTITION BY mn.MenuID)                 AS EnDusukTedarikFiyati,
        CAST(tm.TedarikFiyati
             - MIN(tm.TedarikFiyati) OVER (PARTITION BY mn.MenuID)
             AS DECIMAL(10,2))                                              AS EnDusugeGoreFark
FROM dbo.TedarikciMenuler AS tm
INNER JOIN dbo.Menuler      AS mn ON mn.MenuID      = tm.MenuID
INNER JOIN dbo.Kategoriler  AS k  ON k.KategoriID   = mn.KategoriID
INNER JOIN dbo.Tedarikciler AS t  ON t.TedarikciID  = tm.TedarikciID;
GO
