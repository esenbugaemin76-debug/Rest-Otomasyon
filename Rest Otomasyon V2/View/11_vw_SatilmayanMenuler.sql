/**************************************************************************************
  VIEW       : dbo.vw_SatilmayanMenuler
  AMAÇ       : Hiç (iptal olmayan) sipariş almamış menüleri listeler.
               (Özel sorgu 10'un view karşılığı)
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_SatilmayanMenuler
AS
SELECT  mn.MenuID,
        mn.MenuAdi,
        k.KategoriAdi,
        mn.Fiyat,
        mn.AktifMi
FROM dbo.Menuler AS mn
INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
WHERE NOT EXISTS (SELECT 1
                  FROM dbo.Siparisler AS s
                  WHERE s.MenuID = mn.MenuID AND s.Durum <> 'Iptal');
GO
