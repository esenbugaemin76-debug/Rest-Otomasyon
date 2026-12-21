/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Kurulum/98_Sifirla.sql
  AMAÇ       : RestoranOtomasyon veritabanını tamamen silmek (temiz yeniden kurulum).
  UYARI      : TÜM VERİLER SİLİNİR! Sunum öncesi sıfırdan kurmak için kullanılabilir.
**************************************************************************************/

USE master;
GO

IF DB_ID(N'RestoranOtomasyon') IS NOT NULL
BEGIN
    ALTER DATABASE RestoranOtomasyon SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE RestoranOtomasyon;
    PRINT '✔ RestoranOtomasyon veritabanı silindi.';
END
ELSE
BEGIN
    PRINT 'ℹ RestoranOtomasyon veritabanı zaten yok.';
END
GO
