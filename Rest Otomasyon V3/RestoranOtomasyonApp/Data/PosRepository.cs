using System;
using System.Collections.Generic;
using System.Data;
using RestoranOtomasyonApp.Models;

namespace RestoranOtomasyonApp.Data
{
    /// <summary>
    /// Garson ekranı (masa haritası + sipariş ekranı + ayın çalışanı) için veri erişimi.
    /// Tüm çağrılar stored procedure'dir; Db sınıfı üzerinden çalışır.
    /// </summary>
    public static class PosRepository
    {
        private static int? NullableInt(object value)
        {
            return value == null || value == DBNull.Value ? (int?)null : Convert.ToInt32(value);
        }

        private static DateTime? NullableDate(object value)
        {
            return value == null || value == DBNull.Value ? (DateTime?)null : Convert.ToDateTime(value);
        }

        private static string NullableText(object value)
        {
            return value == null || value == DBNull.Value ? null : Convert.ToString(value);
        }

        // ---- GARSONLAR ----

        public static List<Garson> Garsonlar(bool sadeceAktif)
        {
            DataTable table = Db.Table("sp_Garsonlar_Listele", Db.P("@SadeceAktif", sadeceAktif));
            var list = new List<Garson>();
            foreach (DataRow row in table.Rows)
            {
                list.Add(new Garson
                {
                    GarsonID = Convert.ToInt32(row["GarsonID"]),
                    AdSoyad = Convert.ToString(row["AdSoyad"]),
                    AktifMi = Convert.ToBoolean(row["AktifMi"])
                });
            }
            return list;
        }

        // ---- GİRİŞ / ŞİFRE ----

        /// <summary>Personel adı + şifresini veritabanında (SHA-256 özet üzerinden) doğrular.</summary>
        public static bool Dogrula(string adSoyad, string sifre, out int garsonId, out string adSoyadDonen, out string mesaj)
        {
            garsonId = 0;
            adSoyadDonen = null;
            mesaj = "Giriş yapılamadı.";

            DataTable table = Db.Table("sp_Garsonlar_Dogrula",
                Db.P("@AdSoyad", adSoyad),
                Db.P("@Sifre", sifre));

            if (table.Rows.Count == 0) return false;

            DataRow row = table.Rows[0];
            bool basarili = Convert.ToBoolean(row["Basarili"]);
            mesaj = NullableText(row["Mesaj"]) ?? mesaj;
            if (basarili)
            {
                garsonId = Convert.ToInt32(row["GarsonID"]);
                adSoyadDonen = Convert.ToString(row["AdSoyad"]);
            }
            return basarili;
        }

        /// <summary>Giriş yapmış personel kendi şifresini değiştirir.</summary>
        public static string SifreDegistir(int garsonId, string eskiSifre, string yeniSifre)
        {
            DataTable table = Db.Table("sp_Garsonlar_SifreDegistir",
                Db.P("@GarsonID", garsonId),
                Db.P("@EskiSifre", eskiSifre),
                Db.P("@YeniSifre", yeniSifre));
            return Db.MessageOf(table, "Şifreniz değiştirildi.");
        }

        // ---- REZERVASYON ----

        public static void RezervasyonYap(int masaId, DateTime? saat, string not)
        {
            Db.Table("sp_Masalar_RezerveEt",
                Db.P("@MasaID", masaId),
                Db.P("@RezerveSaat", saat),
                Db.P("@RezerveNot", not));
        }

        public static void RezervasyonKaldir(int masaId)
        {
            Db.Table("sp_Masalar_RezerveKaldir", Db.P("@MasaID", masaId));
        }

        // ---- MENÜLER ----

        public static List<MenuKalem> Menuler()
        {
            DataTable table = Db.Table("sp_Menuler_Listele", Db.P("@SadeceAktif", true));
            var list = new List<MenuKalem>();
            foreach (DataRow row in table.Rows)
            {
                list.Add(new MenuKalem
                {
                    MenuID = Convert.ToInt32(row["MenuID"]),
                    KategoriID = Convert.ToInt32(row["KategoriID"]),
                    KategoriAdi = Convert.ToString(row["KategoriAdi"]),
                    MenuAdi = Convert.ToString(row["MenuAdi"]),
                    Aciklama = NullableText(row["Aciklama"]),
                    Fiyat = Convert.ToDecimal(row["Fiyat"]),
                    HazirlamaSuresiDk = Convert.ToInt32(row["HazirlamaSuresiDk"])
                });
            }
            return list;
        }

