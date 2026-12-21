using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.Forms;
using RestoranOtomasyonApp.Models;

namespace RestoranOtomasyonApp.UI
{
    /// <summary>
    /// Garson ana ekranı (POS tarzı): her masa için tek kart.
    /// Kartta masa dolu/boş durumu, siparişlerin teslim edilip edilmediği, sipariş zamanı,
    /// tutar ve siparişi alan garson görünür. Karta tıklanınca MasaSiparisForm açılır.
    /// Yönetim Paneli ve Ayın Çalışanı yalnızca patron modunda (şifre ile) erişilebilir.
    /// </summary>
    public class MainForm : Form
    {
        private const int CardW = 244;
        private const int CardH = 168;
        private const int GapX = 14;
        private const int GapY = 12;
        private const int SectionHeaderH = 30;
        private const int RightWidth = 660;

        private readonly ToolTip _tip = new ToolTip { InitialDelay = 250, AutoPopDelay = 12000 };

        private ComboBox _cmbGarson;
        private Panel _patronHost;
        private FlowLayoutPanel _scroll;
        private ToolStripStatusLabel _status;
        private ToolStripStatusLabel _statusSag;

        private Label _chipBos;
        private Label _chipDolu;
        private Label _chipBekleyen;
        private Label _chipTutar;

        private readonly List<MasaBolum> _bolumler = new List<MasaBolum>();
        private List<MasaOzet> _masalar = new List<MasaOzet>();
        private bool _garsonYukleniyor;
        private bool _ilkYukleme = true;

        private class MasaBolum
        {
            public Panel Panel;
            public Label Info;
            public FlowLayoutPanel Flow;
            public int Adet;
        }

        public MainForm()
        {
            BuildUi();
            Load += delegate
            {
                GarsonlariYukle();
                LoadMasalar();
                _ilkYukleme = false;
            };
            KeyDown += delegate(object sender, KeyEventArgs e)
            {
                if (e.KeyCode == Keys.F5)
                {
                    LoadMasalar();
                    e.Handled = true;
                }
            };
        }

