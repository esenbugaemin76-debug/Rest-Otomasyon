using System;
using System.Data;
using System.Linq;
using System.Reflection;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.Forms;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp
{
    internal static class Program
    {
        [STAThread]
        private static void Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);

            Application.ThreadException += delegate(object sender, System.Threading.ThreadExceptionEventArgs e)
            {
                MessageBox.Show(e.Exception.Message, "Beklenmeyen hata",
                    MessageBoxButtons.OK, MessageBoxIcon.Error);
            };
            AppDomain.CurrentDomain.UnhandledException += delegate(object sender, UnhandledExceptionEventArgs e)
            {
                var ex = e.ExceptionObject as Exception;
                MessageBox.Show(ex != null ? ex.Message : "Bilinmeyen hata oluştu.",
                    "Beklenmeyen hata", MessageBoxButtons.OK, MessageBoxIcon.Error);
            };

            if (args != null && args.Any(a => string.Equals(a, "--patron", StringComparison.OrdinalIgnoreCase)))
            {
                Session.PatronModu = true;
            }

            Form startForm = ResolveStartForm(args) ?? new MainForm();
            Application.Run(startForm);
        }

        /// <summary>
        /// Geliştirme / sunum kolaylığı:
        ///   --ekran Adisyonlar      → doğrudan ilgili tablo formu
        ///   --loglar [tablo]        → işlem günlükleri
        ///   --masa A5               → doğrudan masa sipariş ekranı (masa no ile)
        ///   --patron                → ana ekranı patron modunda aç
        ///   --ayin                  → şifre sorup Ayın Çalışanı raporunu aç
        ///   --yonetim               → şifre sorup Yönetim Paneli'ni aç
        /// Argüman yoksa garson ana ekranı (masa kartları) açılır.
        /// </summary>
        private static Form ResolveStartForm(string[] args)
        {
            if (args == null) return null;

            string requested = null;
            for (int i = 0; i < args.Length; i++)
            {
                string arg = args[i];
                if (arg == "--ekran" || arg == "-e" || arg == "--screen")
                {
                    if (i + 1 < args.Length) requested = args[i + 1];
                    break;
                }
                if (arg == "--loglar" || arg == "--logs")
                {
                    string table = i + 1 < args.Length && !args[i + 1].StartsWith("-")
                        ? args[i + 1]
                        : null;
                    return new LogForm(table);
                }
                if (arg == "--masa" && i + 1 < args.Length)
                {
                    return MasaEkrani(args[i + 1]);
                }
                if (arg == "--ayin" || arg == "--ayin-calisani")
                {
                    if (PatronGirisForm.Ask(null))
                    {
                        Session.PatronModu = true;
                        return new AyinCalisaniForm();
                    }
                    return null;
                }
                if (arg == "--yonetim")
                {
                    if (PatronGirisForm.Ask(null))
                    {
                        Session.PatronModu = true;
                        return new YonetimForm();
                    }
                    return null;
                }
                if (arg.StartsWith("--ekran=", StringComparison.OrdinalIgnoreCase))
                {
                    requested = arg.Substring("--ekran=".Length);
                    break;
                }
            }

            if (string.IsNullOrWhiteSpace(requested)) return null;

            var match = Assembly.GetExecutingAssembly()
                .GetTypes()
                .Select(type => new { Type = type, Attr = type.GetCustomAttribute<ScreenAttribute>() })
                .Where(x => x.Attr != null && !x.Type.IsAbstract && typeof(Form).IsAssignableFrom(x.Type))
                .FirstOrDefault(x =>
                    Fold(x.Attr.Title) == Fold(requested) ||
                    Fold(x.Attr.Title).Replace(" ", "") == Fold(requested).Replace(" ", "") ||
                    Fold(x.Type.Name.Replace("Form", "")) == Fold(requested).Replace(" ", ""));

            if (match == null)
            {
                MessageBox.Show(
                    "\"" + requested + "\" adlı bir ekran bulunamadı.\n\n" +
                    "Kullanım: RestoranOtomasyonApp.exe --ekran Adisyonlar",
                    "Ekran bulunamadı", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return null;
            }

            return (Form)Activator.CreateInstance(match.Type);
        }

        /// <summary>Masa numarasına (ör. "A5") göre masa sipariş ekranını açar.</summary>
        private static Form MasaEkrani(string masaNo)
        {
            try
            {
                DataTable masalar = Db.Table("sp_Masalar_Listele");
                foreach (DataRow row in masalar.Rows)
                {
                    if (string.Equals(Convert.ToString(row["MasaNo"]), masaNo, StringComparison.OrdinalIgnoreCase))
                    {
                        // Doğrudan masa ekranı açılırken de son hatırlanan (veya ilk) aktif garsonu yükle.
                        if (Session.AktifGarson == null)
                        {
                            var garsonlar = PosRepository.Garsonlar(true);
                            if (garsonlar.Count > 0)
                            {
                                int sonId = Session.LoadLastGarsonId();
                                Session.AktifGarson = garsonlar.FirstOrDefault(g => g.GarsonID == sonId) ?? garsonlar[0];
                            }
                        }
                        return new MasaSiparisForm(Convert.ToInt32(row["MasaID"]));
                    }
                }
                MessageBox.Show("\"" + masaNo + "\" numaralı masa bulunamadı.",
                    "Masa bulunamadı", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
            catch (Exception ex)
            {
                MessageBox.Show("Masa ekranı açılamadı:\n\n" + ex.Message,
                    "Bağlantı hatası", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            return null;
        }

        /// <summary>Türkçe karakterleri ASCII karşılığına indirip karşılaştırma için sadeleştirir.</summary>
        private static string Fold(string text)
        {
            if (text == null) return string.Empty;

            var builder = new System.Text.StringBuilder(text.Length);
            foreach (char c in text.Trim().ToLowerInvariant())
            {
                switch (c)
                {
                    case 'ı': case 'İ': case 'i': builder.Append('i'); break;
                    case 'ş': builder.Append('s'); break;
                    case 'ğ': builder.Append('g'); break;
                    case 'ü': builder.Append('u'); break;
                    case 'ö': builder.Append('o'); break;
                    case 'ç': builder.Append('c'); break;
                    case 'â': builder.Append('a'); break;
                    case 'î': builder.Append('i'); break;
                    case 'û': builder.Append('u'); break;
                    case '\u0307': break;
                    default: builder.Append(c); break;
                }
            }
            return builder.ToString();
        }
    }
}
