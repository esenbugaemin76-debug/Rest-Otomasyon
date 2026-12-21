using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Menü kategorileri · bağlı menü varsa silme engellenir.</summary>
    [Screen("Tablolar", "Kategoriler",
        "Menü kategorileri ve açıklamaları",
        Glyph.Tag, 2)]
    public class KategorilerForm : CrudForm
    {
        public KategorilerForm() : base(TableConfigs.Kategoriler()) { }
    }
}
