using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>N:N tedarikçi–menü ilişkisi · tedarik fiyatı ve süresi.</summary>
    [Screen("Tablolar", "Tedarikçi Menüleri",
        "Tedarikçi–menü eşleşmeleri, tedarik fiyatı ve teslim süresi",
        Glyph.Link, 8)]
    public class TedarikciMenulerForm : CrudForm
    {
        public TedarikciMenulerForm() : base(TableConfigs.TedarikciMenuler()) { }
    }
}
