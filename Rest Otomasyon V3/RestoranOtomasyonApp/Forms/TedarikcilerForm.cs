using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Tedarikçi firmalar · bağlı fiyat kaydı varsa silme engellenir.</summary>
    [Screen("Tablolar", "Tedarikçiler",
        "Malzeme ve ürün sağlayan firmalar, yetkili kişi ve vergi bilgileri",
        Glyph.Shop, 7)]
    public class TedarikcilerForm : CrudForm
    {
        public TedarikcilerForm() : base(TableConfigs.Tedarikciler()) { }
    }
}
