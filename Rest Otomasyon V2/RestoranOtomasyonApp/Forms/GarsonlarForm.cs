using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Garson (personel) kartları · siparişi alan kişi ve ayın çalışanı performansı.</summary>
    [Screen("Tablolar", "Garsonlar",
        "Sipariş alan personel, aktiflik durumu ve aldığı sipariş sayısı",
        Glyph.Contact, 10, "Yeni")]
    public class GarsonlarForm : CrudForm
    {
        public GarsonlarForm() : base(TableConfigs.Garsonlar()) { }
    }
}
