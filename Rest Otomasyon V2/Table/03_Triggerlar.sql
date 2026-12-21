/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Table/03_Triggerlar.sql
  AMAÇ       : 3 tablo için INSERT / UPDATE / DELETE AFTER trigger'ları (3 × 3 = 9)
               + Musteriler için INSTEAD OF DELETE (soft delete) trigger'ı (1).
               Tüm işlemler IslemLoglari tablosuna denetim kaydı olarak yazılır.
  TABLOLAR   : Menuler, Adisyonlar, Siparisler  (+ Musteriler INSTEAD OF DELETE)
**************************************************************************************/

USE RestoranOtomasyon;
GO
SET NOCOUNT ON;
GO

/* ====================================================================================
   1) MENULER — INSERT / UPDATE / DELETE
   ==================================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_Menuler_Insert
ON dbo.Menuler
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted WHERE Fiyat <= 0 OR LEN(LTRIM(RTRIM(MenuAdi))) < 2)
    BEGIN
        THROW 51001, N'Menü fiyatı 0''dan büyük ve menü adı en az 2 karakter olmalıdır.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Menuler', 'INSERT', i.MenuID,
           CONCAT(N'Yeni menü eklendi: ', i.MenuAdi, N' | Fiyat: ', i.Fiyat,
                  N' | KategoriID: ', i.KategoriID)
    FROM inserted AS i;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Menuler_Update
ON dbo.Menuler
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Menuler', 'UPDATE', i.MenuID,
           CONCAT(N'Menü güncellendi: ', d.MenuAdi, N' -> ', i.MenuAdi,
                  N' | Fiyat: ', d.Fiyat, N' -> ', i.Fiyat,
                  N' | Aktif: ', d.AktifMi, N' -> ', i.AktifMi)
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.MenuID = i.MenuID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Menuler_Delete
ON dbo.Menuler
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Menuler', 'DELETE', d.MenuID,
           CONCAT(N'Menü silindi: ', d.MenuAdi, N' | Son fiyat: ', d.Fiyat)
    FROM deleted AS d;
END
GO

/* ====================================================================================
   2) ADISYONLAR — INSERT / UPDATE / DELETE
   ==================================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_Adisyonlar_Insert
ON dbo.Adisyonlar
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    /* Pasif masaya adisyon açılamaz */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN dbo.Masalar AS m ON m.MasaID = i.MasaID
               WHERE m.AktifMi = 0)
    BEGIN
        THROW 51010, N'Pasif (kullanım dışı) masaya adisyon açılamaz.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Adisyonlar', 'INSERT', i.AdisyonID,
           CONCAT(N'Adisyon açıldı: ', i.AdisyonNo, N' | MasaID: ', i.MasaID,
                  N' | İndirim: %', i.IndirimOrani)
    FROM inserted AS i;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Adisyonlar_Update
ON dbo.Adisyonlar
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    /* Kapanmış/iptal edilmiş adisyon yeniden açılamaz */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN deleted  AS d ON d.AdisyonID = i.AdisyonID
               WHERE d.Durum IN ('Kapali', 'Iptal') AND i.Durum = 'Acik')
    BEGIN
        THROW 51011, N'Kapanmış veya iptal edilmiş adisyon yeniden açılamaz.', 1;
    END

    /* Adisyon başka bir masaya taşınamaz */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN deleted  AS d ON d.AdisyonID = i.AdisyonID
               WHERE d.MasaID <> i.MasaID)
    BEGIN
        THROW 51012, N'Adisyon başka bir masaya taşınamaz; yeni adisyon açın.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Adisyonlar', 'UPDATE', i.AdisyonID,
           CONCAT(N'Adisyon güncellendi: ', i.AdisyonNo,
                  N' | Durum: ', d.Durum, N' -> ', i.Durum,
                  N' | İndirim: %', d.IndirimOrani, N' -> %', i.IndirimOrani)
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.AdisyonID = i.AdisyonID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Adisyonlar_Delete
ON dbo.Adisyonlar
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Adisyonlar', 'DELETE', d.AdisyonID,
           CONCAT(N'Adisyon silindi: ', d.AdisyonNo, N' | Durum: ', d.Durum)
    FROM deleted AS d;