        // ---- MASA HARİTASI ----

        public static List<MasaOzet> MasaHaritasi()
        {
            DataTable table = Db.Table("sp_MasaHaritasi", Db.P("@SadeceAktif", true));
            var list = new List<MasaOzet>();
            foreach (DataRow row in table.Rows)
            {
                list.Add(new MasaOzet
                {
                    MasaID = Convert.ToInt32(row["MasaID"]),
                    MasaNo = Convert.ToString(row["MasaNo"]),
                    Kapasite = Convert.ToInt32(row["Kapasite"]),
                    Bolum = Convert.ToString(row["Bolum"]),
                    AktifMi = Convert.ToBoolean(row["AktifMi"]),
                    Durum = Convert.ToString(row["Durum"]),
                    RezerveMi = Convert.ToBoolean(row["RezerveMi"]),
                    RezerveSaat = NullableDate(row["RezerveSaat"]),
                    RezerveNot = NullableText(row["RezerveNot"]),
                    AdisyonID = NullableInt(row["AdisyonID"]),
                    AdisyonNo = NullableText(row["AdisyonNo"]),
                    AcilisTarihi = NullableDate(row["AcilisTarihi"]),
                    MusteriID = NullableInt(row["MusteriID"]),
                    MusteriAdSoyad = NullableText(row["MusteriAdSoyad"]),
                    IndirimOrani = Convert.ToDecimal(row["IndirimOrani"]),
                    SiparisKalem = Convert.ToInt32(row["SiparisKalem"]),
                    ToplamAdet = Convert.ToInt32(row["ToplamAdet"]),
                    TeslimEdilenAdet = Convert.ToInt32(row["TeslimEdilenAdet"]),
                    BekleyenAdet = Convert.ToInt32(row["BekleyenAdet"]),
                    BekleyenKalem = Convert.ToInt32(row["BekleyenKalem"]),
                    BrutTutar = Convert.ToDecimal(row["BrutTutar"]),
                    NetTutar = Convert.ToDecimal(row["NetTutar"]),
                    SonSiparisTarihi = NullableDate(row["SonSiparisTarihi"]),
                    GarsonAdSoyad = NullableText(row["GarsonAdSoyad"]),
                    ServisDurumu = Convert.ToString(row["ServisDurumu"])
                });
            }
            return list;
        }

        // ---- ADİSYON ----

        /// <summary>Açık adisyonun güncel başlığını döndürür; adisyon artık açık değilse null.</summary>
        public static AdisyonBaslik AdisyonGetir(int adisyonId)
        {
            DataTable table = Db.Table("sp_Adisyonlar_Listele", Db.P("@Durum", "Acik"));
            foreach (DataRow row in table.Rows)
            {
                if (Convert.ToInt32(row["AdisyonID"]) != adisyonId) continue;
                return new AdisyonBaslik
                {
                    AdisyonID = adisyonId,
                    AdisyonNo = Convert.ToString(row["AdisyonNo"]),
                    MasaID = Convert.ToInt32(row["MasaID"]),
                    MusteriID = NullableInt(row["MusteriID"]),
                    IndirimOrani = Convert.ToDecimal(row["IndirimOrani"]),
                    Aciklama = table.Columns.Contains("Aciklama") ? NullableText(row["Aciklama"]) : null,
                    AcilisTarihi = NullableDate(row["AcilisTarihi"]),
                    ToplamAdet = Convert.ToInt32(row["ToplamAdet"]),
                    BrutTutar = Convert.ToDecimal(row["BrutTutar"]),
                    NetTutar = Convert.ToDecimal(row["NetTutar"])
                };
            }
            return null;
        }

        public static AdisyonBaslik AdisyonAc(int masaId, int? musteriId, decimal indirimOrani, string aciklama)
        {
            DataTable table = Db.Table("sp_Adisyonlar_Ekle",
                Db.P("@MasaID", masaId),
                Db.P("@MusteriID", musteriId),
                Db.P("@IndirimOrani", indirimOrani),
                Db.P("@Aciklama", aciklama));

            if (table.Rows.Count == 0)
                throw new InvalidOperationException("Adisyon açılamadı.");

            return new AdisyonBaslik
            {
                AdisyonID = Convert.ToInt32(table.Rows[0]["AdisyonID"]),
                AdisyonNo = Convert.ToString(table.Rows[0]["AdisyonNo"]),
                MasaID = masaId,
                MusteriID = musteriId,
                IndirimOrani = indirimOrani,
                Aciklama = aciklama
            };
        }

