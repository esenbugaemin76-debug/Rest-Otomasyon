/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Sorgular/01_Ozel_Sorgular.sql
  AMAÇ       : Ödev kapsamında istenen özel SELECT sorguları (12 adet).
               Sorguların büyük kısmı hazır VIEW'lar üzerinden, bir kısmı doğrudan
               tablolar üzerinden yazılmıştır; böylece hem view hem T-SQL yeteneği görülür.
  ÇALIŞTIRMA : SSMS'te tek tek veya toplu (F5) çalıştırılabilir.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET NOCOUNT ON;
GO

/* ====================================================================================
   SORGU 1 — EN PAHALI 10 MENÜ  (View: vw_EnPahaliMenuler)
   ==================================================================================== */
PRINT '--- SORGU 1: En pahalı 10 menü ---';
SELECT  FiyatSirasi, MenuID, MenuAdi, KategoriAdi, Fiyat,
        HazirlamaSuresiDk, EnUygunTedarikFiyati
FROM dbo.vw_EnPahaliMenuler
ORDER BY FiyatSirasi, MenuAdi;
GO

/* ====================================================================================
   SORGU 2 — EN ÇOK SİPARİŞ VEREN / EN ÇOK ÜRÜN ALAN MÜŞTERİ
             (View: vw_MusteriSiparisOzeti)
   ==================================================================================== */
PRINT '--- SORGU 2: En çok ürün alan müşteriler (Top 5) ---';
SELECT TOP (5)
        MusteriID, MusteriAdSoyad, Telefon, AdisyonSayisi, UrunAdedi,
        ToplamHarcama, SonZiyaretTarihi, UrunAdediSirasi, HarcamaSirasi
FROM dbo.vw_MusteriSiparisOzeti
WHERE UrunAdedi > 0
ORDER BY UrunAdedi DESC, ToplamHarcama DESC;
GO

/* ====================================================================================
   SORGU 3 — EN ÇOK SİPARİŞ ALAN MÜŞTERİLER (adisyon sayısına göre)
   ==================================================================================== */
PRINT '--- SORGU 3: En çok adisyon açtıran müşteriler (Top 5) ---';
SELECT TOP (5)
        MusteriID, MusteriAdSoyad, AdisyonSayisi, UrunAdedi, ToplamHarcama
FROM dbo.vw_MusteriSiparisOzeti
WHERE AdisyonSayisi > 0
ORDER BY AdisyonSayisi DESC, ToplamHarcama DESC;
GO

/* ====================================================================================
   SORGU 4 — EN ÇOK SATAN ÜRÜNLER / MENÜLER  (View: vw_MenuSatisPerformansi)
   ==================================================================================== */
PRINT '--- SORGU 4: En çok satan 10 menü ---';
SELECT TOP (10)
        SatisSirasi, MenuID, MenuAdi, KategoriAdi, ListeFiyati,
        SiparisSayisi, SatilanAdet, Ciro
FROM dbo.vw_MenuSatisPerformansi
WHERE SatilanAdet > 0
ORDER BY SatilanAdet DESC, Ciro DESC;
GO

/* ====================================================================================
   SORGU 5 — KATEGORİ BAZINDA SATIŞ / CİRO  (View: vw_KategoriSatisOzeti)
   ==================================================================================== */
PRINT '--- SORGU 5: Kategori bazında ciro ---';
SELECT  KategoriID, KategoriAdi, MenuSayisi, SiparisSayisi, SatilanAdet, Ciro
FROM dbo.vw_KategoriSatisOzeti
ORDER BY Ciro DESC, KategoriAdi;
GO

/* ====================================================================================
   SORGU 6 — SON 7 GÜNÜN GÜNLÜK SATIŞ RAPORU  (View: vw_GunlukSatisRaporu)
   ==================================================================================== */
PRINT '--- SORGU 6: Son 7 günün günlük satış raporu ---';
SELECT  Gun, AdisyonSayisi, UrunAdedi, BrutCiro, IndirimTutari, NetCiro, OrtalamaAdisyon
FROM dbo.vw_GunlukSatisRaporu
WHERE Gun >= CAST(DATEADD(DAY, -6, SYSDATETIME()) AS DATE)
ORDER BY Gun DESC;
GO

/* ====================================================================================
   SORGU 7 — AYLIK CİRO (doğrudan tablolar / view üzerinden)
              View karşılığı: dbo.vw_AylikSatisRaporu
   ==================================================================================== */
PRINT '--- SORGU 7: Aylık ciro özeti ---';
SELECT  FORMAT(AcilisTarihi, 'yyyy-MM')                         AS Ay,
        COUNT(*)                                                AS AdisyonSayisi,
        SUM(ToplamAdet)                                         AS UrunAdedi,
        CAST(SUM(BrutTutar)     AS DECIMAL(12,2))               AS BrutCiro,
        CAST(SUM(IndirimTutari) AS DECIMAL(12,2))               AS IndirimTutari,
        CAST(SUM(NetTutar)      AS DECIMAL(12,2))               AS NetCiro
