using System.Drawing;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Models
{
    /// <summary>
    /// 10 tablonun form yapılandırmaları.
    /// Tüm liste / ekle / güncelle / sil çağrıları veritabanındaki stored procedure'lere bağlanır.
    /// </summary>
    public static class TableConfigs
    {
        public static CrudConfig Kategoriler()
        {
            return new CrudConfig
            {
                Title = "Kategoriler",
                Subtitle = "Menü kategorileri · 4 stored procedure ile CRUD",
                Glyph = Glyph.Tag,
                ListSp = "sp_Kategoriler_Listele",
                AddSp = "sp_Kategoriler_Ekle",
                UpdateSp = "sp_Kategoriler_Guncelle",
                DeleteSp = "sp_Kategoriler_Sil",
                IdColumn = "KategoriID",
                IdParam = "@KategoriID",
                HiddenColumns = new[] { "KategoriID" },
                SearchParam = "@Arama",
                ShowAllParam = "@SadeceAktif",
                ShowAllText = "Sadece aktif kategoriler",
                InfoText = "Kategori adı benzersizdir. Bağlı menüsü olan kategori silinemez; önce menüleri taşıyın veya silin.",
                Fields =
                {
                    new FieldDef { Name = "KategoriAdi", Label = "Kategori Adı", Param = "@KategoriAdi", Required = true, MaxLength = 60 },
                    new FieldDef { Name = "Aciklama", Label = "Açıklama", Param = "@Aciklama", MaxLength = 250 },
                    new FieldDef { Name = "AktifMi", Label = "Aktif", Param = "@AktifMi", Kind = FieldKind.Bool }
                }
            };
        }

        public static CrudConfig Menuler()
        {
            return new CrudConfig
            {
                Title = "Menüler",
                Subtitle = "Satıştaki yemek ve içecekler · trigger'lı tablo",
                Glyph = Glyph.List,
                ListSp = "sp_Menuler_Listele",
                AddSp = "sp_Menuler_Ekle",
                UpdateSp = "sp_Menuler_Guncelle",
                DeleteSp = "sp_Menuler_Sil",
                IdColumn = "MenuID",
                IdParam = "@MenuID",
                HiddenColumns = new[] { "MenuID", "KategoriID" },
                SearchParam = "@Arama",
                ShowAllParam = "@SadeceAktif",
                ShowAllText = "Sadece satıştaki menüler",
                Filter = new FilterDef
                {
                    Label = "Kategori:",
                    Param = "@KategoriID",
                    LookupSp = "sp_Kategoriler_Listele",
                    LookupValue = "KategoriID",
                    LookupDisplay = new[] { "KategoriAdi" }
                },
                TriggerLogTable = "Menuler",
                TriggerInfo = "trg_Menuler_Insert / Update / Delete → her işlem IslemLoglari'na yazılır. Fiyat ve ad kuralı trigger + SP ile korunur.",
                TriggerActions =
                {
                    new TriggerActionDef
                    {
                        Text = "Siparişi Olan Menüyü Sil (Test)",
                        Glyph = Glyph.Warning,
                        Color = Theme.Red,
                        Tip = "Sipariş geçmişi olan bir menüyü silmeyi dener; iş kuralının engellediğini gösterir.",
                        Kind = TriggerActionKind.DeleteMenuWithOrdersTest
                    }
                },
                InfoText = "Fiyat 0'dan büyük olmalıdır. Siparişi olan menü silinemez; satıştan kaldırmak için pasife alın.",
                Fields =
                {
                    new FieldDef
                    {
                        Name = "KategoriID", Label = "Kategori", Param = "@KategoriID", Kind = FieldKind.Lookup, Required = true,
                        LookupSp = "sp_Kategoriler_Listele", LookupValue = "KategoriID", LookupDisplay = new[] { "KategoriAdi" }
                    },
                    new FieldDef { Name = "MenuAdi", Label = "Menü Adı", Param = "@MenuAdi", Required = true, MaxLength = 100 },
                    new FieldDef { Name = "Fiyat", Label = "Fiyat (₺)", Param = "@Fiyat", Kind = FieldKind.Decimal, Required = true },
                    new FieldDef { Name = "Aciklama", Label = "Açıklama", Param = "@Aciklama", MaxLength = 300 },
                    new FieldDef { Name = "HazirlamaSuresiDk", Label = "Hazırlama Süresi (dk)", Param = "@HazirlamaSuresiDk", Kind = FieldKind.Integer },
                    new FieldDef { Name = "AktifMi", Label = "Satışta", Param = "@AktifMi", Kind = FieldKind.Bool }
                }
            };
        }

        public static CrudConfig Musteriler()
        {
            return new CrudConfig
            {
                Title = "Müşteriler",
                Subtitle = "Müşteri kartları · INSTEAD OF DELETE (soft delete)",
                Glyph = Glyph.People,
                ListSp = "sp_Musteriler_Listele",
                AddSp = "sp_Musteriler_Ekle",
                UpdateSp = "sp_Musteriler_Guncelle",
                DeleteSp = "sp_Musteriler_Sil",
                IdColumn = "MusteriID",
                IdParam = "@MusteriID",
                HiddenColumns = new[] { "MusteriID", "AdSoyad" },
                SearchParam = "@Arama",
                ShowAllParam = "@SadeceAktif",
                ShowAllText = "Sadece aktif müşteriler",
                TriggerLogTable = "Musteriler",
                TriggerInfo = "trg_Musteriler_InsteadOf_Delete → fiziksel silme yerine ad/telefon maskelenir, SilindiMi = 1 yapılır ve işlem loglanır.",
                TriggerActions =
                {
                    new TriggerActionDef
                    {
                        Text = "Seçiliyi Soft Delete Et",
                        Glyph = Glyph.Delete,
                        Color = Theme.Red,
                        Tip = "INSTEAD OF DELETE trigger'ını çalıştırır: kayıt fiziksel silinmez, maskelenir.",
                        Kind = TriggerActionKind.SoftDeleteSelected
                    }
                },
                InfoText = "Müşteri silindiğinde fiziksel silme yapılmaz. Geçmiş adisyonlar korunur; kayıt maskelenerek pasife alınır.",
                DeleteSuccessText = "Müşteri soft-delete edildi; fiziksel silme yapılmadı.",
                Fields =
                {
                    new FieldDef { Name = "Ad", Label = "Ad", Param = "@Ad", Required = true, MaxLength = 50 },
                    new FieldDef { Name = "Soyad", Label = "Soyad", Param = "@Soyad", Required = true, MaxLength = 50 },
                    new FieldDef { Name = "Telefon", Label = "Telefon", Param = "@Telefon", Required = true, MaxLength = 15 },
                    new FieldDef { Name = "Email", Label = "E-posta", Param = "@Email", MaxLength = 120 },
                    new FieldDef { Name = "Adres", Label = "Adres", Param = "@Adres", MaxLength = 250 },
                    new FieldDef { Name = "AktifMi", Label = "Aktif", Param = "@AktifMi", Kind = FieldKind.Bool }
                }
            };
        }

        public static CrudConfig Tedarikciler()
        {
            return new CrudConfig
            {
                Title = "Tedarikçiler",
                Subtitle = "Malzeme ve ürün sağlayan firmalar",
                Glyph = Glyph.Shop,
                ListSp = "sp_Tedarikciler_Listele",
                AddSp = "sp_Tedarikciler_Ekle",
                UpdateSp = "sp_Tedarikciler_Guncelle",
                DeleteSp = "sp_Tedarikciler_Sil",
                IdColumn = "TedarikciID",
                IdParam = "@TedarikciID",
                HiddenColumns = new[] { "TedarikciID" },
                SearchParam = "@Arama",
                ShowAllParam = "@SadeceAktif",
                ShowAllText = "Sadece aktif tedarikçiler",
                InfoText = "Firma adı benzersizdir. Bağlı tedarikçi–menü fiyat kaydı varsa tedarikçi silinemez.",
                Fields =
                {
                    new FieldDef { Name = "FirmaAdi", Label = "Firma Adı", Param = "@FirmaAdi", Required = true, MaxLength = 120 },
                    new FieldDef { Name = "YetkiliKisi", Label = "Yetkili Kişi", Param = "@YetkiliKisi", MaxLength = 100 },
                    new FieldDef { Name = "Telefon", Label = "Telefon", Param = "@Telefon", MaxLength = 15 },
                    new FieldDef { Name = "Email", Label = "E-posta", Param = "@Email", MaxLength = 120 },
                    new FieldDef { Name = "Adres", Label = "Adres", Param = "@Adres", MaxLength = 250 },
                    new FieldDef { Name = "VergiNo", Label = "Vergi No", Param = "@VergiNo", MaxLength = 11 },
                    new FieldDef { Name = "AktifMi", Label = "Aktif", Param = "@AktifMi", Kind = FieldKind.Bool }
                }
            };
        }

        public static CrudConfig Masalar()
        {
            return new CrudConfig
            {
                Title = "Masalar",
                Subtitle = "Salon, bahçe ve teras masaları",
                Glyph = Glyph.Home,
                ListSp = "sp_Masalar_Listele",
                AddSp = "sp_Masalar_Ekle",
                UpdateSp = "sp_Masalar_Guncelle",
                DeleteSp = "sp_Masalar_Sil",
                IdColumn = "MasaID",
                IdParam = "@MasaID",
                HiddenColumns = new[] { "MasaID", "RezerveMi" },
                ShowAllParam = "@SadeceAktif",
                ShowAllText = "Sadece aktif masalar",
                Filter = new FilterDef
                {
                    Label = "Bölüm:",
                    Param = "@Bolum",
                    Choices = new[] { "Salon", "Bahçe", "Teras" }
                },
                InfoText = "Kapasite 1 ile 30 arasındadır. Adisyonu olan masa silinemez; kullanım dışı bırakmak için pasife alın.",
                Fields =
                {
                    new FieldDef { Name = "MasaNo", Label = "Masa No", Param = "@MasaNo", Required = true, MaxLength = 10 },
                    new FieldDef { Name = "Kapasite", Label = "Kapasite", Param = "@Kapasite", Kind = FieldKind.Integer, Required = true },
                    new FieldDef { Name = "Bolum", Label = "Bölüm", Param = "@Bolum", Required = true, MaxLength = 40 },
                    new FieldDef { Name = "AktifMi", Label = "Aktif", Param = "@AktifMi", Kind = FieldKind.Bool }
                }
            };
        }

        public static CrudConfig Adisyonlar()
        {
            return new CrudConfig
            {
                Title = "Adisyonlar",
                Subtitle = "Masa hesapları · trigger'lı tablo",
                Glyph = Glyph.Cart,
                ListSp = "sp_Adisyonlar_Listele",
                AddSp = "sp_Adisyonlar_Ekle",
                UpdateSp = "sp_Adisyonlar_Guncelle",
                DeleteSp = "sp_Adisyonlar_Sil",
                IdColumn = "AdisyonID",
                IdParam = "@AdisyonID",
                HiddenColumns = new[] { "AdisyonID", "MasaID", "MusteriID", "UrunCesidi" },
                Filter = new FilterDef
                {
                    Label = "Durum:",
                    Param = "@Durum",
                    Choices = new[] { "Acik", "Kapali", "Iptal" }
                },
                TriggerLogTable = "Adisyonlar",
                TriggerInfo = "trg_Adisyonlar_Insert / Update / Delete → pasif masaya açma, masa taşıma ve kapalı adisyonu yeniden açma engellenir; tüm işlemler loglanır.",
                TriggerActions =
                {
                    new TriggerActionDef
                    {
                        Text = "Seçili Adisyonu Kapat",
                        Glyph = Glyph.Check,
                        Color = Theme.Green,
                        Tip = "Seçili adisyonu Kapali durumuna geçirir; trigger güncelleme logu yazar.",
                        Kind = TriggerActionKind.CloseSelectedAdisyon
                    },
                    new TriggerActionDef
                    {
                        Text = "Kapalıyı Yeniden Aç (Test)",
                        Glyph = Glyph.Warning,
                        Color = Theme.Red,
                        Tip = "Kapalı bir adisyonu yeniden açmayı dener; iş kuralının engellediğini gösterir.",
                        Kind = TriggerActionKind.ReopenClosedAdisyonTest
                    },
                    new TriggerActionDef
                    {
                        Text = "Kapalıya Sipariş Ekle (Test)",
                        Glyph = Glyph.Flash,
                        Color = Theme.Red,
                        Tip = "Kapalı adisyona sipariş eklemeyi dener; trigger'ın engellediğini gösterir.",
                        Kind = TriggerActionKind.AddToClosedAdisyonTest
                    }
                },
                InfoText = "Bir masada aynı anda tek açık adisyon olabilir. Kapalı adisyon yeniden açılamaz ve başka masaya taşınamaz.",
                Fields =
                {
                    new FieldDef
                    {
                        Name = "MasaID", Label = "Masa", Param = "@MasaID", Kind = FieldKind.Lookup, Required = true,
                        LookupSp = "sp_Masalar_Listele", LookupValue = "MasaID", LookupDisplay = new[] { "MasaNo", "Bolum" }
                    },
                    new FieldDef
                    {
                        Name = "MusteriID", Label = "Müşteri (opsiyonel)", Param = "@MusteriID", Kind = FieldKind.Lookup,
                        LookupSp = "sp_Musteriler_Listele", LookupValue = "MusteriID", LookupDisplay = new[] { "AdSoyad", "Telefon" }
                    },
                    new FieldDef { Name = "IndirimOrani", Label = "İndirim Oranı (%)", Param = "@IndirimOrani", Kind = FieldKind.Decimal },
                    new FieldDef
                    {
                        Name = "Durum", Label = "Durum", Param = "@Durum", Kind = FieldKind.Choice, Required = true,
                        Choices = new[] { "Acik", "Kapali", "Iptal" }, InAdd = false, InUpdate = true
                    },
                    new FieldDef { Name = "Aciklama", Label = "Açıklama", Param = "@Aciklama", MaxLength = 250 }
                }
            };
        }

        public static CrudConfig Siparisler()
        {
            return new CrudConfig
            {
                Title = "Siparişler",
                Subtitle = "Adisyon satırları · trigger'lı tablo",
                Glyph = Glyph.Document,
                ListSp = "sp_Siparisler_Listele",
                AddSp = "sp_Siparisler_Ekle",
                UpdateSp = "sp_Siparisler_Guncelle",
                DeleteSp = "sp_Siparisler_Sil",
                IdColumn = "SiparisID",
                IdParam = "@SiparisID",
                HiddenColumns = new[] { "SiparisID", "AdisyonID", "MasaID", "MenuID", "GarsonID" },
                Filter = new FilterDef
                {
                    Label = "Durum:",
                    Param = "@Durum",
                    Choices = new[] { "Hazirlaniyor", "ServisEdildi", "Iptal" }
                },
                TriggerLogTable = "Siparisler",
                TriggerInfo = "trg_Siparisler_Insert / Update / Delete → kapalı adisyona ekleme/değiştirme engellenir, adisyon taşıma yasaktır; tüm işlemler loglanır.",
                TriggerActions =
                {
                    new TriggerActionDef
                    {
                        Text = "Kapalı Siparişi Güncelle (Test)",
                        Glyph = Glyph.Warning,
                        Color = Theme.Red,
                        Tip = "Kapalı bir adisyonun siparişini güncellemeyi dener; iş kuralının engellediğini gösterir.",
                        Kind = TriggerActionKind.UpdateClosedOrderTest
                    },
                    new TriggerActionDef
                    {
                        Text = "Kapalı Adisyona Ekle (Test)",
                        Glyph = Glyph.Flash,
                        Color = Theme.Red,
                        Tip = "Kapalı adisyona yeni sipariş eklemeyi dener; trigger'ın engellediğini gösterir.",
                        Kind = TriggerActionKind.AddToClosedAdisyonTest
                    }
                },
                InfoText = "Birim fiyat boş bırakılırsa menünün güncel fiyatı kullanılır. Kapalı adisyonun siparişleri değiştirilemez.",
                Fields =
                {
                    new FieldDef
                    {
                        Name = "AdisyonID", Label = "Adisyon", Param = "@AdisyonID", Kind = FieldKind.Lookup, Required = true, InUpdate = false,
                        LookupSp = "sp_Adisyonlar_Listele", LookupValue = "AdisyonID", LookupDisplay = new[] { "AdisyonNo", "MasaNo", "Durum" }
                    },
                    new FieldDef
                    {
                        Name = "MenuID", Label = "Menü", Param = "@MenuID", Kind = FieldKind.Lookup, Required = true, InUpdate = false,
                        LookupSp = "sp_Menuler_Listele", LookupValue = "MenuID", LookupDisplay = new[] { "MenuAdi", "Fiyat" }
                    },
                    new FieldDef { Name = "Adet", Label = "Adet", Param = "@Adet", Kind = FieldKind.Integer, Required = true },
                    new FieldDef
                    {
                        Name = "BirimFiyat", Label = "Birim Fiyat (₺)", Param = "@BirimFiyat", Kind = FieldKind.Decimal,
                        RequiredForUpdate = true
                    },
                    new FieldDef
                    {
                        Name = "Durum", Label = "Durum", Param = "@Durum", Kind = FieldKind.Choice, Required = true,
                        Choices = new[] { "Hazirlaniyor", "ServisEdildi", "Iptal" }
                    },
                    new FieldDef { Name = "Notlar", Label = "Notlar", Param = "@Notlar", MaxLength = 200 }
                }
            };
        }

        public static CrudConfig TedarikciMenuler()
        {
            return new CrudConfig
            {
                Title = "Tedarikçi Menüleri",
                Subtitle = "N:N ilişki · tedarik fiyatı ve süresi",
                Glyph = Glyph.Link,
                ListSp = "sp_TedarikciMenuler_Listele",
                AddSp = "sp_TedarikciMenuler_Ekle",
                UpdateSp = "sp_TedarikciMenuler_Guncelle",
                DeleteSp = "sp_TedarikciMenuler_Sil",
                KeyColumns = new[] { "TedarikciID", "MenuID" },
                KeyParams = new[] { "@TedarikciID", "@MenuID" },
                HiddenColumns = new[] { "TedarikciID", "MenuID" },
                Filter = new FilterDef
                {
                    Label = "Tedarikçi:",
                    Param = "@TedarikciID",
                    LookupSp = "sp_Tedarikciler_Listele",
                    LookupValue = "TedarikciID",
                    LookupDisplay = new[] { "FirmaAdi" }
                },
                InfoText = "Birleşik anahtar (Tedarikçi + Menü). Aynı çift ikinci kez eklenemez; tedarik fiyatı ve süresi bu ilişkiye bağlıdır.",
                Fields =
                {
                    new FieldDef
                    {
                        Name = "TedarikciID", Label = "Tedarikçi", Param = "@TedarikciID", Kind = FieldKind.Lookup, Required = true, InUpdate = false,
                        LookupSp = "sp_Tedarikciler_Listele", LookupValue = "TedarikciID", LookupDisplay = new[] { "FirmaAdi" }
                    },
                    new FieldDef
                    {
                        Name = "MenuID", Label = "Menü", Param = "@MenuID", Kind = FieldKind.Lookup, Required = true, InUpdate = false,
                        LookupSp = "sp_Menuler_Listele", LookupValue = "MenuID", LookupDisplay = new[] { "MenuAdi", "Fiyat" }
                    },
                    new FieldDef { Name = "TedarikFiyati", Label = "Tedarik Fiyatı (₺)", Param = "@TedarikFiyati", Kind = FieldKind.Decimal, Required = true },
                    new FieldDef { Name = "TedarikSuresiGun", Label = "Tedarik Süresi (gün)", Param = "@TedarikSuresiGun", Kind = FieldKind.Integer }
                }
            };
        }

        public static CrudConfig IslemLoglari()
        {
            return new CrudConfig
            {
                Title = "İşlem Günlükleri",
                Subtitle = "Trigger denetim kayıtları · audit",
                Glyph = Glyph.History,
                ListSp = "sp_IslemLoglari_Listele",
                AddSp = "sp_IslemLoglari_Ekle",
                UpdateSp = "sp_IslemLoglari_Guncelle",
                DeleteSp = "sp_IslemLoglari_Sil",
                IdColumn = "LogID",
                IdParam = "@LogID",
                HiddenColumns = new[] { "LogID" },
                Filter = new FilterDef
                {
                    Label = "İşlem:",
                    Param = "@IslemTuru",
                    Choices = new[] { "INSERT", "UPDATE", "DELETE" }
                },
                InfoText = "Bu tablo trigger'lar tarafından otomatik doldurulur. Güncelleme yalnızca Açıklama alanında yapılabilir.",
                Fields =
                {
                    new FieldDef { Name = "TabloAdi", Label = "Tablo Adı", Param = "@TabloAdi", Required = true, MaxLength = 128, InUpdate = false },
                    new FieldDef
                    {
                        Name = "IslemTuru", Label = "İşlem Türü", Param = "@IslemTuru", Kind = FieldKind.Choice, Required = true,
                        Choices = new[] { "INSERT", "UPDATE", "DELETE" }, InUpdate = false
                    },
                    new FieldDef { Name = "KayitID", Label = "Kayıt ID", Param = "@KayitID", Kind = FieldKind.Integer, InUpdate = false },
                    new FieldDef { Name = "Aciklama", Label = "Açıklama", Param = "@Aciklama", MaxLength = 400 }
                }
            };
        }

        public static CrudConfig Garsonlar()
        {
            return new CrudConfig
            {
                Title = "Garsonlar",
                Subtitle = "Sipariş alan personel · giriş şifreleri ve ayın çalışanı bu tablodan yönetilir",
                Glyph = Glyph.Contact,
                ListSp = "sp_Garsonlar_Listele",
                AddSp = "sp_Garsonlar_Ekle",
                UpdateSp = "sp_Garsonlar_Guncelle",
                DeleteSp = "sp_Garsonlar_Sil",
                IdColumn = "GarsonID",
                IdParam = "@GarsonID",
                HiddenColumns = new[] { "GarsonID" },
                SearchParam = "@Arama",
                ShowAllParam = "@SadeceAktif",
                ShowAllText = "Sadece aktif garsonlar",
                InfoText = "Siparişi alan garson her siparişte kaydedilir. Giriş şifresi SHA-256 özeti olarak saklanır; eklerken boş bırakılırsa 1234 olur, güncellemede boş bırakılırsa mevcut şifre korunur. Geçmiş siparişi olan garson silinemez; işten ayrılan garsonu pasife alın. Ayın çalışanı raporu patron modundadır.",
                Fields =
                {
                    new FieldDef { Name = "AdSoyad", Label = "Ad Soyad", Param = "@AdSoyad", Required = true, MaxLength = 60 },
                    new FieldDef
                    {
                        Name = "Sifre",
                        Label = "Şifre (boş: eklerde 1234, güncellemede değişmez)",
                        Param = "@Sifre",
                        Password = true,
                        MaxLength = 60
                    },
                    new FieldDef { Name = "AktifMi", Label = "Aktif (çalışıyor)", Param = "@AktifMi", Kind = FieldKind.Bool }
                }
            };
        }
    }
}