        public static void AdisyonGuncelle(int adisyonId, int masaId, int? musteriId, decimal indirimOrani, string durum, string aciklama)
        {
            Db.Table("sp_Adisyonlar_Guncelle",
                Db.P("@AdisyonID", adisyonId),
                Db.P("@MasaID", masaId),
                Db.P("@MusteriID", musteriId),
                Db.P("@IndirimOrani", indirimOrani),
                Db.P("@Durum", durum),
                Db.P("@Aciklama", aciklama));
        }

        // ---- SİPARİŞLER ----

        public static List<SiparisSatir> Siparisler(int adisyonId)
        {
            DataTable table = Db.Table("sp_Siparisler_Listele", Db.P("@AdisyonID", adisyonId));
            var list = new List<SiparisSatir>();
            foreach (DataRow row in table.Rows)
            {
                list.Add(new SiparisSatir
                {
                    SiparisID = Convert.ToInt32(row["SiparisID"]),
                    AdisyonID = Convert.ToInt32(row["AdisyonID"]),
                    MenuID = Convert.ToInt32(row["MenuID"]),
                    MenuAdi = Convert.ToString(row["MenuAdi"]),
                    KategoriAdi = Convert.ToString(row["KategoriAdi"]),
                    Adet = Convert.ToInt32(row["Adet"]),
                    BirimFiyat = Convert.ToDecimal(row["BirimFiyat"]),
                    SatirTutar = Convert.ToDecimal(row["SatirTutar"]),
                    Durum = Convert.ToString(row["Durum"]),
                    SiparisTarihi = Convert.ToDateTime(row["SiparisTarihi"]),
                    Notlar = NullableText(row["Notlar"]),
                    GarsonID = NullableInt(row["GarsonID"]),
                    GarsonAdSoyad = NullableText(row["GarsonAdSoyad"])
                });
            }
            return list;
        }

        public static void SiparisEkle(int adisyonId, int menuId, int adet, int? garsonId)
        {
            Db.Table("sp_Siparisler_Ekle",
                Db.P("@AdisyonID", adisyonId),
                Db.P("@MenuID", menuId),
                Db.P("@Adet", (short)adet),
                Db.P("@GarsonID", garsonId));
        }

        public static void SiparisGuncelle(int siparisId, int adet, decimal birimFiyat, string durum, string notlar)
        {
            Db.Table("sp_Siparisler_Guncelle",
                Db.P("@SiparisID", siparisId),
                Db.P("@Adet", (short)adet),
                Db.P("@BirimFiyat", birimFiyat),
                Db.P("@Durum", durum),
                Db.P("@Notlar", notlar));
        }

        public static void SiparisSil(int siparisId)
        {
            Db.Table("sp_Siparisler_Sil", Db.P("@SiparisID", siparisId));
        }

        // ---- AYIN ÇALIŞANI ----

        public static List<GarsonPerformans> AyinCalisani(int yil, int ay)
        {
            DataTable table = Db.Table("sp_AyinCalisani", Db.P("@Yil", yil), Db.P("@Ay", ay));
            var list = new List<GarsonPerformans>();
            foreach (DataRow row in table.Rows)
            {
                list.Add(new GarsonPerformans
                {
                    Sira = Convert.ToInt32(row["Sira"]),
                    GarsonID = Convert.ToInt32(row["GarsonID"]),
                    AdSoyad = Convert.ToString(row["AdSoyad"]),
                    AktifMi = Convert.ToBoolean(row["AktifMi"]),
                    SiparisSayisi = Convert.ToInt32(row["SiparisSayisi"]),
                    ToplamAdet = Convert.ToInt32(row["ToplamAdet"]),
                    Ciro = Convert.ToDecimal(row["Ciro"]),
                    Yil = Convert.ToInt32(row["Yil"]),
                    Ay = Convert.ToInt32(row["Ay"])
                });
            }
            return list;
        }
    }
}