END
GO

/* ====================================================================================
   3) SIPARISLER — INSERT / UPDATE / DELETE
   ==================================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_Siparisler_Insert
ON dbo.Siparisler
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    /* Kapalı veya iptal edilmiş adisyona sipariş eklenemez */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN dbo.Adisyonlar AS a ON a.AdisyonID = i.AdisyonID
               WHERE a.Durum <> 'Acik')
    BEGIN
        THROW 51020, N'Kapalı veya iptal edilmiş adisyona sipariş eklenemez.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Siparisler', 'INSERT', i.SiparisID,
           CONCAT(N'Sipariş eklendi: ', mn.MenuAdi, N' x ', i.Adet,
                  N' | Birim fiyat: ', i.BirimFiyat,
                  N' | Adisyon: ', a.AdisyonNo,
                  N' | Garson: ', ISNULL(g.AdSoyad, N'Belirtilmedi'))
    FROM inserted AS i
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID = i.MenuID
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = i.AdisyonID
    LEFT  JOIN dbo.Garsonlar  AS g  ON g.GarsonID = i.GarsonID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Siparisler_Update
ON dbo.Siparisler
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    /* Siparişin adisyonu (satış başlığı) değiştirilemez */
    IF EXISTS (SELECT 1
               FROM inserted AS i
               INNER JOIN deleted  AS d ON d.SiparisID = i.SiparisID
               WHERE d.AdisyonID <> i.AdisyonID)
    BEGIN
        THROW 51021, N'Sipariş başka bir adisyona taşınamaz.', 1;
    END

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Siparisler', 'UPDATE', i.SiparisID,
           CONCAT(N'Sipariş güncellendi: Adet ', d.Adet, N' -> ', i.Adet,
                  N' | Fiyat: ', d.BirimFiyat, N' -> ', i.BirimFiyat,
                  N' | Durum: ', d.Durum, N' -> ', i.Durum)
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.SiparisID = i.SiparisID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Siparisler_Delete
ON dbo.Siparisler
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Siparisler', 'DELETE', d.SiparisID,
           CONCAT(N'Sipariş silindi: MenuID ', d.MenuID, N' x ', d.Adet,
                  N' | AdisyonID: ', d.AdisyonID)
    FROM deleted AS d;
END
GO

/* ====================================================================================
   4) MUSTERILER — INSTEAD OF DELETE (Soft Delete)
   - Fiziksel silme yapılmaz; müşteri kaydı maskelenerek pasife alınır.
   - Böylece geçmiş adisyonlar (FK) bozulmaz, KVKK benzeri veri maskeleme sağlanır.
   ==================================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_Musteriler_InsteadOf_Delete
ON dbo.Musteriler
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    /* Silmeden önce kimin silindiğini logla */
    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama)
    SELECT N'Musteriler', 'DELETE', d.MusteriID,
           CONCAT(N'Müşteri soft-delete edildi: ', d.Ad, N' ', d.Soyad,
                  N' | Telefon: ', d.Telefon)
    FROM deleted AS d;

    /* Fiziksel DELETE yerine maskeleme + pasife alma */
    UPDATE m
       SET m.Ad       = N'Silinmis',
           m.Soyad    = N'Musteri',
           m.Telefon  = RIGHT('900000000000000' + CAST(m.MusteriID AS VARCHAR(10)), 15),
           m.Email    = NULL,
           m.Adres    = NULL,
           m.AktifMi  = 0,
           m.SilindiMi = 1
    FROM dbo.Musteriler AS m
    INNER JOIN deleted  AS d ON d.MusteriID = m.MusteriID
    WHERE m.SilindiMi = 0;
END
GO

PRINT '✔ 10 trigger oluşturuldu (9 AFTER + 1 INSTEAD OF DELETE).';
GO
