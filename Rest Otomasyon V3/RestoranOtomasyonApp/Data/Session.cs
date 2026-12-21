using System;
using System.Configuration;
using System.IO;
using System.Text;
using RestoranOtomasyonApp.Models;

namespace RestoranOtomasyonApp.Data
{
    /// <summary>Uygulamaya giriş yapmış kullanıcı (personel veya patron).</summary>
    public class KullaniciOturumu
    {
        public int? GarsonID;
        public string AdSoyad;
        public bool Patron;
    }

    /// <summary>
    /// Oturum bilgisi:
    ///   - CurrentUser : uygulamaya ad + şifre ile giriş yapan kişi (işlem günlüklerine bu ad yazılır)
    ///   - AktifGarson : siparişi kim alıyor? (personel girişinde kullanıcının kendisi,
    ///                   patron modunda üstteki listeden seçilen garson)
    ///   - PatronModu  : yalnızca patron girişiyle açılır; "Ayın Çalışanı" ve "Yönetim Paneli"
    ///                   sadece bu moddayken görünür.
    /// Son seçilen garson küçük bir dosyada hatırlanır.
    /// </summary>
    public static class Session
    {
        public static KullaniciOturumu CurrentUser;
        public static Garson AktifGarson;

        private static readonly string StateFile = Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "RestoranOtomasyonApp", "oturum.txt");

        /// <summary>Patron modu, giriş yapan kullanıcı patron ise açıktır.</summary>
        public static bool PatronModu
        {
            get { return CurrentUser != null && CurrentUser.Patron; }
        }

        /// <summary>İşlem günlüklerine yazılacak kullanıcı adı (oturum yoksa null → SQL oturumu).</summary>
        public static string KullaniciAdi
        {
            get
            {
                if (CurrentUser != null) return CurrentUser.AdSoyad;
                if (AktifGarson != null) return AktifGarson.AdSoyad;
                return null;
            }
        }

        public static bool GirisYapildi
        {
            get { return CurrentUser != null; }
        }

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

        /// <summary>Personel girişi: oturumu ve aktif garsonu bu kişiye ayarlar.</summary>
        public static void GirisYapGarson(Garson garson)
        {
            if (garson == null) return;
            CurrentUser = new KullaniciOturumu
            {
                GarsonID = garson.GarsonID,
                AdSoyad = garson.AdSoyad,
                Patron = false
            };
            AktifGarson = garson;
            SaveLastGarsonId(garson.GarsonID);
        }

        /// <summary>Patron girişi: yönetim ekranları açılır; seçili aktif garson korunur.</summary>
        public static void GirisYapPatron()
        {
            CurrentUser = new KullaniciOturumu
            {
                GarsonID = null,
                AdSoyad = "Patron",
                Patron = true
            };
        }

        public static void Cikis()
        {
            CurrentUser = null;
            AktifGarson = null;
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
