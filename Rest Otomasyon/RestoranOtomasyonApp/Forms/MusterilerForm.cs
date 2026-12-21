using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Müşteri kartları · INSTEAD OF DELETE trigger'ı ile soft delete.</summary>
    [Screen("Tablolar", "Müşteriler",
        "Müşteri kartları, iletişim bilgileri ve maskelenerek silme",
        Glyph.People, 1, "Trigger'lı")]
    public class MusterilerForm : CrudForm
    {
        public MusterilerForm() : base(TableConfigs.Musteriler()) { }
    }
}
