using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Garson (personel) kartları · giriş şifreleri, siparişi alan kişi ve ayın çalışanı performansı.</summary>
    [Screen("Tablolar", "Garsonlar",
        "Sipariş alan personel, giriş şifreleri ve ayın çalışanı performansı",
        Glyph.Contact, 10, "Şifreli")]
    public class GarsonlarForm : CrudForm
    {
        public GarsonlarForm() : base(TableConfigs.Garsonlar()) { }
    }
}
