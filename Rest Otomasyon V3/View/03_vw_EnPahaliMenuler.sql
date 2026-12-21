/**************************************************************************************
  VIEW       : dbo.vw_EnPahaliMenuler
  AMAÇ       : En pahalı 10 menüyü kategori, fiyat sırası ve en uygun tedarik fiyatıyla
               listeler. (Özel sorgu: "en pahalı ürün/menü")
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_EnPahaliMenuler
AS
SELECT  TOP (10)
        DENSE_RANK() OVER (ORDER BY mn.Fiyat DESC) AS FiyatSirasi,
        mn.MenuID,
        mn.MenuAdi,
        k.KategoriAdi,
        mn.Fiyat,
        mn.HazirlamaSuresiDk,
        mn.AktifMi,
        (SELECT MIN(tm.TedarikFiyati)
         FROM dbo.TedarikciMenuler AS tm
         WHERE tm.MenuID = mn.MenuID)                  AS EnUygunTedarikFiyati
FROM dbo.Menuler AS mn
INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
ORDER BY mn.Fiyat DESC, mn.MenuAdi;
GO
