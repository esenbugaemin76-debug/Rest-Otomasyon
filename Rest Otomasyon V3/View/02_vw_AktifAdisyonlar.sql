/**************************************************************************************
  VIEW       : dbo.vw_AktifAdisyonlar
  AMAÇ       : Halen açık (Durum = 'Acik') adisyonları ve anlık tutarlarını listeler.
**************************************************************************************/
USE RestoranOtomasyon;
GO
CREATE OR ALTER VIEW dbo.vw_AktifAdisyonlar
AS
SELECT  AdisyonID,
        AdisyonNo,
        MasaNo,
        Bolum,
        MusteriID,
        MusteriAdSoyad,
        AcilisTarihi,
        DATEDIFF(MINUTE, AcilisTarihi, SYSDATETIME()) AS AcikKalmaSuresiDk,
        UrunCesidi,
        ToplamAdet,
        BrutTutar,
        IndirimTutari,
        NetTutar
FROM dbo.vw_AdisyonOzet
WHERE Durum = 'Acik';
GO
