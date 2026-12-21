using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Trigger denetim kayıtları · yalnızca açıklama güncellenebilir.</summary>
    [Screen("Tablolar", "İşlem Günlükleri",
        "Trigger'ların yazdığı denetim kayıtları, filtreleme ve açıklama düzenleme",
        Glyph.History, 9)]
    public class IslemLoglariForm : CrudForm
    {
        public IslemLoglariForm() : base(TableConfigs.IslemLoglari()) { }
    }
}
