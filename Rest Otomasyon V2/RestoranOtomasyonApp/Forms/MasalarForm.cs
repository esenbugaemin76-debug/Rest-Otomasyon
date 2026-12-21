using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Salon, bahçe ve teras masaları · adisyonu olan masa silinemez.</summary>
    [Screen("Tablolar", "Masalar",
        "Bölüm bazlı masa tanımları, kapasite ve doluluk durumu",
        Glyph.Home, 4)]
    public class MasalarForm : CrudForm
    {
        public MasalarForm() : base(TableConfigs.Masalar()) { }
    }
}
