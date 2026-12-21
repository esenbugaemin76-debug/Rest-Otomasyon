using System;
using System.Collections.Generic;
using System.Drawing;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>
    /// Uygulama açılışında kullanıcı (ad soyad) ve şifre soran giriş ekranı.
    /// Personel: Garsonlar tablosundaki ad + SHA-256 özetiyle doğrulanan şifre (başlangıç 1234).
    /// Patron  : kullanıcı olarak "Patron" seçilir, şifre App.config > PatronSifresi (varsayılan 1234).
    /// Giriş başarılı olunca Session.CurrentUser dolar; işlem günlükleri bu adla tutulur.
    /// </summary>
    public class LoginForm : Form
    {
        private readonly ComboBox _cmbAd;
        private readonly TextBox _txtSifre;
        private readonly Label _lblHata;
        private readonly bool _patronSecili;

        public LoginForm(bool patronSecili = false)
        {
            _patronSecili = patronSecili;

            Text = "Giriş - Restoran Otomasyonu";
            ClientSize = new Size(860, 540);
            FormBorderStyle = FormBorderStyle.FixedSingle;
            StartPosition = FormStartPosition.CenterScreen;
            MaximizeBox = false;
            Theme.Apply(this);

            // ---- Sol marka paneli ----
            var brand = new Panel { Dock = DockStyle.Left, Width = 330, BackColor = Theme.Burgundy };
            brand.Controls.Add(new Panel { Dock = DockStyle.Right, Width = 4, BackColor = Theme.Gold });

            brand.Controls.Add(new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Shop, Theme.Gold, 64),
                Size = new Size(72, 72),
                Location = new Point(34, 44),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            });
            brand.Controls.Add(new Label
            {
                Text = "Restoran",
                Font = new Font("Segoe UI Semibold", 28f),
                ForeColor = Color.White,
                AutoSize = true,
                Location = new Point(36, 128),
                BackColor = Color.Transparent
            });
            brand.Controls.Add(new Label
            {
                Text = "Otomasyonu",
                Font = new Font("Segoe UI Semibold", 28f),
                ForeColor = Theme.Gold,
                AutoSize = true,
                Location = new Point(36, 176),
                BackColor = Color.Transparent
            });
            brand.Controls.Add(new Label
            {
                Text = "Satış · Masa · Sipariş · Personel",
                Font = new Font("Segoe UI", 10.5f),
                ForeColor = Color.FromArgb(245, 214, 160),
                AutoSize = true,
                Location = new Point(38, 238),
                BackColor = Color.Transparent
            });
            brand.Controls.Add(new Panel { Location = new Point(38, 274), Size = new Size(70, 3), BackColor = Theme.Gold });

            string[] features =
            {
                "Masa kartlarıyla hızlı sipariş ve teslim takibi",
                "Kırmızı = dolu, sarı = rezerve, yeşil = boş masa",
                "Ayın çalışanı ve yönetim paneli (patron)",
                "Kim, ne zaman, ne yaptı? — kullanıcı bazlı günlük"
            };
            for (int i = 0; i < features.Length; i++)
            {
                brand.Controls.Add(new PictureBox
                {
                    Image = Theme.GlyphImage(Glyph.Check, Theme.Gold, 16),
                    Size = new Size(18, 18),
                    Location = new Point(38, 302 + i * 36),
                    SizeMode = PictureBoxSizeMode.CenterImage,
                    BackColor = Color.Transparent
                });
                brand.Controls.Add(new Label
                {
                    Text = features[i],
                    Font = new Font("Segoe UI", 9.5f),
                    ForeColor = Color.FromArgb(250, 236, 214),
                    AutoSize = false,
                    Size = new Size(244, 34),
                    Location = new Point(64, 300 + i * 36),
                    BackColor = Color.Transparent
                });
            }
            brand.Controls.Add(new Label
            {
                Text = "v2.1 · WinForms / .NET Framework 4.8",
                Font = Theme.Small,
                ForeColor = Color.FromArgb(214, 184, 151),
                AutoSize = true,
                Location = new Point(38, 492),
                BackColor = Color.Transparent
            });

            // ---- Sağ giriş paneli ----
            var right = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Cream };

            right.Controls.Add(new Label
            {
                Text = "Hoş geldiniz",
                Font = new Font("Segoe UI Semibold", 23f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(48, 40),
                BackColor = Color.Transparent
            });
            right.Controls.Add(new Label
            {
                Text = "Devam etmek için kullanıcıyı seçin ve şifrenizi girin.",
                Font = Theme.Base,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(50, 90),
                BackColor = Color.Transparent
            });

            Label lblKullanici = Theme.FieldLabel("Kullanıcı (ad soyad)", 420);
            lblKullanici.Location = new Point(50, 138);
            right.Controls.Add(lblKullanici);

            _cmbAd = new ComboBox
            {
                Location = new Point(50, 166),
                Width = 420,
                Font = new Font("Segoe UI Semibold", 12.5f),
                FlatStyle = FlatStyle.Flat,
                DropDownStyle = ComboBoxStyle.DropDown,
                AutoCompleteMode = AutoCompleteMode.SuggestAppend,
                AutoCompleteSource = AutoCompleteSource.ListItems,
                MaxLength = 60,
                MaxDropDownItems = 10
            };
            _cmbAd.TextChanged += delegate { ClearError(); };

            Label lblSifre = Theme.FieldLabel("Şifre", 420);
            lblSifre.Location = new Point(50, 212);
            right.Controls.Add(lblSifre);

            _txtSifre = new TextBox
            {
                Location = new Point(50, 240),
                Width = 420,
                Font = new Font("Segoe UI", 13f),
                BorderStyle = BorderStyle.FixedSingle,
                UseSystemPasswordChar = true,
                MaxLength = 60
            };
            _txtSifre.TextChanged += delegate { ClearError(); };

            _lblHata = new Label
            {
                Location = new Point(50, 290),
                AutoSize = true,
                MaximumSize = new Size(420, 0),
                ForeColor = Theme.Red,
                Font = Theme.SemiBold,
                Text = string.Empty,
                BackColor = Color.Transparent
            };

            var btnGiris = Theme.MakeButton("Giriş Yap", Glyph.Lock, Theme.Green,
                "Ad ve şifreyi doğrular, uygulamaya girer.", null, 198, 46);
            btnGiris.Location = new Point(50, 322);
            btnGiris.Margin = new Padding(0);
            btnGiris.Font = new Font("Segoe UI Semibold", 11f);
            btnGiris.Click += delegate { TryLogin(); };

            var btnCikis = Theme.MakeButton("Çıkış", Glyph.Cancel, Theme.Gray,
                "Uygulamadan çıkar.", null, 122, 46);
            btnCikis.Location = new Point(258, 322);
            btnCikis.Margin = new Padding(0);
            btnCikis.Click += delegate
            {
                DialogResult = DialogResult.Cancel;
                Close();
            };

            var info = new RoundedPanel
            {
                Location = new Point(50, 388),
                Size = new Size(420, 112),
                Radius = 10,
                BackColor = Color.FromArgb(255, 246, 224),
                BorderColor = Color.FromArgb(240, 214, 160)
            };
            info.Controls.Add(new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Info, Theme.GoldDark, 20),
                Size = new Size(22, 22),
                Location = new Point(14, 13),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            });
            info.Controls.Add(new Label
            {
                Text = "Personelin ilk şifresi: 1234",
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(42, 12),
                BackColor = Color.Transparent
            });
            info.Controls.Add(new Label
            {
                Text = "Personel şifreleri: Patron > Yönetim Paneli > Garsonlar.\r\nPatron girişi: kullanıcı olarak \"Patron\" seçin (şifre App.config'de).",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = false,
                Size = new Size(368, 40),
                Location = new Point(42, 38),
                BackColor = Color.Transparent
            });
            info.Controls.Add(new Label
            {
                Text = "Giriş yapan kişinin adı işlem günlüklerine kaydedilir.",
                Font = Theme.Small,
                ForeColor = Theme.GreenText,
                AutoSize = true,
                Location = new Point(42, 84),
                BackColor = Color.Transparent
            });

            right.Controls.Add(_cmbAd);
            right.Controls.Add(_txtSifre);
            right.Controls.Add(_lblHata);
            right.Controls.Add(btnGiris);
            right.Controls.Add(btnCikis);
            right.Controls.Add(info);

            Controls.Add(right);
            Controls.Add(brand);

            AcceptButton = btnGiris;
            CancelButton = btnCikis;

            Load += delegate { LoadKullanicilar(); };
            Shown += delegate
            {
                if (_patronSecili)
                {
                    _cmbAd.Text = "Patron";
                    _txtSifre.Focus();
                }
                else if (_cmbAd.Text.Length > 0)
                {
                    _txtSifre.Focus();
                }
                else
                {
                    _cmbAd.Focus();
                }
            };
        }

        private void LoadKullanicilar()
        {
            _cmbAd.Items.Clear();
            _cmbAd.Items.Add("Patron");

            string onerilen = null;
            try
            {
                List<Garson> garsonlar = PosRepository.Garsonlar(true);
                int sonId = Session.LoadLastGarsonId();
                foreach (Garson g in garsonlar)
                {
                    _cmbAd.Items.Add(g.AdSoyad);
                    if (g.GarsonID == sonId) onerilen = g.AdSoyad;
                }
                if (onerilen == null && garsonlar.Count > 0) onerilen = garsonlar[0].AdSoyad;
            }
            catch (Exception ex)
            {
                _lblHata.Text = "Personel listesi yüklenemedi (patron girişi denenebilir):\r\n" + ex.Message;
            }

            if (_patronSecili)
            {
                _cmbAd.Text = "Patron";
            }
            else if (!string.IsNullOrEmpty(onerilen))
            {
                _cmbAd.Text = onerilen;
            }
            else
            {
                _cmbAd.SelectedIndex = 0;
            }
        }

        private void ClearError()
        {
            if (_lblHata != null && !_lblHata.Text.StartsWith("Personel listesi", StringComparison.Ordinal))
            {
                _lblHata.Text = string.Empty;
            }
        }

        private void Hata(string mesaj)
        {
            _lblHata.Text = mesaj;
        }

        private void TryLogin()
        {
            string ad = (_cmbAd.Text ?? string.Empty).Trim();
            string sifre = _txtSifre.Text ?? string.Empty;

            if (ad.Length == 0)
            {
                Hata("Lütfen kullanıcı adını seçin veya yazın.");
                _cmbAd.Focus();
                return;
            }
            if (sifre.Length == 0)
            {
                Hata("Lütfen şifrenizi girin.");
                _txtSifre.Focus();
                return;
            }

            try
            {
                if (string.Equals(ad, "Patron", StringComparison.OrdinalIgnoreCase))
                {
                    if (Session.PatronSifresiDogru(sifre))
                    {
                        Session.GirisYapPatron();
                        Basarili();
                        return;
                    }
                    Hata("Patron şifresi hatalı. Tekrar deneyin.");
                    _txtSifre.SelectAll();
                    _txtSifre.Focus();
                    return;
                }

                int garsonId;
                string adSoyadDonen, mesaj;
                if (PosRepository.Dogrula(ad, sifre, out garsonId, out adSoyadDonen, out mesaj))
                {
                    Session.GirisYapGarson(new Garson
                    {
                        GarsonID = garsonId,
                        AdSoyad = adSoyadDonen,
                        AktifMi = true
                    });
                    Basarili();
                    return;
                }

                Hata(mesaj);
                _txtSifre.SelectAll();
                _txtSifre.Focus();
            }
            catch (Exception ex)
            {
                Hata("Veritabanına ulaşılamadı: " + ex.Message);
            }
        }

        private void Basarili()
        {
            DialogResult = DialogResult.OK;
            Close();
        }
    }
}
