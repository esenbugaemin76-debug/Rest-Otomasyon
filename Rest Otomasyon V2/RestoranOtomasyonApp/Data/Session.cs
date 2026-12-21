using System;
using System.Configuration;
using System.IO;
using System.Text;
using RestoranOtomasyonApp.Models;

namespace RestoranOtomasyonApp.Data
{
    /// <summary>
    /// Oturum bilgisi: aktif garson (siparişi kim alıyor?) ve patron (yönetici) modu.
    /// Patron modu yalnızca şifre ile açılır; "Ayın Çalışanı" ve "Yönetim Paneli" sadece
    /// bu moddayken görünür. Son seçilen garson küçük bir dosyada hatırlanır.
    /// </summary>
    public static class Session
    {
        public static Garson AktifGarson;
        public static bool PatronModu;

        private static readonly string StateFile = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "RestoranOtomasyonApp", "oturum.txt");

        /// <summary>App.config içindeki "PatronSifresi" ayarı; yoksa 1234.</summary>
        public static string PatronSifresi
        {
            get
            {
                string value = ConfigurationManager.AppSettings["PatronSifresi"];
                return string.IsNullOrEmpty(value) ? "1234" : value;
            }
        }

        public static bool PatronSifresiDogru(string sifre)
        {
            return string.Equals((sifre ?? string.Empty).Trim(), PatronSifresi, StringComparison.Ordinal);
        }

        public static int LoadLastGarsonId()
        {
            try
            {
                if (File.Exists(StateFile))
                {
                    int id;
                    if (int.TryParse(File.ReadAllText(StateFile, Encoding.UTF8).Trim(), out id)) return id;
                }
            }
            catch
            {
                // Oturum dosyası okunamazsa sorun değil; garson seçimi elle yapılır.
            }
            return 0;
        }

        public static void SaveLastGarsonId(int garsonId)
        {
            try
            {
                string folder = Path.GetDirectoryName(StateFile);
                if (!Directory.Exists(folder)) Directory.CreateDirectory(folder);
                File.WriteAllText(StateFile, garsonId.ToString(), Encoding.UTF8);
            }
            catch
            {
                // Hatırlama isteğe bağlı; hata kullanıcıya gösterilmez.
            }
        }
    }
}