FROM dbo.vw_AdisyonOzet
WHERE Durum <> 'Iptal'
GROUP BY FORMAT(AcilisTarihi, 'yyyy-MM')
ORDER BY Ay DESC;
GO

/* ====================================================================================
   SORGU 8 — GENEL KPI'LAR (ortalama adisyon, ciro, ürün adedi)
              View karşılığı: dbo.vw_SatisKPI
   ==================================================================================== */
PRINT '--- SORGU 8: Genel işletme KPI''ları ---';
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

/* ====================================================================================
   SORGU 9 — HER MENÜ İÇİN EN UYGUN TEDARİKÇİ
             (View: vw_TedarikciFiyatKarsilastirma)
   ==================================================================================== */
PRINT '--- SORGU 9: Menü başına en uygun tedarikçi ---';
SELECT  MenuAdi, KategoriAdi, FirmaAdi, TedarikFiyati, EnDusukTedarikFiyati,
        EnDusugeGoreFark, TedarikSuresiGun
FROM dbo.vw_TedarikciFiyatKarsilastirma
WHERE FiyatSirasi = 1
ORDER BY KategoriAdi, MenuAdi;
GO

/* ====================================================================================
   SORGU 10 — HİÇ SİPARİŞ ALMAMIŞ (SATILMAMIŞ) MENÜLER
               View karşılığı: dbo.vw_SatilmayanMenuler
   ==================================================================================== */
PRINT '--- SORGU 10: Hiç sipariş almamış menüler ---';
SELECT  mn.MenuID, mn.MenuAdi, k.KategoriAdi, mn.Fiyat, mn.AktifMi
FROM dbo.Menuler AS mn
INNER JOIN dbo.Kategoriler AS k ON k.KategoriID = mn.KategoriID
WHERE NOT EXISTS (SELECT 1 FROM dbo.Siparisler AS s
                  WHERE s.MenuID = mn.MenuID AND s.Durum <> 'Iptal')
ORDER BY k.KategoriAdi, mn.MenuAdi;
GO

/* ====================================================================================
   SORGU 11 — AÇIK ADİSYONLAR / MASA DOLULUK DURUMU
              (View: vw_AktifAdisyonlar)
   ==================================================================================== */
PRINT '--- SORGU 11: Açık adisyonlar ve anlık tutarlar ---';
SELECT  AdisyonID, AdisyonNo, MasaNo, Bolum, MusteriAdSoyad,
        AcikKalmaSuresiDk, UrunCesidi, ToplamAdet, BrutTutar, NetTutar
FROM dbo.vw_AktifAdisyonlar
ORDER BY AcikKalmaSuresiDk DESC;
GO

/* ====================================================================================
   SORGU 12 — İNDİRİM ANALİZİ + SON 30 GÜNÜN EN ÇOK HARCAYAN MÜŞTERİLERİ
               View karşılıkları: dbo.vw_IndirimAnalizi, dbo.vw_Son30GunMusteriHarcama
   ==================================================================================== */
PRINT '--- SORGU 12a: İndirim oranına göre adisyon analizi ---';
SELECT  IndirimOrani,
        COUNT(*)                                  AS AdisyonSayisi,
        CAST(SUM(BrutTutar)     AS DECIMAL(12,2)) AS BrutCiro,
        CAST(SUM(IndirimTutari) AS DECIMAL(12,2)) AS ToplamIndirim,
        CAST(SUM(NetTutar)      AS DECIMAL(12,2)) AS NetCiro
FROM dbo.vw_AdisyonOzet
WHERE Durum = 'Kapali'
GROUP BY IndirimOrani
ORDER BY IndirimOrani;

PRINT '--- SORGU 12b: Son 30 günün en çok harcayan 5 müşterisi ---';
SELECT TOP (5)
        mu.MusteriID,
        CONCAT(mu.Ad, N' ', mu.Soyad)                              AS Musteri,
        COUNT(DISTINCT a.AdisyonID)                                AS AdisyonSayisi,
        SUM(s.Adet)                                                AS UrunAdedi,
        CAST(SUM(s.Adet * s.BirimFiyat) AS DECIMAL(12,2))          AS Harcama
FROM dbo.Musteriler AS mu
INNER JOIN dbo.Adisyonlar AS a ON a.MusteriID = mu.MusteriID
INNER JOIN dbo.Siparisler AS s ON s.AdisyonID = a.AdisyonID
WHERE a.AcilisTarihi >= DATEADD(DAY, -30, SYSDATETIME())
  AND a.Durum <> 'Iptal'
  AND s.Durum <> 'Iptal'
GROUP BY mu.MusteriID, mu.Ad, mu.Soyad
ORDER BY Harcama DESC;
GO

PRINT '✔ 12 özel sorgu tamamlandı (tümünün view karşılığı View/ klasöründedir).';
GO
