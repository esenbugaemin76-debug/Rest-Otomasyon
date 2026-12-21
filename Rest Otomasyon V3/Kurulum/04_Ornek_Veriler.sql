/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Kurulum/04_Ornek_Veriler.sql
  AMAÇ       : Sunum ve test için gerçekçi örnek veri yüklemek.
  SIRALAMA   : Tablolar + trigger'lar + view'lar + SP'ler kurulduktan sonra çalıştırın.
  NOT        : Veri zaten yüklüyse (Adisyonlar doluysa) script hiçbir şey yapmaz.
               Adisyonlar önce AÇIK olarak eklenir, siparişler girilir, sonra durumları
               güncellenir; böylece "kapalı adisyona sipariş" trigger'ına takılmayız.
**************************************************************************************/
USE RestoranOtomasyon;
GO
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

IF EXISTS (SELECT 1 FROM dbo.Adisyonlar)
BEGIN
    PRINT 'ℹ Mevcut örnek veriler temizleniyor (yeniden yükleme)...';

    DELETE FROM dbo.IslemLoglari;
    DELETE FROM dbo.TedarikciMenuler;
    DELETE FROM dbo.Siparisler;
    DELETE FROM dbo.Adisyonlar;
    DELETE FROM dbo.Masalar;
    DELETE FROM dbo.Musteriler;
    DELETE FROM dbo.Tedarikciler;
    DELETE FROM dbo.Menuler;
    DELETE FROM dbo.Kategoriler;
    DELETE FROM dbo.Garsonlar;

    DBCC CHECKIDENT ('dbo.Kategoriler',      RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Menuler',          RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Musteriler',       RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Tedarikciler',     RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Masalar',          RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Garsonlar',        RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Adisyonlar',       RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.Siparisler',       RESEED, 0) WITH NO_INFOMSGS;
    DBCC CHECKIDENT ('dbo.IslemLoglari',     RESEED, 0) WITH NO_INFOMSGS;
END
GO

/* ------------------------------------------------------------------------------------
   1) KATEGORİLER
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Kategoriler (KategoriAdi, Aciklama)
VALUES (N'Çorbalar',      N'Sıcak başlangıç çorbaları'),
       (N'Ana Yemekler',  N'Izgara ve güveç çeşitleri'),
       (N'Pizzalar',      N'Taş fırın pizzaları'),
       (N'Salatalar',     N'Taze mevsim salataları'),
       (N'Tatlılar',      N'Ev yapımı tatlılar'),
       (N'İçecekler',     N'Sıcak ve soğuk içecekler');
GO

/* ------------------------------------------------------------------------------------
   2) MENULER
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Menuler (KategoriID, MenuAdi, Aciklama, Fiyat, HazirlamaSuresiDk)
SELECT k.KategoriID, v.MenuAdi, v.Aciklama, v.Fiyat, v.Sure
FROM (VALUES
        (N'Çorbalar',     N'Mercimek Çorbası',  N'Kırmızı mercimek, tereyağı',        65.00, 10),
        (N'Çorbalar',     N'Ezogelin Çorbası',  N'Bulgur ve nane ile',                70.00, 12),
        (N'Çorbalar',     N'Tavuk Suyu Çorbası',N'Ev yapımı tavuk suyu',              75.00, 12),
        (N'Ana Yemekler', N'Izgara Köfte',      N'Dana kıyma, püre ile',             210.00, 25),
        (N'Ana Yemekler', N'Tavuk Şiş',         N'Marine tavuk, pilav ile',          195.00, 25),
        (N'Ana Yemekler', N'Etli Güveç',        N'Kuzu eti, sebze güveç',            230.00, 35),
        (N'Ana Yemekler', N'Karnıyarık',        N'Patlıcan, kıyma, pilav',           180.00, 30),
        (N'Pizzalar',     N'Margarita Pizza',   N'Domates, mozzarella, fesleğen',    160.00, 18),
        (N'Pizzalar',     N'Sucuklu Pizza',     N'Sucuk, kaşar, biber',              190.00, 18),
        (N'Pizzalar',     N'Karışık Pizza',     N'Sucuk, sosis, mantar, zeytin',     220.00, 20),
        (N'Salatalar',    N'Sezar Salata',      N'Marul, tavuk, parmesan',           145.00, 12),
        (N'Salatalar',    N'Çoban Salata',      N'Domates, salatalık, soğan',         95.00, 10),
        (N'Tatlılar',     N'Sütlaç',            N'Fırın sütlaç',                      85.00,  8),
        (N'Tatlılar',     N'Baklava',           N'Antep fıstıklı',                   120.00,  5),
        (N'Tatlılar',     N'Cheesecake',        N'Frambuazlı cheesecake',            110.00,  8),
        (N'İçecekler',    N'Ayran',             N'Ev yapımı ayran',                   25.00,  2),
        (N'İçecekler',    N'Limonata',          N'Taze limonata',                     45.00,  3),
        (N'İçecekler',    N'Türk Kahvesi',      N'Geleneksel Türk kahvesi',           55.00,  6),
        (N'İçecekler',    N'Çay',               N'Demli çay',                         20.00,  3)
     ) AS v (KategoriAdi, MenuAdi, Aciklama, Fiyat, Sure)
INNER JOIN dbo.Kategoriler AS k ON k.KategoriAdi = v.KategoriAdi;
GO

/* ------------------------------------------------------------------------------------
   3) MUSTERILER
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Musteriler (Ad, Soyad, Telefon, Email, Adres)
VALUES (N'Ahmet',  N'Yılmaz',  '05321112233', N'ahmet.yilmaz@example.com',  N'Kadıköy, İstanbul'),
       (N'Ayşe',   N'Demir',   '05322223344', N'ayse.demir@example.com',    N'Beşiktaş, İstanbul'),
       (N'Emre',   N'Kaya',    '05333334455', N'emre.kaya@example.com',     N'Şişli, İstanbul'),
       (N'Zeynep', N'Çelik',   '05344445566', N'zeynep.celik@example.com',  N'Üsküdar, İstanbul'),
       (N'Murat',  N'Aydın',   '05355556677', N'murat.aydin@example.com',   N'Bakırköy, İstanbul'),
       (N'Elif',   N'Şahin',   '05366667788', N'elif.sahin@example.com',    N'Maltepe, İstanbul'),
       (N'Can',    N'Öztürk',  '05377778899', N'can.ozturk@example.com',    N'Ataşehir, İstanbul'),
       (N'Deniz',  N'Arslan',  '05388889900', N'deniz.arslan@example.com',  N'Bostancı, İstanbul');
GO

/* ------------------------------------------------------------------------------------
   4) TEDARIKCILER
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Tedarikciler (FirmaAdi, YetkiliKisi, Telefon, Email, Adres, VergiNo)
VALUES (N'Anadolu Gıda',      N'Mehmet Aksoy',  '02161112233', N'siparis@anadolugida.com',  N'Kartal, İstanbul',  '1234567890'),
       (N'Ege Taze Sebze',    N'Fatma Yıldız',  '02324445566', N'satis@egetaze.com',        N'Bornova, İzmir',    '2345678901'),
       (N'Marmara Et',        N'Hasan Kılıç',   '02247778899', N'siparis@marmaraet.com',    N'Gemlik, Bursa',     '3456789012'),
       (N'Batı İçecek',       N'Selin Acar',    '02129990011', N'bayi@batiicecek.com',      N'Bağcılar, İstanbul','4567890123'),
       (N'Tatlı Dünyası',     N'Gülşen Erdem',  '02125556677', N'satis@tatlidunyasi.com',   N'Şişli, İstanbul',   '5678901234');
GO

/* ------------------------------------------------------------------------------------
   5) MASALAR
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Masalar (MasaNo, Kapasite, Bolum)
VALUES ('A1', 4, N'Salon'), ('A2', 4, N'Salon'), ('A3', 2, N'Salon'), ('A4', 6, N'Salon'),
       ('A5', 4, N'Salon'),
       ('B1', 4, N'Bahçe'), ('B2', 6, N'Bahçe'), ('B3', 2, N'Bahçe'), ('B4', 4, N'Bahçe'),
       ('T1', 4, N'Teras'), ('T2', 4, N'Teras'), ('T3', 8, N'Teras'), ('T4', 4, N'Teras');
GO

/* ---- Örnek rezervasyonlar (masa kartında sarı "REZERVE" durumu görünsün diye) ------ */
UPDATE dbo.Masalar
   SET RezerveMi   = 1,
       RezerveSaat = DATEADD(HOUR, 2, CAST(SYSDATETIME() AS DATETIME2(0))),
       RezerveNot  = N'Yılmaz Ailesi'
 WHERE MasaNo = 'B2';

UPDATE dbo.Masalar
   SET RezerveMi   = 1,
       RezerveSaat = DATEADD(HOUR, 3, CAST(SYSDATETIME() AS DATETIME2(0))),
       RezerveNot  = N'Kerem Bey (6 kişi)'
 WHERE MasaNo = 'T2';
GO

/* ------------------------------------------------------------------------------------
   5b) GARSONLAR (Personel)
   - Siparişi alan garson Siparisler.GarsonID ile kaydedilir.
   - "Ayın çalışanı" = seçili ayda en çok sipariş satırı alan garson (sp_AyinCalisani).
   - Tüm personelin başlangıç giriş şifresi: 1234 (SHA-256 özeti olarak saklanır).
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Garsonlar (AdSoyad, SifreHash)
VALUES (N'Ayşe Demir',   HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), N'1234'))),
       (N'Mehmet Kaya',  HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), N'1234'))),
       (N'Zeynep Çelik', HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), N'1234'))),
       (N'Emre Şahin',   HASHBYTES('SHA2_256', CONVERT(VARBINARY(256), N'1234')));
GO

/* ------------------------------------------------------------------------------------
   6) ADISYONLAR
   - Hepsi önce 'Acik' eklenir (trigger + sipariş kolaylığı), sonra durum güncellenir.
   - IDENTITY_INSERT ile sabit ID / AdisyonNo verilir; sonra sequence ileri alınır.
   - Kapanmış adisyonlar: GunOnce gün önce, Saat:xx'te açılmış ve SureDk sonra kapanmıştır.
   - Açık adisyonlar (9, 10, 11): kurulum anından DakikaOnce dakika önce açılmıştır; böylece
     gün içinde hangi saatte kurulursa kurulsun "Açılış" geçmişte kalır ve hesap kapatma
     (KapanisTarihi >= AcilisTarihi) check kısıtına takılmaz.
   ------------------------------------------------------------------------------------ */
SET IDENTITY_INSERT dbo.Adisyonlar ON;

INSERT INTO dbo.Adisyonlar
    (AdisyonID, AdisyonNo, MusteriID, MasaID, AcilisTarihi, KapanisTarihi, Durum, IndirimOrani, Aciklama)
SELECT  v.AdisyonID, v.AdisyonNo, mu.MusteriID, m.MasaID, x.Acilis,
        NULL, 'Acik', v.IndirimOrani, v.Aciklama
FROM (VALUES
        ( 1, 'AD-01001', '05321112233', 'A1', 6, 13,  95,  10, N'Öğle servisi',        0),
        ( 2, 'AD-01002', '05322223344', 'A2', 6, 19, 110,   0, N'Akşam yemeği',        0),
        ( 3, 'AD-01003', '05333334455', 'B1', 5, 12,  70,   5, N'İş yemeği',           0),
        ( 4, 'AD-01004', '05344445566', 'A3', 4, 18, 120,   0, N'Aile yemeği',         0),
        ( 5, 'AD-01005', '05355556677', 'T1', 3, 20,  85,   0, NULL,                   0),
        ( 6, 'AD-01006', '05366667788', 'A4', 2, 13,  60,   0, N'Müşteri iptal etti',  0),
        ( 7, 'AD-01007', '05377778899', 'B2', 2, 19, 100,  15, N'Doğum günü',          0),
        ( 8, 'AD-01008', '05388889900', 'T2', 1, 12,  75,   0, NULL,                   0),
        ( 9, 'AD-01009', '05321112233', 'A5', 0, 11,   0,   0, N'Öğle servisi (açık)', 165),
        (10, 'AD-01010', NULL,          'T3', 0, 12,   0,   0, N'Rezervasyon (açık)',   90),
        (11, 'AD-01011', '05333334455', 'B4', 0, 12,   0,   0, N'İş yemeği (açık)',     60),
        (12, 'AD-01012', '05322223344', 'T4', 1, 20,  90,  10, N'Akşam yemeği',        0)
     ) AS v (AdisyonID, AdisyonNo, Telefon, MasaNo, GunOnce, Saat, SureDk, IndirimOrani, Aciklama, DakikaOnce)
LEFT JOIN dbo.Musteriler AS mu ON mu.Telefon = v.Telefon
INNER JOIN dbo.Masalar   AS m  ON m.MasaNo   = v.MasaNo
CROSS APPLY (SELECT CASE WHEN v.DakikaOnce > 0
                         THEN DATEADD(MINUTE, -v.DakikaOnce, CAST(SYSDATETIME() AS DATETIME2(0)))
                         ELSE DATEADD(HOUR, v.Saat,
                              DATEADD(DAY, -v.GunOnce,
                              CAST(CAST(SYSDATETIME() AS DATE) AS DATETIME2(0))))
                    END AS Acilis) AS x;

SET IDENTITY_INSERT dbo.Adisyonlar OFF;
GO

/* ---- Siparişler (adisyonlar henüz AÇIK iken eklenir) ------------------------------
   Garson ataması adisyon bazındadır: her adisyonu tek garson almıştır.
   (Ayşe 5 adisyon / 18 kalem, Mehmet 3 / 8, Zeynep 3 / 8, Emre 1 / 2)
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.Siparisler (AdisyonID, MenuID, Adet, BirimFiyat, Durum, SiparisTarihi, Notlar, GarsonID)
SELECT v.AdisyonID, mn.MenuID, v.Adet, mn.Fiyat, v.Durum,
       DATEADD(MINUTE, v.Dakika, a.AcilisTarihi), v.Notlar, g.GarsonID
FROM (VALUES
        ( 1, N'Mercimek Çorbası',   2, 10, 'ServisEdildi',  NULL),
        ( 1, N'Izgara Köfte',       2, 25, 'ServisEdildi',  NULL),
        ( 1, N'Ayran',              2, 30, 'ServisEdildi',  NULL),
        ( 2, N'Sezar Salata',       1, 10, 'ServisEdildi',  NULL),
        ( 2, N'Karışık Pizza',      2, 20, 'ServisEdildi',  N'İnce hamur'),
        ( 2, N'Limonata',           2, 25, 'ServisEdildi',  NULL),
        ( 2, N'Baklava',            1, 60, 'ServisEdildi',  NULL),
        ( 3, N'Tavuk Şiş',          3, 15, 'ServisEdildi',  NULL),
        ( 3, N'Ayran',              3, 20, 'ServisEdildi',  NULL),
        ( 4, N'Etli Güveç',         2, 20, 'ServisEdildi',  NULL),
        ( 4, N'Çoban Salata',       2, 22, 'ServisEdildi',  NULL),
        ( 4, N'Sütlaç',             2, 70, 'ServisEdildi',  NULL),
        ( 5, N'Karnıyarık',         1, 18, 'ServisEdildi',  NULL),
        ( 5, N'Baklava',            1, 45, 'ServisEdildi',  NULL),
        ( 5, N'Türk Kahvesi',       2, 50, 'ServisEdildi',  NULL),
        ( 6, N'Margarita Pizza',    1, 15, 'Iptal',         N'Müşteri vazgeçti'),
        ( 6, N'Ayran',              1, 16, 'Iptal',         NULL),
        ( 7, N'Karışık Pizza',      3, 18, 'ServisEdildi',  NULL),
        ( 7, N'Sezar Salata',       2, 20, 'ServisEdildi',  NULL),
        ( 7, N'Cheesecake',         3, 65, 'ServisEdildi',  N'Mumlu servis'),
        ( 7, N'Limonata',           4, 70, 'ServisEdildi',  NULL),
        ( 8, N'Ezogelin Çorbası',   2, 10, 'ServisEdildi',  NULL),
        ( 8, N'Tavuk Şiş',          2, 20, 'ServisEdildi',  NULL),
        ( 8, N'Çay',                2, 25, 'ServisEdildi',  NULL),
        ( 9, N'Mercimek Çorbası',   1,  5, 'ServisEdildi',  NULL),
        ( 9, N'Izgara Köfte',       1, 15, 'Hazirlaniyor',  NULL),
        ( 9, N'Ayran',              1, 16, 'Hazirlaniyor',  NULL),
        (10, N'Sucuklu Pizza',      2, 10, 'Hazirlaniyor',  N'Az acılı'),
        (10, N'Çoban Salata',       1, 12, 'Hazirlaniyor',  NULL),
        (10, N'Limonata',           2, 15, 'Hazirlaniyor',  NULL),
        (11, N'Tavuk Şiş',          2, 12, 'Hazirlaniyor',  NULL),
        (11, N'Sezar Salata',       1, 14, 'Hazirlaniyor',  NULL),
        (12, N'Ezogelin Çorbası',   2, 10, 'ServisEdildi',  NULL),
        (12, N'Etli Güveç',         2, 25, 'ServisEdildi',  NULL),
        (12, N'Cheesecake',         1, 70, 'ServisEdildi',  NULL),
        (12, N'Çay',                4, 75, 'ServisEdildi',  NULL)
     ) AS v (AdisyonID, MenuAdi, Adet, Dakika, Durum, Notlar)
INNER JOIN dbo.Menuler    AS mn ON mn.MenuAdi  = v.MenuAdi
INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = v.AdisyonID
INNER JOIN dbo.Garsonlar  AS g  ON g.AdSoyad   = CASE
                                       WHEN v.AdisyonID IN (1, 2, 7, 8, 12) THEN N'Ayşe Demir'
                                       WHEN v.AdisyonID IN (3, 4, 9)        THEN N'Mehmet Kaya'
                                       WHEN v.AdisyonID IN (5, 6, 10)       THEN N'Zeynep Çelik'
                                       ELSE N'Emre Şahin'
                                   END;
GO

/* ---- Adisyonların nihai durumları (Açık olanlar açık kalır) ------------------------ */
UPDATE a
   SET a.Durum = v.Durum,
       a.KapanisTarihi = CASE WHEN v.Durum = 'Acik' THEN NULL
                              ELSE DATEADD(MINUTE, v.SureDk, a.AcilisTarihi) END
FROM dbo.Adisyonlar AS a
INNER JOIN (VALUES
        ( 1, 'Kapali',  95),
        ( 2, 'Kapali', 110),
        ( 3, 'Kapali',  70),
        ( 4, 'Kapali', 120),
        ( 5, 'Kapali',  85),
        ( 6, 'Iptal',   60),
        ( 7, 'Kapali', 100),
        ( 8, 'Kapali',  75),
        ( 9, 'Acik',     0),
        (10, 'Acik',     0),
        (11, 'Acik',     0),
        (12, 'Kapali',  90)
     ) AS v (AdisyonID, Durum, SureDk) ON v.AdisyonID = a.AdisyonID;
GO

/* Sequence / identity ileri alınır */
DBCC CHECKIDENT ('dbo.Adisyonlar', RESEED, 12) WITH NO_INFOMSGS;
ALTER SEQUENCE dbo.SQ_AdisyonNo RESTART WITH 1013;
GO

/* ------------------------------------------------------------------------------------
   7) TEDARIKCI–MENU FİYAT LİSTESİ (N:N)
   ------------------------------------------------------------------------------------ */
INSERT INTO dbo.TedarikciMenuler (TedarikciID, MenuID, TedarikFiyati, TedarikSuresiGun)
SELECT t.TedarikciID, mn.MenuID, v.TedarikFiyati, v.SureGun
FROM (VALUES
        (N'Anadolu Gıda',   N'Mercimek Çorbası',   32.00, 1),
        (N'Anadolu Gıda',   N'Ezogelin Çorbası',   36.00, 1),
        (N'Anadolu Gıda',   N'Izgara Köfte',      135.00, 1),
        (N'Ege Taze Sebze', N'Çoban Salata',       42.00, 1),
        (N'Ege Taze Sebze', N'Sezar Salata',       70.00, 1),
        (N'Ege Taze Sebze', N'Karnıyarık',         95.00, 1),
        (N'Marmara Et',     N'Izgara Köfte',      140.00, 2),
        (N'Marmara Et',     N'Etli Güveç',        150.00, 2),
        (N'Marmara Et',     N'Tavuk Şiş',         120.00, 2),
        (N'Batı İçecek',    N'Ayran',              12.00, 1),
        (N'Batı İçecek',    N'Limonata',           22.00, 1),
        (N'Batı İçecek',    N'Çay',                 8.00, 1),
        (N'Tatlı Dünyası',  N'Baklava',            65.00, 2),
        (N'Tatlı Dünyası',  N'Sütlaç',             40.00, 1),
        (N'Tatlı Dünyası',  N'Cheesecake',         58.00, 2),
        (N'Anadolu Gıda',   N'Margarita Pizza',    88.00, 1),
        (N'Anadolu Gıda',   N'Sucuklu Pizza',     105.00, 1)
     ) AS v (FirmaAdi, MenuAdi, TedarikFiyati, SureGun)
INNER JOIN dbo.Tedarikciler AS t  ON t.FirmaAdi = v.FirmaAdi
INNER JOIN dbo.Menuler      AS mn ON mn.MenuAdi = v.MenuAdi;
GO

/* Seed sırasında oluşan trigger loglarını temizle → sunumda temiz audit başlangıcı */
DELETE FROM dbo.IslemLoglari;
DBCC CHECKIDENT ('dbo.IslemLoglari', RESEED, 0) WITH NO_INFOMSGS;
GO

PRINT '✔ Örnek veriler yüklendi (6 kategori, 19 menü, 8 müşteri, 5 tedarikçi, 13 masa, 4 garson, 12 adisyon, 36 sipariş, 17 tedarik bağlantısı).';
GO
