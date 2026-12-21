using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Masa hesapları · tek açık adisyon, kapanış ve yeniden açma kuralları.</summary>
    [Screen("Tablolar", "Adisyonlar",
        "Masa hesapları, indirim oranı, brüt/net tutar ve durum yönetimi",
        Glyph.Cart, 5, "Trigger'lı")]
    public class AdisyonlarForm : CrudForm
    {
        public AdisyonlarForm() : base(TableConfigs.Adisyonlar()) { }
    }
}
