using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Adisyon satırları · kapalı adisyonda değişiklik engellenir.</summary>
    [Screen("Tablolar", "Siparişler",
        "Adisyon satırları, adet, satış anı fiyatı ve servis durumu",
        Glyph.Document, 6, "Trigger'lı")]
    public class SiparislerForm : CrudForm
    {
        public SiparislerForm() : base(TableConfigs.Siparisler()) { }
    }
}
