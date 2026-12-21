using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Satıştaki menüler · fiyat/ad kuralı ve trigger günlüğü.</summary>
    [Screen("Tablolar", "Menüler",
        "Yemek ve içecek kartları, fiyat, hazırlama süresi, satış durumu",
        Glyph.List, 3, "Trigger'lı")]
    public class MenulerForm : CrudForm
    {
        public MenulerForm() : base(TableConfigs.Menuler()) { }
    }
}
