using System;
using System.Linq;
using System.Reflection;
using System.Windows.Forms;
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

            Form startForm = ResolveStartForm(args) ?? new MainForm();
            Application.Run(startForm);
        }

        /// <summary>
        /// Geliştirme / sunum kolaylığı: "--ekran Adisyonlar" verilirse ana ekran yerine
        /// doğrudan ilgili tablo formu açılır. Argüman yoksa dashboard açılır.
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
