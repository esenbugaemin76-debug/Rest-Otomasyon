using System.Collections.Generic;
using System.Drawing;

namespace RestoranOtomasyonApp.Models
{
    public enum FieldKind
    {
        Text,
        Integer,
        Decimal,
        Bool,
        Lookup,
        Choice
    }

    /// <summary>Formdaki bir giriş alanının tanımı.</summary>
    public class FieldDef
    {
        /// <summary>Listeleme sonucundaki sütun adı (satır seçilince alanı doldurmak için).</summary>
        public string Name;

        public string Label;

        /// <summary>Stored procedure parametre adı (örn. "@KategoriAdi").</summary>
        public string Param;

        public FieldKind Kind = FieldKind.Text;

        public bool Required;

        /// <summary>Ekleme modunda değil, yalnızca güncellemede zorunlu alanlar için.</summary>
        public bool RequiredForUpdate;

        /// <summary>false ise Ekle prosedürüne gönderilmez.</summary>
        public bool InAdd = true;

        /// <summary>false ise Güncelle prosedürüne gönderilmez (anahtar alanlar).</summary>
        public bool InUpdate = true;

        public int MaxLength;

        /// <summary>true ise alan gizli (şifre) olarak girilir; listeleme sonucundan doldurulmaz, boş bırakılırsa gönderilmez.</summary>
        public bool Password;

        public string[] Choices;

        public string LookupSp;
        public string LookupValue;
        public string[] LookupDisplay;
    }

    /// <summary>Liste üstündeki açılır filtre.</summary>
    public class FilterDef
    {
        public string Label;
        public string Param;
        public string[] Choices;
        public string LookupSp;
        public string LookupValue;
        public string[] LookupDisplay;
    }

    public enum TriggerActionKind
    {
        RefreshLog,
        OpenAllLogs,
        CloseSelectedAdisyon,
        SoftDeleteSelected,
        AddToClosedAdisyonTest,
        UpdateClosedOrderTest,
        DeleteMenuWithOrdersTest,
        ReopenClosedAdisyonTest
    }

    /// <summary>Trigger'lı tabloların formunda gösterilen ek işlem butonu.</summary>
    public class TriggerActionDef
    {
        public string Text;
        public string Glyph;
        public Color Color = Color.Empty;
        public string Tip;
        public TriggerActionKind Kind;
    }

    /// <summary>Bir tablonun CRUD formunu tanımlayan yapılandırma.</summary>
    public class CrudConfig
    {
        public string Title;
        public string Subtitle;
        public string Glyph;

        public string ListSp;
        public string AddSp;
        public string UpdateSp;
        public string DeleteSp;

        /// <summary>Tek anahtarlı tablolar için.</summary>
        public string IdColumn;
        public string IdParam;

        /// <summary>Bileşik anahtarlı tablolar için (TedarikciMenuler).</summary>
        public string[] KeyColumns;
        public string[] KeyParams;

        public List<FieldDef> Fields = new List<FieldDef>();
        public string[] HiddenColumns;

        public string SearchParam;
        public string SearchLabel = "Ara:";
        public string ShowAllParam;
        public string ShowAllText;
        public FilterDef Filter;

        /// <summary>Doluysa form trigger günlük paneli ve ek butonları gösterir.</summary>
        public string TriggerLogTable;

        public string TriggerInfo;

        public List<TriggerActionDef> TriggerActions = new List<TriggerActionDef>();

        public string InfoText;
        public string DeleteSuccessText;

        public string[] EffectiveKeyColumns
        {
            get { return KeyColumns ?? new[] { IdColumn }; }
        }

        public string[] EffectiveKeyParams
        {
            get { return KeyParams ?? new[] { IdParam }; }
        }
    }
}
