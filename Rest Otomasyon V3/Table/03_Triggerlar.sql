/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Table/03_Triggerlar.sql
  AMAÇ       : 3 tablo için INSERT / UPDATE / DELETE AFTER trigger'ları (3 × 3 = 9)
               + Musteriler için INSTEAD OF DELETE (soft delete) trigger'ı (1).
               Tüm işlemler IslemLoglari tablosuna denetim kaydı olarak yazılır.
  KULLANICI  : fn_AktifKullanici() → uygulama oturumundaki kullanıcı adı
               (SESSION_CONTEXT(N'Kullanici')); yoksa SQL Server oturum açma adı.
               Böylece işlem günlüğünde "işlemi kim yaptı?" sorusu net cevaplanır.
  TABLOLAR   : Menuler, Adisyonlar, Siparisler  (+ Musteriler INSTEAD OF DELETE)
**************************************************************************************/

USE RestoranOtomasyon;
GO
SET NOCOUNT ON;
GO

/* ====================================================================================
   0) AKTİF KULLANICI FONKSİYONU
   - Uygulama her bağlantıda sp_set_session_context ile giriş yapan kullanıcının
     adını (ör. 'Ayşe Demir' veya 'Patron') SESSION_CONTEXT'e yazar.
   - Trigger'lar ve log SP'leri bu fonksiyon üzerinden kullanıcı adını alır.
   - Bağlam yoksa (SSMS'ten doğrudan SQL çalıştırma) Windows/SQL oturum adına düşer.
   ==================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_AktifKullanici()
RETURNS NVARCHAR(128)
AS
BEGIN
    RETURN COALESCE(CONVERT(NVARCHAR(128), SESSION_CONTEXT(N'Kullanici')),
                    CONVERT(NVARCHAR(128), SUSER_SNAME()));
END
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

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Menuler', 'INSERT', i.MenuID,
           CONCAT(N'Yeni menü eklendi: ', i.MenuAdi,
                  N' · Fiyat: ', CONVERT(NVARCHAR(20), i.Fiyat), N' ₺'),
           dbo.fn_AktifKullanici()
    FROM inserted AS i;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Menuler_Update
ON dbo.Menuler
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Menuler', 'UPDATE', i.MenuID,
           CONCAT(N'Menü güncellendi: ', d.MenuAdi,
                  CASE WHEN d.MenuAdi <> i.MenuAdi THEN N' → ' + i.MenuAdi ELSE N'' END,
                  N' · Fiyat: ', CONVERT(NVARCHAR(20), d.Fiyat), N' ₺ → ',
                  CONVERT(NVARCHAR(20), i.Fiyat), N' ₺',
                  CASE WHEN d.AktifMi <> i.AktifMi
                       THEN N' · Durum: ' + CASE WHEN i.AktifMi = 1 THEN N'aktif' ELSE N'pasif' END
                       ELSE N'' END),
           dbo.fn_AktifKullanici()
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

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Menuler', 'DELETE', d.MenuID,
           CONCAT(N'Menü silindi: ', d.MenuAdi,
                  N' · Son fiyat: ', CONVERT(NVARCHAR(20), d.Fiyat), N' ₺'),
           dbo.fn_AktifKullanici()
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

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Adisyonlar', 'INSERT', i.AdisyonID,
           CONCAT(N'Yeni adisyon açıldı: ', i.AdisyonNo, N' · Masa ', m.MasaNo,
                  N' · İndirim: %', i.IndirimOrani),
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN dbo.Masalar AS m ON m.MasaID = i.MasaID;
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

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Adisyonlar', 'UPDATE', i.AdisyonID,
           CASE
               WHEN d.Durum = 'Acik' AND i.Durum = 'Kapali'
                   THEN CONCAT(N'Hesap kapatıldı: ', i.AdisyonNo, N' · Masa ', m.MasaNo)
               WHEN d.Durum = 'Acik' AND i.Durum = 'Iptal'
                   THEN CONCAT(N'Adisyon iptal edildi: ', i.AdisyonNo, N' · Masa ', m.MasaNo)
               WHEN d.IndirimOrani <> i.IndirimOrani
                   THEN CONCAT(N'İndirim uygulandı: ', i.AdisyonNo, N' · Masa ', m.MasaNo,
                               N' · %', d.IndirimOrani, N' → %', i.IndirimOrani)
               WHEN ISNULL(d.MusteriID, 0) <> ISNULL(i.MusteriID, 0)
                   THEN CONCAT(N'Adisyon müşterisi güncellendi: ', i.AdisyonNo, N' · Masa ', m.MasaNo)
               ELSE CONCAT(N'Adisyon güncellendi: ', i.AdisyonNo, N' · Masa ', m.MasaNo,
                           N' · Durum: ', d.Durum, N' → ', i.Durum,
                           N' · İndirim: %', d.IndirimOrani, N' → %', i.IndirimOrani)
           END,
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.AdisyonID = i.AdisyonID
    INNER JOIN dbo.Masalar AS m ON m.MasaID = i.MasaID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Adisyonlar_Delete
ON dbo.Adisyonlar
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Adisyonlar', 'DELETE', d.AdisyonID,
           CONCAT(N'Adisyon silindi: ', d.AdisyonNo, N' · Masa ', m.MasaNo),
           dbo.fn_AktifKullanici()
    FROM deleted AS d
    INNER JOIN dbo.Masalar AS m ON m.MasaID = d.MasaID;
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

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Siparisler', 'INSERT', i.SiparisID,
           CONCAT(N'Yeni sipariş: ', mn.MenuAdi, N' x ', i.Adet,
                  N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')',
                  N' · Garson: ', ISNULL(g.AdSoyad, N'Belirtilmedi')),
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID = i.MenuID
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = i.AdisyonID
    INNER JOIN dbo.Masalar    AS m  ON m.MasaID = a.MasaID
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

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Siparisler', 'UPDATE', i.SiparisID,
           CASE
               WHEN d.Durum <> i.Durum AND i.Durum = 'ServisEdildi'
                   THEN CONCAT(N'Sipariş teslim edildi: ', mn.MenuAdi, N' x ', i.Adet,
                               N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')')
               WHEN d.Durum <> i.Durum AND i.Durum = 'Iptal'
                   THEN CONCAT(N'Sipariş iptal edildi: ', mn.MenuAdi, N' x ', i.Adet,
                               N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')')
               WHEN d.Durum <> i.Durum AND i.Durum = 'Hazirlaniyor'
                   THEN CONCAT(N'Sipariş yeniden hazırlanıyor: ', mn.MenuAdi, N' x ', i.Adet,
                               N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')')
               WHEN d.Adet <> i.Adet
                   THEN CONCAT(N'Sipariş adedi güncellendi: ', mn.MenuAdi, N' ',
                               d.Adet, N' → ', i.Adet, N' · Masa ', m.MasaNo)
               ELSE CONCAT(N'Sipariş güncellendi: ', mn.MenuAdi, N' · Masa ', m.MasaNo,
                           N' (', a.AdisyonNo, N')',
                           CASE WHEN d.BirimFiyat <> i.BirimFiyat
                                THEN N' · Fiyat: ' + CONVERT(NVARCHAR(20), d.BirimFiyat) +
                                     N' ₺ → ' + CONVERT(NVARCHAR(20), i.BirimFiyat) + N' ₺'
                                ELSE N'' END)
           END,
           dbo.fn_AktifKullanici()
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.SiparisID = i.SiparisID
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID = i.MenuID
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = i.AdisyonID
    INNER JOIN dbo.Masalar    AS m  ON m.MasaID = a.MasaID;
END
GO

CREATE OR ALTER TRIGGER dbo.trg_Siparisler_Delete
ON dbo.Siparisler
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Siparisler', 'DELETE', d.SiparisID,
           CONCAT(N'Sipariş silindi: ', mn.MenuAdi, N' x ', d.Adet,
                  N' · Masa ', m.MasaNo, N' (', a.AdisyonNo, N')'),
           dbo.fn_AktifKullanici()
    FROM deleted AS d
    INNER JOIN dbo.Menuler    AS mn ON mn.MenuID = d.MenuID
    INNER JOIN dbo.Adisyonlar AS a  ON a.AdisyonID = d.AdisyonID
    INNER JOIN dbo.Masalar    AS m  ON m.MasaID = a.MasaID;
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
    INSERT INTO dbo.IslemLoglari (TabloAdi, IslemTuru, KayitID, Aciklama, Kullanici)
    SELECT N'Musteriler', 'DELETE', d.MusteriID,
           CONCAT(N'Müşteri silindi (bilgileri maskelendi): ', d.Ad, N' ', d.Soyad,
                  N' · Telefon: ', d.Telefon),
           dbo.fn_AktifKullanici()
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

PRINT '✔ 10 trigger + fn_AktifKullanici oluşturuldu (9 AFTER + 1 INSTEAD OF DELETE).';
GO