        // =============================================================
        //  ARAYÜZ
        // =============================================================
        private void BuildUi()
        {
            Text = "Restoran Otomasyonu - Masa Ekranı";
            Size = new Size(1380, 880);
            MinimumSize = new Size(1180, 720);
            StartPosition = FormStartPosition.CenterScreen;
            KeyPreview = true;
            Theme.Apply(this);

            var page = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 4,
                Padding = new Padding(0)
            };
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 96));
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 64));
            page.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 26));

            page.Controls.Add(BuildHeader(), 0, 0);
            page.Controls.Add(BuildChips(), 0, 1);
            page.Controls.Add(BuildMasaArea(), 0, 2);
            page.Controls.Add(BuildStatusBar(), 0, 3);

            Controls.Add(page);
        }

        private Control BuildHeader()
        {
            var header = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Burgundy };

            // Sağ blok: aktif garson + patron işlemleri (iki satır)
            var right = new Panel { Dock = DockStyle.Right, Width = RightWidth, BackColor = Color.Transparent };
            var rightLayout = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 2,
                Padding = new Padding(0),
                BackColor = Color.Transparent
            };
            rightLayout.RowStyles.Add(new RowStyle(SizeType.Absolute, 46));
            rightLayout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            // satır 1: aktif garson seçimi
            var garsonRow = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
            var lblGarson = new Label
            {
                Text = "Aktif Garson:",
                Font = Theme.SemiBold,
                ForeColor = Color.FromArgb(240, 214, 160),
                AutoSize = true,
                Location = new Point(0, 14),
                BackColor = Color.Transparent
            };
            _cmbGarson = new ComboBox
            {
                Location = new Point(104, 7),
                Width = 214,
                DropDownStyle = ComboBoxStyle.DropDownList,
                Font = new Font("Segoe UI Semibold", 11f),
                FlatStyle = FlatStyle.Flat,
                MaxDropDownItems = 12
            };
            _cmbGarson.SelectedIndexChanged += delegate
            {
                if (_garsonYukleniyor) return;
                AktifGarsonuUygula(true);
            };
            _tip.SetToolTip(_cmbGarson,
                "Siparişi alan garson. Bu ekranda eklenen her sipariş seçili garson adına kaydedilir.\r\nSeçim hatırlanır.");

            Button btnYenile = Theme.MakeButton("Yenile", Glyph.Refresh, Theme.Gray,
                "Masa durumlarını yeniler (F5).", _tip, 104, 34);
            btnYenile.Location = new Point(324, 6);
            btnYenile.Margin = new Padding(0);
            btnYenile.Click += delegate { LoadMasalar(); };

            garsonRow.Controls.Add(_cmbGarson);
            garsonRow.Controls.Add(lblGarson);
            garsonRow.Controls.Add(btnYenile);

            // satır 2: patron girişi / patron modu butonları
            _patronHost = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };

            rightLayout.Controls.Add(garsonRow, 0, 0);
            rightLayout.Controls.Add(_patronHost, 0, 1);
            right.Controls.Add(rightLayout);

            // Sol blok: başlık
            var icon = new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Shop, Theme.Gold, 42),
                Size = new Size(54, 54),
                Location = new Point(20, 18),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            };
            var title = new Label
            {
                Text = "Masa Ekranı",
                Font = new Font("Segoe UI Semibold", 23f),
                ForeColor = Color.White,
                AutoSize = true,
                Location = new Point(86, 5),
                BackColor = Color.Transparent
            };
            var subtitle = new Label
            {
                Text = "Masaya tıklayın: sipariş, teslim ve hesap işlemleri",
                Font = new Font("Segoe UI", 9.5f),
                ForeColor = Color.FromArgb(240, 214, 160),
                AutoSize = true,
                Location = new Point(89, 48),
                BackColor = Color.Transparent
            };
            var altBilgi = new Label
            {
                Text = "Siparişi alan garson her siparişte kaydedilir",
                Font = new Font("Segoe UI", 8.5f),
                ForeColor = Color.FromArgb(214, 184, 151),
                AutoSize = true,
                Location = new Point(90, 68),
                BackColor = Color.Transparent
            };

            header.Controls.Add(right);
            header.Controls.Add(icon);
            header.Controls.Add(title);
            header.Controls.Add(subtitle);
            header.Controls.Add(altBilgi);
            header.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 3, BackColor = Theme.Gold });

            RebuildPatronButtons();
            return header;
        }

        private void RebuildPatronButtons()
        {
            _patronHost.SuspendLayout();
            _patronHost.Controls.Clear();

            if (!Session.PatronModu)
            {
                Button btnGiris = Theme.MakeButton("Patron Girişi", Glyph.Lock, Theme.GoldDark,
                    "Yönetici şifresiyle patron modunu açar; Ayın Çalışanı ve Yönetim Paneli bu modda görünür.",
                    _tip, 156, 36);
                btnGiris.Location = new Point(0, 0);
                btnGiris.Margin = new Padding(0);
                btnGiris.Click += delegate { PatronGirisi(); };

                var hint = new Label
                {
                    Text = "Ayın Çalışanı ve yönetim yalnızca patron modunda",
                    Font = Theme.Small,
                    ForeColor = Color.FromArgb(240, 214, 160),
                    AutoSize = true,
                    Location = new Point(168, 10),
                    BackColor = Color.Transparent
                };

                _patronHost.Controls.Add(btnGiris);
                _patronHost.Controls.Add(hint);
            }
            else
            {
                var badge = new Label
                {
                    Text = "PATRON MODU",
                    AutoSize = true,
                    BackColor = Theme.Gold,
                    ForeColor = Theme.BurgundyDark,
                    Font = new Font("Segoe UI Semibold", 8.5f),
                    Padding = new Padding(8, 5, 8, 5),
                    Location = new Point(0, 7)
                };

                Button btnYonetim = Theme.MakeButton("Yönetim Paneli", Glyph.Grid, Theme.BurgundyDark,
                    "Tüm tabloların yönetim ekranlarını açar (patron modu).", _tip, 150, 36);
                btnYonetim.FlatAppearance.BorderSize = 1;
                btnYonetim.FlatAppearance.BorderColor = Theme.Gold;
                btnYonetim.ForeColor = Theme.Gold;
                btnYonetim.Image = Theme.GlyphImage(Glyph.Grid, Theme.Gold, 20);
                btnYonetim.Location = new Point(112, 0);
                btnYonetim.Margin = new Padding(0);
                btnYonetim.Click += delegate { YonetimPaneliAc(); };

                Button btnAyin = Theme.MakeButton("Ayın Çalışanı", Glyph.Star, Theme.GoldDark,
                    "Seçili ayda en çok sipariş alan garsonu ve sıralamayı gösterir (patron modu).", _tip, 148, 36);
                btnAyin.Location = new Point(270, 0);
                btnAyin.Margin = new Padding(0);
                btnAyin.Click += delegate { AyinCalisaniAc(); };

                Button btnCikis = Theme.MakeButton("Patron Modunu Kapat", Glyph.Cancel, Theme.Gray,
                    "Patron modundan çıkar; yönetim ekranları gizlenir.", _tip, 210, 36);
                btnCikis.Location = new Point(426, 0);
                btnCikis.Margin = new Padding(0);
                btnCikis.Click += delegate
                {
                    Session.PatronModu = false;
                    RebuildPatronButtons();
                    SetStatus("Patron modundan çıkıldı. Yönetim ekranları gizlendi.");
                };

                _patronHost.Controls.Add(badge);
                _patronHost.Controls.Add(btnYonetim);
                _patronHost.Controls.Add(btnAyin);
                _patronHost.Controls.Add(btnCikis);
            }

            _patronHost.ResumeLayout();
        }

        private Control BuildChips()
        {
            var host = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Cream };

            var chips = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.LeftToRight,
                WrapContents = false,
                Padding = new Padding(18, 8, 18, 6),
                BackColor = Color.Transparent
            };

            chips.Controls.Add(BuildChip(Glyph.Home, "Boş masa", Theme.Muted, out _chipBos));
            chips.Controls.Add(BuildChip(Glyph.Cart, "Dolu masa", Theme.Burgundy, out _chipDolu));
            chips.Controls.Add(BuildChip(Glyph.Clock, "Bekleyen sipariş", Theme.Amber, out _chipBekleyen));
            chips.Controls.Add(BuildChip(Glyph.Chart, "Açık hesap toplamı", Theme.Green, out _chipTutar));

            host.Controls.Add(chips);
            return host;
        }

        private Control BuildChip(string glyph, string caption, Color accent, out Label valueLabel)
        {
            var chip = new RoundedPanel
            {
                Size = new Size(238, 48),
                Radius = 10,
                BackColor = Theme.Card,
                BorderColor = Theme.BorderSoft,
                Margin = new Padding(0, 0, 12, 0),
                Padding = new Padding(0)
            };

            var picture = new PictureBox
            {
                Image = Theme.GlyphImage(glyph, accent, 24),
                Size = new Size(28, 28),
                Location = new Point(12, 10),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            };
            var captionLabel = new Label
            {
                Text = caption,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(48, 5),
                BackColor = Color.Transparent
            };
            var value = new Label
            {
                Text = "—",
                Font = new Font("Segoe UI Semibold", 12.5f),
                ForeColor = Theme.TextColor,
                AutoSize = true,
                Location = new Point(47, 21),
                BackColor = Color.Transparent
            };

            chip.Controls.Add(picture);
            chip.Controls.Add(captionLabel);
            chip.Controls.Add(value);
            valueLabel = value;
            return chip;
        }

        private Control BuildMasaArea()
        {
            _scroll = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.TopDown,
                WrapContents = false,
                AutoScroll = true,
                BackColor = Theme.Cream,
                Padding = new Padding(18, 2, 18, 4),
                Margin = new Padding(0)
            };
            _scroll.Resize += delegate { ResizeSections(); };
            _scroll.MouseWheel += ForwardWheel;
            return _scroll;
        }

        private Control BuildStatusBar()
        {
            var strip = new StatusStrip
            {
                BackColor = Theme.BurgundyDark,
                SizingGrip = false,
                Dock = DockStyle.Fill
            };
            _status = new ToolStripStatusLabel("Hazır") { ForeColor = Color.White };
            _statusSag = new ToolStripStatusLabel("Kaynak: sp_MasaHaritasi · F5 yenile")
            {
                ForeColor = Color.FromArgb(214, 184, 151),
                Alignment = ToolStripItemAlignment.Right
            };
            strip.Items.Add(_status);
            strip.Items.Add(_statusSag);
            return strip;
        }

        private void ForwardWheel(object sender, MouseEventArgs e)
        {
            int delta = e.Delta / 120 * 96;
            if (delta == 0) return;
            int newY = _scroll.VerticalScroll.Value - delta;
            if (newY < 0) newY = 0;
            _scroll.AutoScrollPosition = new Point(0, newY);
        }

        // =============================================================
        //  OTURUM / PATRON
        // =============================================================
        private void PatronGirisi()
        {
            if (!PatronGirisForm.Ask(this)) return;
            Session.PatronModu = true;
            RebuildPatronButtons();
            SetStatus("Patron modu açıldı. Yönetim Paneli ve Ayın Çalışanı kullanılabilir.");
        }

        private void YonetimPaneliAc()
        {
            if (!Session.PatronModu) return;
            using (var form = new YonetimForm())
            {
                form.ShowDialog(this);
            }
            // Garson listesi veya masalar değişmiş olabilir
            if (!_ilkYukleme) LoadMasalar();
        }

        private void AyinCalisaniAc()
        {
            if (!Session.PatronModu) return;
            using (var form = new AyinCalisaniForm())
            {
                form.ShowDialog(this);
            }
        }

        // =============================================================
        //  GARSON SEÇİMİ
        // =============================================================
        private void GarsonlariYukle()
        {
            _garsonYukleniyor = true;
            try
            {
                List<Garson> garsonlar = PosRepository.Garsonlar(true);
                int oncekiId = Session.AktifGarson != null ? Session.AktifGarson.GarsonID : Session.LoadLastGarsonId();

                _cmbGarson.Items.Clear();
                foreach (Garson g in garsonlar) _cmbGarson.Items.Add(g);

                int secili = -1;
                for (int i = 0; i < garsonlar.Count; i++)
                {
                    if (garsonlar[i].GarsonID == oncekiId) { secili = i; break; }
                }
                if (secili < 0 && garsonlar.Count > 0)
                {
                    // Kayıtlı garson pasife alınmış olabilir; ilk aktif garson seçilir.
                    secili = 0;
                }

                _cmbGarson.Enabled = garsonlar.Count > 0;
                if (secili >= 0) _cmbGarson.SelectedIndex = secili;
                else _cmbGarson.SelectedIndex = -1;
            }
            catch
            {
                // Bağlantı hatası LoadMasalar içinde kullanıcıya gösterilir.
            }
            finally
            {
                _garsonYukleniyor = false;
            }
            AktifGarsonuUygula(false);
        }

        private void AktifGarsonuUygula(bool kullaniciSecimi)
        {
            var garson = _cmbGarson.SelectedItem as Garson;
            Session.AktifGarson = garson;

            if (garson != null)
            {
                if (kullaniciSecimi || Session.LoadLastGarsonId() != garson.GarsonID)
                {
                    Session.SaveLastGarsonId(garson.GarsonID);
                }
                if (kullaniciSecimi)
                {
                    SetStatus("Aktif garson: " + garson.AdSoyad + " — bundan sonraki siparişler bu garson adına kaydedilir.");
                }
            }
            else
            {
                _tip.SetToolTip(_cmbGarson,
                    "Aktif garson yok. Patron Girişi > Yönetim Paneli > Garsonlar ekranından garson ekleyin.");
            }
        }

        // =============================================================
        //  VERİ YÜKLEME
        // =============================================================
        private void LoadMasalar(string ozelMesaj = null)
        {
            try
            {
                GarsonlariYukle();
                _masalar = PosRepository.MasaHaritasi();
                UpdateChips();
                BuildCards();

                if (!string.IsNullOrEmpty(ozelMesaj))
                {
                    SetStatus(ozelMesaj);
                }
                else if (Session.AktifGarson == null)
                {
                    SetStatus("Garson kaydı yok — Patron Girişi > Yönetim Paneli > Garsonlar'dan garson ekleyin.");
                }
                else
                {
                    int dolu = _masalar.Count(m => m.Dolu);
                    SetStatus(string.Format("Son güncelleme {0:HH:mm:ss} · {1} masa ({2} dolu, {3} boş)",
                        DateTime.Now, _masalar.Count, dolu, _masalar.Count - dolu));
                }
            }
            catch (Exception ex)
            {
                _scroll.SuspendLayout();
                _scroll.Controls.Clear();
                _bolumler.Clear();
                _scroll.Controls.Add(new Label
                {
                    Text = "Veritabanına ulaşılamadı.\r\n\r\n" + ex.Message +
                           "\r\n\r\nApp.config bağlantı dizesini ve SQL Server'ın çalıştığını denetleyip F5 ile yenileyin.",
                    Font = Theme.Base,
                    ForeColor = Theme.Red,
                    AutoSize = true,
                    MaximumSize = new Size(760, 0),
                    Margin = new Padding(12, 24, 0, 0),
                    BackColor = Color.Transparent
                });
                _scroll.ResumeLayout();
                SetStatus("Veritabanına ulaşılamadı.");
                if (_ilkYukleme)
                {
                    MessageBox.Show("Veritabanına ulaşılamadı:\n\n" + ex.Message,
                        "Bağlantı hatası", MessageBoxButtons.OK, MessageBoxIcon.Error);
                }
            }
        }

        private void UpdateChips()
        {
            int bos = _masalar.Count(m => !m.Dolu);
            int dolu = _masalar.Count - bos;
            int bekleyen = _masalar.Sum(m => m.BekleyenAdet);
            decimal toplam = _masalar.Sum(m => m.NetTutar);

            _chipBos.Text = bos + " / " + _masalar.Count;
            _chipDolu.Text = dolu.ToString();

            _chipBekleyen.Text = bekleyen == 0 ? "Yok" : bekleyen + " ürün";
            _chipBekleyen.ForeColor = bekleyen > 0 ? Theme.AmberText : Theme.Muted;

            _chipTutar.Text = "₺" + toplam.ToString("N2");
            _chipTutar.ForeColor = toplam > 0 ? Theme.GreenText : Theme.Muted;
        }

        // =============================================================
        //  MASA KARTLARI
        // =============================================================
        private void BuildCards()
        {
            _scroll.SuspendLayout();
            _scroll.Controls.Clear();
            _bolumler.Clear();

            var bolumler = _masalar
                .GroupBy(m => string.IsNullOrEmpty(m.Bolum) ? "Diğer" : m.Bolum)
                .OrderBy(g => BolumSirasi(g.Key))
                .ThenBy(g => g.Key);

            foreach (var grup in bolumler)
            {
                var masalar = grup.ToList();
                var section = new Panel
                {
                    BackColor = Color.Transparent,
                    Margin = new Padding(0, 0, 0, 2),
                    Padding = new Padding(0)
                };

                var title = new Label
                {
                    Text = grup.Key,
                    Font = new Font("Segoe UI Semibold", 12.5f),
                    ForeColor = Theme.Burgundy,
                    AutoSize = true,
                    Location = new Point(2, 2),
                    BackColor = Color.Transparent
                };

                int dolu = masalar.Count(m => m.Dolu);
                var info = new Label
                {
                    Text = string.Format("{0} masa · {1} dolu · {2} boş", masalar.Count, dolu, masalar.Count - dolu),
                    Font = Theme.Small,
                    ForeColor = Theme.Muted,
                    AutoSize = true,
                    BackColor = Color.Transparent
                };

                var flow = new FlowLayoutPanel
                {
                    Location = new Point(0, SectionHeaderH),
                    WrapContents = true,
                    AutoScroll = false,
                    BackColor = Color.Transparent,
                    Margin = new Padding(0),
                    Padding = new Padding(0)
                };

                foreach (MasaOzet masa in masalar)
                {
                    flow.Controls.Add(BuildMasaCard(masa));
                }

                section.Controls.Add(title);
                section.Controls.Add(info);
                section.Controls.Add(flow);

                _bolumler.Add(new MasaBolum { Panel = section, Info = info, Flow = flow, Adet = masalar.Count });
                _scroll.Controls.Add(section);
            }

            _scroll.ResumeLayout();
            ResizeSections();
            _scroll.AutoScrollPosition = new Point(0, 0);
        }

        private static int BolumSirasi(string bolum)
        {
            if (bolum == "Salon") return 0;
            if (bolum == "Bahçe") return 1;
            if (bolum == "Teras") return 2;
            return 9;
        }

        private void ResizeSections()
        {
            if (_bolumler.Count == 0) return;

            int scrollW = SystemInformation.VerticalScrollBarWidth;
            int width = Math.Max(CardW + GapX, _scroll.ClientSize.Width - _scroll.Padding.Horizontal - scrollW - 1);

            _scroll.SuspendLayout();
            foreach (MasaBolum bolum in _bolumler)
            {
                bolum.Panel.Width = width;
                bolum.Flow.Width = width;

                int satirdaki = Math.Max(1, (width + GapX) / (CardW + GapX));
                int satir = (int)Math.Ceiling(bolum.Adet / (double)satirdaki);
                bolum.Flow.Height = satir * (CardH + GapY);
                bolum.Panel.Height = SectionHeaderH + bolum.Flow.Height;

                int infoX = width - bolum.Info.PreferredSize.Width - 4;
                bolum.Info.Location = new Point(Math.Max(90, infoX), 4);
            }
            _scroll.ResumeLayout();
        }

        private Control BuildMasaCard(MasaOzet m)
        {
            bool dolu = m.Dolu;

            Color accent;
            Color border;
            if (!dolu)
            {
                accent = ColorTranslator.FromHtml("#CFC2AE");
                border = Theme.BorderSoft;
            }
            else if (m.ServisDurumu == "TeslimEdildi")
            {
                accent = Theme.Green;
                border = ColorTranslator.FromHtml("#BBD9C5");
            }
            else if (m.ServisDurumu == "Hazirlaniyor")
            {
                accent = Theme.Amber;
                border = ColorTranslator.FromHtml("#EFD0A0");
            }
            else
            {
                accent = Theme.Blue;
                border = ColorTranslator.FromHtml("#B9CFE5");
            }

            var card = new RoundedPanel
            {
                Size = new Size(CardW, CardH),
                Radius = 12,
                BackColor = Theme.Card,
                BorderColor = border,
                BorderWidth = 1,
                Cursor = Cursors.Hand,
                Margin = new Padding(0, 0, GapX, GapY),
                Padding = new Padding(0)
            };
            Color normalBack = card.BackColor;
            Color normalBorder = card.BorderColor;

            var strip = new Panel
            {
                Location = new Point(0, 0),
                Size = new Size(6, CardH),
                BackColor = accent,
                Cursor = Cursors.Hand
            };

            var lblMasa = new Label
            {
                Text = m.MasaNo,
                Font = new Font("Segoe UI Semibold", 24f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(20, 8),
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };

            string badgeText = dolu ? "DOLU" : "BOŞ";
            var badgeFont = new Font("Segoe UI Semibold", 8f);
            var badge = new Label
            {
                Text = badgeText,
                AutoSize = true,
                BackColor = dolu ? accent : Color.FromArgb(239, 234, 226),
                ForeColor = dolu ? Color.White : Theme.Muted,
                Font = badgeFont,
                Padding = new Padding(8, 4, 8, 4),
                Cursor = Cursors.Hand
            };
            int badgeW = TextRenderer.MeasureText(badgeText, badgeFont).Width + 16;
            badge.Location = new Point(CardW - 14 - badgeW, 14);

            var lblBolum = new Label
            {
                Text = string.Format("{0} · {1} kişilik", m.Bolum, m.Kapasite),
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(22, 50),
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };

            card.Controls.Add(strip);
            card.Controls.Add(lblMasa);
            card.Controls.Add(badge);
            card.Controls.Add(lblBolum);

            if (dolu)
            {
                string servisMetin;
                Color servisRenk;
                if (m.ServisDurumu == "TeslimEdildi")
                {
                    servisMetin = "● Tümü teslim edildi";
                    servisRenk = Theme.GreenText;
                }
                else if (m.ServisDurumu == "Hazirlaniyor")
                {
                    servisMetin = string.Format("● {0} ürün bekliyor", m.BekleyenAdet);
                    servisRenk = Theme.AmberText;
                }
                else
                {
                    servisMetin = "● Henüz sipariş yok";
                    servisRenk = Theme.Muted;
                }

                var lblServis = new Label
                {
                    Text = servisMetin,
                    Font = new Font("Segoe UI Semibold", 9.5f),
                    ForeColor = servisRenk,
                    AutoSize = false,
                    Size = new Size(CardW - 38, 20),
                    Location = new Point(22, 78),
                    BackColor = Color.Transparent,
                    AutoEllipsis = true,
                    Cursor = Cursors.Hand
                };

                DateTime? zaman = m.SonSiparisTarihi ?? m.AcilisTarihi;
                string zamanEtiket = m.SonSiparisTarihi.HasValue ? "Sipariş" : "Açılış";
                var lblZaman = new Label
                {
                    Text = zamanEtiket + ": " + ZamanMetni(zaman),
                    Font = Theme.Small,
                    ForeColor = Theme.Muted,
                    AutoSize = false,
                    Size = new Size(CardW - 38, 18),
                    Location = new Point(22, 99),
                    BackColor = Color.Transparent,
                    AutoEllipsis = true,
                    Cursor = Cursors.Hand
                };

                var lblGarson = new Label
                {
                    Text = "Garson: " + (string.IsNullOrEmpty(m.GarsonAdSoyad) ? "—" : m.GarsonAdSoyad),
                    Font = Theme.Small,
                    ForeColor = Theme.Muted,
                    AutoSize = false,
                    Size = new Size(CardW - 38, 18),
                    Location = new Point(22, 118),
                    BackColor = Color.Transparent,
                    AutoEllipsis = true,
                    Cursor = Cursors.Hand
                };

                var lblTutar = new Label
                {
                    Text = "₺" + m.NetTutar.ToString("N2"),
                    Font = new Font("Segoe UI Semibold", 17f),
                    ForeColor = Theme.Burgundy,
                    AutoSize = true,
                    Location = new Point(19, 134),
                    BackColor = Color.Transparent,
                    Cursor = Cursors.Hand
                };

                var lblAdet = new Label
                {
                    Text = m.ToplamAdet + " ürün",
                    Font = Theme.Small,
                    ForeColor = Theme.Muted,
                    AutoSize = false,
                    Size = new Size(78, 18),
                    Location = new Point(CardW - 14 - 78, 146),
                    TextAlign = ContentAlignment.MiddleRight,
                    BackColor = Color.Transparent,
                    Cursor = Cursors.Hand
                };

                card.Controls.Add(lblServis);
                card.Controls.Add(lblZaman);
                card.Controls.Add(lblGarson);
                card.Controls.Add(lblTutar);
                card.Controls.Add(lblAdet);

                string ipucu = string.Format(
                    "Masa {0} · {1} · {2}\r\nAçılış: {3}\r\nSon sipariş: {4}\r\nGarson: {5}\r\nTutar: ₺{6:N2}{7}\r\n\r\nTıklayın: siparişleri görün, ekleyin, teslim edin veya hesabı kapatın.",
                    m.MasaNo, m.AdisyonNo, m.Bolum,
                    m.AcilisTarihi.HasValue ? m.AcilisTarihi.Value.ToString("dd.MM.yyyy HH:mm") : "—",
                    m.SonSiparisTarihi.HasValue ? m.SonSiparisTarihi.Value.ToString("dd.MM.yyyy HH:mm") : "—",
                    string.IsNullOrEmpty(m.GarsonAdSoyad) ? "—" : m.GarsonAdSoyad,
                    m.NetTutar,
                    m.IndirimOrani > 0 ? string.Format(" (indirim %{0:0.##})", m.IndirimOrani) : string.Empty);
                _tip.SetToolTip(card, ipucu);
            }
            else
            {
                var lblBos = new Label
                {
                    Text = "Masa boş",
                    Font = new Font("Segoe UI Semibold", 11f),
                    ForeColor = Theme.Muted,
                    AutoSize = true,
                    Location = new Point(22, 84),
                    BackColor = Color.Transparent,
                    Cursor = Cursors.Hand
                };
                var lblBosAlt = new Label
                {
                    Text = "Sipariş açmak için tıklayın",
                    Font = Theme.Small,
                    ForeColor = Theme.Muted,
                    AutoSize = true,
                    Location = new Point(22, 109),
                    BackColor = Color.Transparent,
                    Cursor = Cursors.Hand
                };
                var lblAksiyon = new Label
                {
                    Text = "+ Yeni Adisyon",
                    Font = new Font("Segoe UI Semibold", 10.5f),
                    ForeColor = Theme.GoldDark,
                    AutoSize = true,
                    Location = new Point(20, 134),
                    BackColor = Color.Transparent,
                    Cursor = Cursors.Hand
                };
                card.Controls.Add(lblBos);
                card.Controls.Add(lblBosAlt);
                card.Controls.Add(lblAksiyon);

                _tip.SetToolTip(card, string.Format(
                    "Masa {0} boş · {1} · {2} kişilik\r\n\r\nTıklayın: menüden sipariş ekleyerek yeni adisyon açın.",
                    m.MasaNo, m.Bolum, m.Kapasite));
            }

            Action enter = delegate
            {
                card.BackColor = Theme.HoverCard;
                card.BorderColor = Theme.Gold;
            };
            Action leave = delegate
            {
                card.BackColor = normalBack;
                card.BorderColor = normalBorder;
            };
            Action click = delegate { MasaAc(m); };

            WireCard(card, enter, leave, click);
            return card;
        }

        private void WireCard(Control control, Action enter, Action leave, Action click)
        {
            string tip = _tip.GetToolTip(control);
            control.MouseEnter += delegate { enter(); };
            control.MouseLeave += delegate { leave(); };
            control.Click += delegate { click(); };
            control.MouseWheel += ForwardWheel;

            foreach (Control child in control.Controls)
            {
                if (!string.IsNullOrEmpty(tip)) _tip.SetToolTip(child, tip);
                WireCard(child, enter, leave, click);
            }
        }

        private static string ZamanMetni(DateTime? zaman)
        {
            if (!zaman.HasValue) return "—";
            DateTime z = zaman.Value;
            return z.Date == DateTime.Today ? z.ToString("HH:mm") : z.ToString("dd.MM HH:mm");
        }

        // =============================================================
        //  MASA AÇMA
        // =============================================================
        private void MasaAc(MasaOzet masa)
        {
            SonMesaj = null;
            try
            {
                using (var form = new MasaSiparisForm(masa.MasaID))
                {
                    form.ShowDialog(this);
                    if (!string.IsNullOrEmpty(form.SonMesaj)) SonMesaj = form.SonMesaj;
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Masa ekranı açılamadı:\n\n" + ex.Message,
                    "Ekran hatası", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }

            if (!string.IsNullOrEmpty(SonMesaj)) LoadMasalar(SonMesaj);
            else LoadMasalar();
        }

        /// <summary>Alt formdan dönen bilgi mesajı (ör. "A5 hesabı kapatıldı").</summary>
        public string SonMesaj { get; private set; }

        private void SetStatus(string text)
        {
            if (_status != null) _status.Text = text ?? string.Empty;
        }
    }
}
