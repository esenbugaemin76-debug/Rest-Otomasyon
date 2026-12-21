using System;
using System.Collections.Generic;

namespace RestoranOtomasyonApp.Models
{
    /// <summary>Garson (personel) kaydı. Siparişi kimin aldığı Siparisler.GarsonID ile izlenir.</summary>
    public class Garson
    {
        public int GarsonID;
        public string AdSoyad;
        public bool AktifMi;

        public override string ToString()
        {
            return AdSoyad;
        }
    }

    /// <summary>Satıştaki menü kalemi (sipariş ekranındaki menü kutucukları).</summary>
    public class MenuKalem
    {
        public int MenuID;
        public int KategoriID;
        public string KategoriAdi;
        public string MenuAdi;
        public string Aciklama;
        public decimal Fiyat;
        public int HazirlamaSuresiDk;
    }

    /// <summary>Adisyon başlığı (düzenlenebilir alanlar + özet).</summary>
    public class AdisyonBaslik
    {
        public int AdisyonID;
        public string AdisyonNo;
        public int MasaID;
        public int? MusteriID;
        public decimal IndirimOrani;
        public string Aciklama;
        public DateTime? AcilisTarihi;
        public int ToplamAdet;
        public decimal BrutTutar;
        public decimal NetTutar;
    }

    /// <summary>Adisyon sipariş satırı.</summary>
    public class SiparisSatir
    {
        public int SiparisID;
        public int AdisyonID;
        public int MenuID;
        public string MenuAdi;
        public string KategoriAdi;
        public int Adet;
        public decimal BirimFiyat;
        public decimal SatirTutar;
        public string Durum;
        public DateTime SiparisTarihi;
        public string Notlar;
        public int? GarsonID;
        public string GarsonAdSoyad;
    }

    /// <summary>Masa haritasındaki tek masa kartının verisi (sp_MasaHaritasi).</summary>
    public class MasaOzet
    {
        public int MasaID;
        public string MasaNo;
        public int Kapasite;
        public string Bolum;
        public bool AktifMi;

        /// <summary>"Bos" / "Dolu" / "Rezerve".</summary>
        public string Durum;

        public bool RezerveMi;
        public DateTime? RezerveSaat;
        public string RezerveNot;

        public int? AdisyonID;
        public string AdisyonNo;
        public DateTime? AcilisTarihi;
        public int? MusteriID;
        public string MusteriAdSoyad;
        public decimal IndirimOrani;

        public int SiparisKalem;
        public int ToplamAdet;
        public int TeslimEdilenAdet;
        public int BekleyenAdet;
        public int BekleyenKalem;
        public decimal BrutTutar;
        public decimal NetTutar;
        public DateTime? SonSiparisTarihi;
        public string GarsonAdSoyad;

        /// <summary>"Bos" / "Rezerve" / "SiparisYok" / "TeslimEdildi" / "Hazirlaniyor".</summary>
        public string ServisDurumu;

        public bool Dolu
        {
            get { return Durum == "Dolu"; }
        }

        public bool Rezerve
        {
            get { return Durum == "Rezerve"; }
        }

        public bool Bos
        {
            get { return !Dolu && !Rezerve; }
        }
    }

    /// <summary>Ayın çalışanı sıralamasındaki tek garson satırı (sp_AyinCalisani).</summary>
    public class GarsonPerformans
    {
        public int Sira;
        public int GarsonID;
        public string AdSoyad;
        public bool AktifMi;
        public int SiparisSayisi;
        public int ToplamAdet;
        public decimal Ciro;
        public int Yil;
        public int Ay;
    }
}
