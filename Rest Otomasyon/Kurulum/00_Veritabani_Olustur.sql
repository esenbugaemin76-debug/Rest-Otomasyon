/**************************************************************************************
  PROJE      : Restoran Satış Otomasyonu
  DOSYA      : Kurulum/00_Veritabani_Olustur.sql
  AMAÇ       : RestoranOtomasyon veritabanını (Türkçe collation ile) oluşturmak.
  NOT        : Veritabanı zaten varsa yeniden oluşturulmaz; mevcut veriler korunur.
**************************************************************************************/

USE master;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

IF DB_ID(N'RestoranOtomasyon') IS NULL
BEGIN
    CREATE DATABASE RestoranOtomasyon COLLATE Turkish_CI_AS;
    PRINT '✔ RestoranOtomasyon veritabanı oluşturuldu.';
END
ELSE
BEGIN
    PRINT 'ℹ RestoranOtomasyon veritabanı zaten mevcut, atlandı.';
END
GO

ALTER DATABASE RestoranOtomasyon SET RECOVERY SIMPLE;
GO

USE RestoranOtomasyon;
GO

PRINT '✔ Aktif veritabanı: ' + DB_NAME();
GO
