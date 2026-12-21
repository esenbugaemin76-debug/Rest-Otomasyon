using System;
using System.Collections.Generic;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;
using SqlException = System.Data.SqlClient.SqlException;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>
    /// Masa / adisyon ekranı (garsonun sipariş ekranı).
    /// Solda menü kutucukları (arama + kategori), sağda adisyon başlığı, sipariş satırları,
    /// indirim ve genel toplam yer alır. İlk ürün eklendiğinde adisyon otomatik açılır;
    /// her yeni sipariş aktif garson adına kaydedilir. "Hesabı Kapat" adisyonu Kapali yapar.
    /// </summary>
    public class MasaSiparisForm : Form
    {
        private const int TileW = 184;
        private const int TileH = 82;
        private const int TileGap = 10;
        private const int RowH = 78;
        private const int RowGap = 8;

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern IntPtr SendMessage(IntPtr hWnd, int msg, IntPtr wParam, string lParam);
        private const int EM_SETCUEBANNER = 0x1501;

        private readonly ToolTip _tip = new ToolTip { InitialDelay = 250, AutoPopDelay = 12000 };
        private readonly int _masaId;

        // ---- veri durumu ----
        private MasaOzet _masa;
        private int _adisyonId;
        private AdisyonBaslik _adisyon;
        private List<SiparisSatir> _satirlar = new List<SiparisSatir>();
        private List<MenuKalem> _menu = new List<MenuKalem>();
        private List<MusteriItem> _musteriler = new List<MusteriItem>();
        private readonly List<KategoriChip> _kategoriChipler = new List<KategoriChip>();
        private string _kategori;
        private decimal _indirimOrani;
        private int? _musteriId;

        private bool _yukleniyor;
        private bool _musteriYukleniyor;
        private bool _satirCiziliyor;
        private int _satirCizilenGenislik = -1;

        private class MusteriItem
        {
            public int Id;
            public string Ad;
            public override string ToString() { return Ad; }
        }

        private class KategoriChip
        {
            public Button Btn;
            public string Kategori;
        }

        // ---- üst başlık ----
        private Label _lblBaslik;
        private Label _lblAltBaslik;
        private Button _btnUstGeri;

        // ---- menü paneli ----
        private TextBox _txtArama;
        private FlowLayoutPanel _chipsKategori;
        private FlowLayoutPanel _menuFlow;

        // ---- adisyon paneli ----
        private Panel _adisyonHeader;
        private Label _lblAdisyonNo;
        private Label _lblAdisyonDurum;
        private Label _lblMeta;
        private Label _lblKalemOzet;

        private Panel _musteriPanel;
        private ComboBox _cmbMusteri;

        private Panel _totals;
        private Label _lblAraDeger;
        private NumericUpDown _numIndirim;
        private Button _btnIndirimUygula;
        private Label _lblIndirimDeger;
        private Label _lblGenelDeger;
        private Button _btnHesabiKapat;
        private Button _btnYenile;
        private Button _btnGeri;
        private FlowLayoutPanel _linesFlow;

        private ToolStripStatusLabel _status;

        public string SonMesaj { get; private set; }

        public MasaSiparisForm(int masaId)
        {
            _masaId = masaId;

            BuildUi();
            Load += delegate
            {
                MusterileriYukle();
                MenuYukle();
                LoadState(true);
            };
            KeyDown += delegate(object sender, KeyEventArgs e)
            {
                if (e.KeyCode == Keys.F5)
                {
                    MenuYukle();
                    LoadState(false);
                    e.Handled = true;
                }
                else if (e.KeyCode == Keys.Escape)
                {
                    if (_txtArama.Focused && _txtArama.TextLength > 0)
                    {
                        _txtArama.Clear();
                        e.Handled = true;
                    }
                    else
                    {
                        Close();
                    }
                }
            };
        }

        // =============================================================
        //  ARAYÜZ
        // =============================================================
        private void BuildUi()
        {
            Text = "Masa Siparişi - Restoran Otomasyonu";
            Size = new Size(1320, 860);
            MinimumSize = new Size(1120, 720);
            StartPosition = FormStartPosition.CenterParent;
            KeyPreview = true;
            Theme.Apply(this);

            var page = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 3,
                Padding = new Padding(0)
            };
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 80));
            page.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 26));

            var strip = new StatusStrip { BackColor = Theme.BurgundyDark, SizingGrip = false, Dock = DockStyle.Fill };
            _status = new ToolStripStatusLabel("Hazır") { ForeColor = Color.White };
            var ipucu = new ToolStripStatusLabel("F5 yenile · Esc geri dön")
            {
                ForeColor = Color.FromArgb(214, 184, 151),
                Alignment = ToolStripItemAlignment.Right
            };
            strip.Items.Add(_status);
            strip.Items.Add(ipucu);

            page.Controls.Add(BuildHeader(), 0, 0);
            page.Controls.Add(BuildBody(), 0, 1);
            page.Controls.Add(strip, 0, 2);
            Controls.Add(page);
        }

        private Control BuildHeader()
        {
            var header = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Burgundy };

            var right = new Panel { Dock = DockStyle.Right, Width = 230, BackColor = Color.Transparent };
            _btnUstGeri = Theme.MakeButton("Masalara Dön", Glyph.Home, Theme.BurgundyDark,
                "Kaydeder ve masa ekranına döner (Esc).", _tip, 186, 38);
            _btnUstGeri.FlatAppearance.BorderSize = 1;
            _btnUstGeri.FlatAppearance.BorderColor = Theme.Gold;
            _btnUstGeri.ForeColor = Theme.Gold;
            _btnUstGeri.Image = Theme.GlyphImage(Glyph.Home, Theme.Gold, 20);
            _btnUstGeri.Location = new Point(16, 19);
            _btnUstGeri.Margin = new Padding(0);
            _btnUstGeri.Click += delegate { Close(); };
            right.Controls.Add(_btnUstGeri);

            var icon = new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Cart, Theme.Gold, 40),
                SizeMode = PictureBoxSizeMode.CenterImage,
                Location = new Point(18, 14),
                Size = new Size(52, 52),
                BackColor = Color.Transparent
            };
            _lblBaslik = new Label
            {
                Text = "Masa",
                ForeColor = Color.White,
                Font = Theme.Title,
                AutoSize = true,
                Location = new Point(78, 9),
                BackColor = Color.Transparent
            };
            _lblAltBaslik = new Label
            {
                Text = string.Empty,
                ForeColor = Color.FromArgb(240, 214, 160),
                Font = Theme.Small,
                AutoSize = true,
                Location = new Point(80, 48),
                BackColor = Color.Transparent
            };

            header.Controls.Add(right);
            header.Controls.Add(icon);
            header.Controls.Add(_lblBaslik);
            header.Controls.Add(_lblAltBaslik);
            header.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 3, BackColor = Theme.Gold });
            return header;
        }

        private Control BuildBody()
        {
            var body = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 2,
                RowCount = 1,
                Padding = new Padding(14, 12, 14, 10),
                BackColor = Theme.Cream
            };
            body.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 52f));
            body.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 48f));
            body.RowStyles.Add(new RowStyle(SizeType.Percent, 100f));

            Control menuPanel = BuildMenuPanel();
            menuPanel.Margin = new Padding(0, 0, 12, 0);
            Control orderPanel = BuildOrderPanel();
            orderPanel.Margin = new Padding(0);

            body.Controls.Add(menuPanel, 0, 0);
            body.Controls.Add(orderPanel, 1, 0);
            return body;
        }

        // -------------------------------------------------------------
        //  SOL: MENÜ PANELİ
        // -------------------------------------------------------------
        private Control BuildMenuPanel()
        {
            var panel = new RoundedPanel
            {
                Dock = DockStyle.Fill,
                Radius = 12,
                BackColor = Theme.Card,
                BorderColor = Theme.Border,
                BorderWidth = 1,
                Padding = new Padding(14, 10, 14, 10)
            };

            // Dock sırası: önce Fill, sonra alta doğru Top katmanları
            _menuFlow = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                WrapContents = true,
                AutoScroll = true,
                BackColor = Color.Transparent,
                Padding = new Padding(0, 2, 0, 0),
                Margin = new Padding(0)
            };

            _chipsKategori = new FlowLayoutPanel
            {
                Dock = DockStyle.Top,
                Height = 36,
                WrapContents = false,
                AutoScroll = false,
                BackColor = Color.Transparent,
                Margin = new Padding(0),
                Padding = new Padding(0, 2, 0, 4)
            };

            var searchHost = new Panel { Dock = DockStyle.Top, Height = 46, BackColor = Color.Transparent };
            _txtArama = new TextBox
            {
                Dock = DockStyle.Fill,
                Font = new Font("Segoe UI", 10.5f),
                BorderStyle = BorderStyle.FixedSingle,
                MaxLength = 60
            };
            _txtArama.HandleCreated += delegate
            {
                SendMessage(_txtArama.Handle, EM_SETCUEBANNER, (IntPtr)1, "Menü ara: köfte, pizza, ayran…");
            };
            _txtArama.TextChanged += delegate { RenderMenu(); };
            searchHost.Controls.Add(new Panel { Dock = DockStyle.Top, Height = 6, BackColor = Color.Transparent });
            searchHost.Controls.Add(_txtArama);
            _tip.SetToolTip(_txtArama, "Menü adı, kategori veya açıklamada arar.");

            panel.Controls.Add(_menuFlow);
            panel.Controls.Add(_chipsKategori);
            panel.Controls.Add(searchHost);
            return panel;
        }

        private void MenuKategorileriKur()
        {
            _chipsKategori.SuspendLayout();
            _chipsKategori.Controls.Clear();
            _kategoriChipler.Clear();

            var kategoriler = new List<string>();
            foreach (MenuKalem kalem in _menu)
            {
                if (!kategoriler.Contains(kalem.KategoriAdi)) kategoriler.Add(kalem.KategoriAdi);
            }

            MenuKategoriChipEkle(null, "Tümü");
            foreach (string kategori in kategoriler) MenuKategoriChipEkle(kategori, kategori);

            _chipsKategori.ResumeLayout();
        }

        private void MenuKategoriChipEkle(string kategori, string metin)
        {
            var font = new Font("Segoe UI Semibold", 8.5f);
            int genislik = TextRenderer.MeasureText(metin, font).Width + 16;
            var btn = new Button
            {
                Text = metin,
                Width = genislik,
                Height = 28,
                FlatStyle = FlatStyle.Flat,
                Font = font,
                Cursor = Cursors.Hand,
                Margin = new Padding(0, 0, 4, 0),
                Padding = new Padding(0),
                TabStop = false,
                UseVisualStyleBackColor = false
            };
            btn.FlatAppearance.BorderSize = 1;
            btn.Click += delegate
            {
                _kategori = kategori;
                KategoriChipStilleri();
                RenderMenu();
            };

            _kategoriChipler.Add(new KategoriChip { Btn = btn, Kategori = kategori });
            _chipsKategori.Controls.Add(btn);
        }

        private void KategoriChipStilleri()
        {
            foreach (KategoriChip chip in _kategoriChipler)
            {
                bool secili = chip.Kategori == _kategori;
                chip.Btn.BackColor = secili ? Theme.Burgundy : Theme.CreamSoft;
                chip.Btn.ForeColor = secili ? Color.White : Theme.TextColor;
                chip.Btn.FlatAppearance.BorderColor = secili ? Theme.Burgundy : Theme.Border;
                chip.Btn.FlatAppearance.MouseOverBackColor = secili ? Theme.Burgundy : Theme.HoverCard;
            }
        }

        private static string Fold(string text)
        {
            if (string.IsNullOrEmpty(text)) return string.Empty;
            var sb = new StringBuilder(text.Length);
            foreach (char c in text.Trim().ToLowerInvariant())
            {
                switch (c)
                {
                    case 'ı': case 'İ': case 'i': case '\u0307': sb.Append('i'); break;
                    case 'ş': sb.Append('s'); break;
                    case 'ğ': sb.Append('g'); break;
                    case 'ü': sb.Append('u'); break;
                    case 'ö': sb.Append('o'); break;
                    case 'ç': sb.Append('c'); break;
                    case 'â': sb.Append('a'); break;
                    case 'î': sb.Append('i'); break;
                    case 'û': sb.Append('u'); break;
                    default: sb.Append(c); break;
                }
            }
            return sb.ToString();
        }

        private List<MenuKalem> FiltreliMenu()
        {
            string arama = Fold(_txtArama != null ? _txtArama.Text : string.Empty);
            var liste = new List<MenuKalem>();
            foreach (MenuKalem kalem in _menu)
            {
                if (_kategori != null && kalem.KategoriAdi != _kategori) continue;
                if (arama.Length > 0)
                {
                    bool eslesir = Fold(kalem.MenuAdi).Contains(arama) ||
                                   Fold(kalem.KategoriAdi).Contains(arama) ||
                                   Fold(kalem.Aciklama ?? string.Empty).Contains(arama);
                    if (!eslesir) continue;
                }
                liste.Add(kalem);
            }
            return liste;
        }

        private void RenderMenu()
        {
            if (_menuFlow == null) return;
            List<MenuKalem> liste = FiltreliMenu();

            _menuFlow.SuspendLayout();
            _menuFlow.Controls.Clear();

            if (liste.Count == 0)
            {
                _menuFlow.Controls.Add(new Label
                {
                    Text = "Aramanıza uygun menü bulunamadı.\r\nAramayı temizleyip tekrar deneyin.",
                    Font = Theme.Base,
                    ForeColor = Theme.Muted,
                    AutoSize = false,
                    Size = new Size(Math.Max(240, _menuFlow.ClientSize.Width - 40), 70),
                    TextAlign = ContentAlignment.MiddleCenter,
                    Margin = new Padding(0, 30, 0, 0),
                    BackColor = Color.Transparent
                });
            }
            else
            {
                foreach (MenuKalem kalem in liste) _menuFlow.Controls.Add(BuildMenuTile(kalem));
            }

            _menuFlow.ResumeLayout();
            _menuFlow.AutoScrollPosition = new Point(0, 0);
        }

        private Control BuildMenuTile(MenuKalem kalem)
        {
            var tile = new RoundedPanel
            {
                Size = new Size(TileW, TileH),
                Radius = 10,
                BackColor = Theme.CreamSoft,
                BorderColor = Theme.BorderSoft,
                BorderWidth = 1,
                Margin = new Padding(0, 0, TileGap, TileGap),
                Padding = new Padding(0),
                Cursor = Cursors.Hand
            };

            var ad = new Label
            {
                Text = kalem.MenuAdi,
                Font = new Font("Segoe UI Semibold", 9.5f),
                ForeColor = Theme.TextColor,
                AutoSize = false,
                Size = new Size(TileW - 24, 36),
                Location = new Point(12, 9),
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };
            var fiyat = new Label
            {
                Text = "₺" + kalem.Fiyat.ToString("N2"),
                Font = new Font("Segoe UI Semibold", 10f),
                ForeColor = Theme.GoldDark,
                AutoSize = true,
                Location = new Point(12, 55),
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };
            var sure = new Label
            {
                Text = kalem.HazirlamaSuresiDk + " dk",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = false,
                Size = new Size(60, 18),
                Location = new Point(TileW - 12 - 60, 57),
                TextAlign = ContentAlignment.MiddleRight,
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };

            tile.Controls.Add(ad);
            tile.Controls.Add(fiyat);
            tile.Controls.Add(sure);

            string ipucu = string.Format("{0} · ₺{1:N2} · {2} dk hazırlık\r\nTıklayınca 1 adet sipariş eklenir.",
                kalem.MenuAdi, kalem.Fiyat, kalem.HazirlamaSuresiDk);
            _tip.SetToolTip(tile, ipucu);

            Color normalBack = tile.BackColor;
            Color normalBorder = tile.BorderColor;
            MenuKalem yakalanan = kalem;

            Action enter = delegate
            {
                tile.BackColor = Theme.HoverCard;
                tile.BorderColor = Theme.Gold;
            };
            Action leave = delegate
            {
                tile.BackColor = normalBack;
                tile.BorderColor = normalBorder;
            };
            Action click = delegate { AddMenu(yakalanan); };

            TileWire(tile, ipucu, enter, leave, click);
            return tile;
        }

        private void TileWire(Control control, string ipucu, Action enter, Action leave, Action click)
        {
            control.MouseEnter += delegate { enter(); };
            control.MouseLeave += delegate { leave(); };
            control.Click += delegate { click(); };
            foreach (Control child in control.Controls)
            {
                _tip.SetToolTip(child, ipucu);
                TileWire(child, ipucu, enter, leave, click);
            }
        }

        // -------------------------------------------------------------
        //  SAĞ: ADİSYON PANELİ
        // -------------------------------------------------------------
        private Control BuildOrderPanel()
        {
            var panel = new RoundedPanel
            {
                Dock = DockStyle.Fill,
                Radius = 12,
                BackColor = Theme.Card,
                BorderColor = Theme.Border,
                BorderWidth = 1,
                Padding = new Padding(14, 10, 14, 12)
            };

            // Dock sırası: önce Fill (satırlar), sonra içe doğru Bottom/Top katmanları
            _linesFlow = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.TopDown,
                WrapContents = false,
                AutoScroll = true,
                BackColor = Color.Transparent,
                Padding = new Padding(0, 2, 0, 0),
                Margin = new Padding(0)
            };
            _linesFlow.Resize += delegate
            {
                if (_satirCiziliyor) return;
                if (Math.Abs(_linesFlow.ClientSize.Width - _satirCizilenGenislik) < 4) return;
                RenderLines(false);
            };

            // müşteri satırı (opsiyonel)
            _musteriPanel = new Panel { Dock = DockStyle.Bottom, Height = 38, BackColor = Color.Transparent };
            _musteriPanel.Controls.Add(new Label
            {
                Text = "Müşteri (opsiyonel):",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(2, 11),
                BackColor = Color.Transparent
            });
            _cmbMusteri = new ComboBox
            {
                Location = new Point(130, 5),
                Width = 230,
                DropDownStyle = ComboBoxStyle.DropDownList,
                Font = new Font("Segoe UI", 9.5f),
                MaxDropDownItems = 14,
                FlatStyle = FlatStyle.Flat
            };
            _cmbMusteri.SelectedIndexChanged += delegate
            {
                if (_musteriYukleniyor || _yukleniyor) return;
                MusteriDegisti();
            };
            _tip.SetToolTip(_cmbMusteri, "İsteğe bağlı müşteri kartı. Seçim adisyona kaydedilir.");
            _musteriPanel.Controls.Add(_cmbMusteri);

            // toplamlar ve butonlar
            _totals = new Panel { Dock = DockStyle.Bottom, Height = 170, BackColor = Color.Transparent };
            _totalsAyrac = new Panel { Location = new Point(0, 0), Size = new Size(10, 1), BackColor = Theme.BorderSoft };
            _totals.Controls.Add(_totalsAyrac);
            _lblAraBaslik = new Label
            {
                Text = "Ara Toplam",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(2, 12),
                BackColor = Color.Transparent
            };
            _lblAraDeger = new Label
            {
                Text = "₺0,00",
                Font = Theme.SemiBold,
                ForeColor = Theme.TextColor,
                AutoSize = false,
                Size = new Size(150, 20),
                TextAlign = ContentAlignment.MiddleRight,
                BackColor = Color.Transparent
            };
            _totals.Controls.Add(_lblAraBaslik);
            _totals.Controls.Add(_lblAraDeger);

            _totals.Controls.Add(new Label
            {
                Text = "İndirim:",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(2, 42),
                BackColor = Color.Transparent
            });
            _numIndirim = new NumericUpDown
            {
                Location = new Point(58, 37),
                Size = new Size(58, 26),
                Minimum = 0,
                Maximum = 100,
                DecimalPlaces = 0,
                Increment = 5,
                Font = new Font("Segoe UI", 9.5f),
                TextAlign = HorizontalAlignment.Right
            };
            _tip.SetToolTip(_numIndirim, "Adisyona uygulanacak indirim oranı (0–100). 'Uygula' ile kaydedilir.");
            _totals.Controls.Add(_numIndirim);
            _totals.Controls.Add(new Label
            {
                Text = "%",
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(120, 42),
                BackColor = Color.Transparent
            });
            _btnIndirimUygula = Theme.MakeButton("Uygula", Glyph.Check, Theme.GoldDark,
                "Girilen indirim oranını adisyona kaydeder.", _tip, 88, 28);
            _btnIndirimUygula.Location = new Point(142, 36);
            _btnIndirimUygula.Margin = new Padding(0);
            _btnIndirimUygula.Font = new Font("Segoe UI Semibold", 9f);
            _btnIndirimUygula.Click += delegate { IndirimUygula(); };
            _totals.Controls.Add(_btnIndirimUygula);

            _lblIndirimDeger = new Label
            {
                Text = "₺0,00",
                Font = new Font("Segoe UI Semibold", 9.5f),
                ForeColor = Theme.Red,
                AutoSize = false,
                Size = new Size(150, 20),
                TextAlign = ContentAlignment.MiddleRight,
                BackColor = Color.Transparent
            };
            _totals.Controls.Add(_lblIndirimDeger);

            _totals.Controls.Add(new Label
            {
                Text = "GENEL TOPLAM",
                Font = new Font("Segoe UI Semibold", 10.5f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(2, 82),
                BackColor = Color.Transparent
            });
            _lblGenelDeger = new Label
            {
                Text = "₺0,00",
                Font = new Font("Segoe UI Semibold", 19f),
                ForeColor = Theme.Burgundy,
                AutoSize = false,
                Size = new Size(230, 36),
                TextAlign = ContentAlignment.MiddleRight,
                BackColor = Color.Transparent
            };
            _totals.Controls.Add(_lblGenelDeger);

            _btnHesabiKapat = Theme.MakeButton("Hesabı Kapat", Glyph.Check, Theme.Green,
                "Adisyonu kapatır (Durum = Kapali) ve masa ekranına döner.", _tip, 164, 40);
            _btnHesabiKapat.Location = new Point(0, 118);
            _btnHesabiKapat.Margin = new Padding(0);
            _btnHesabiKapat.Click += delegate { HesabiKapat(); };

            _btnYenile = Theme.MakeButton("Yenile", Glyph.Refresh, Theme.Gray,
                "Adisyonu ve siparişleri veritabanından yeniden okur (F5).", _tip, 96, 40);
            _btnYenile.Location = new Point(172, 118);
            _btnYenile.Margin = new Padding(0);
            _btnYenile.Click += delegate { LoadState(false); };

            _btnGeri = Theme.MakeButton("Masalara Dön", Glyph.Home, Theme.Burgundy,
                "Kaydeder ve masa ekranına döner (Esc).", _tip, 156, 40);
            _btnGeri.Location = new Point(276, 118);
            _btnGeri.Margin = new Padding(0);
            _btnGeri.Click += delegate { Close(); };

            _totals.Controls.Add(_btnHesabiKapat);
            _totals.Controls.Add(_btnYenile);
            _totals.Controls.Add(_btnGeri);
            _totals.Resize += delegate { LayoutTotals(); };

            // adisyon başlığı
            _adisyonHeader = new Panel { Dock = DockStyle.Top, Height = 62, BackColor = Color.Transparent };
            _lblAdisyonNo = new Label
            {
                Text = "Yeni Adisyon",
                Font = new Font("Segoe UI Semibold", 15f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(0, 2),
                BackColor = Color.Transparent
            };
            _lblAdisyonDurum = new Label
            {
                Text = "YENİ",
                AutoSize = true,
                BackColor = Color.FromArgb(239, 234, 226),
                ForeColor = Theme.Muted,
                Font = new Font("Segoe UI Semibold", 8.5f),
                Padding = new Padding(9, 5, 9, 5)
            };
            _lblMeta = new Label
            {
                Text = string.Empty,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = false,
                Size = new Size(420, 18),
                Location = new Point(2, 38),
                AutoEllipsis = true,
                BackColor = Color.Transparent
            };
            _lblKalemOzet = new Label
            {
                Text = string.Empty,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = false,
                Size = new Size(170, 18),
                TextAlign = ContentAlignment.MiddleRight,
                BackColor = Color.Transparent
            };
            _adisyonHeader.Controls.Add(_lblAdisyonNo);
            _adisyonHeader.Controls.Add(_lblAdisyonDurum);
            _adisyonHeader.Controls.Add(_lblMeta);
            _adisyonHeader.Controls.Add(_lblKalemOzet);
            _adisyonHeader.Resize += delegate { LayoutAdisyonHeader(); };

            // Ekleme sırası: önce Fill, sonra Bottom (müşteri, toplamlar), en son Top (başlık)
            panel.Controls.Add(_linesFlow);
            panel.Controls.Add(_musteriPanel);
            panel.Controls.Add(_totals);
            panel.Controls.Add(_adisyonHeader);
            return panel;
        }

        private Label _lblAraBaslik;
        private Panel _totalsAyrac;

        private void LayoutTotals()
        {
            if (_totals == null) return;
            int w = _totals.ClientSize.Width;
            if (_totalsAyrac != null)
            {
                _totalsAyrac.Location = new Point(0, 0);
                _totalsAyrac.Width = Math.Max(10, w);
            }
            _lblAraDeger.Location = new Point(Math.Max(200, w - 152), 12);
            _lblIndirimDeger.Location = new Point(Math.Max(200, w - 152), 41);
            _lblGenelDeger.Location = new Point(Math.Max(150, w - 232), 74);
        }

        private void LayoutAdisyonHeader()
        {
            if (_adisyonHeader == null) return;
            int w = _adisyonHeader.ClientSize.Width;
            int badgeW = _lblAdisyonDurum.PreferredSize.Width;
            _lblAdisyonDurum.Location = new Point(Math.Max(120, w - badgeW - 2), 6);
            _lblKalemOzet.Location = new Point(Math.Max(120, w - 172), 38);
            _lblMeta.Width = Math.Max(140, w - 190);
        }

        // =============================================================
        //  VERİ YÜKLEME
        // =============================================================
        private void MusterileriYukle()
        {
            try
            {
                _musteriler.Clear();
                _musteriler.Add(new MusteriItem { Id = 0, Ad = "— Müşteri seçilmedi —" });
                DataTable tablo = Db.Table("sp_Musteriler_Listele", Db.P("@SadeceAktif", true));
                foreach (DataRow row in tablo.Rows)
                {
                    _musteriler.Add(new MusteriItem
                    {
                        Id = Convert.ToInt32(row["MusteriID"]),
                        Ad = Convert.ToString(row["AdSoyad"])
                    });
                }

                _musteriYukleniyor = true;
                _cmbMusteri.Items.Clear();
                foreach (MusteriItem item in _musteriler) _cmbMusteri.Items.Add(item);
                _cmbMusteri.SelectedIndex = 0;
                _musteriYukleniyor = false;
            }
            catch (Exception ex)
            {
                _musteriYukleniyor = false;
                SetStatus("Müşteri listesi yüklenemedi: " + ex.Message);
            }
        }

        private void MenuYukle()
        {
            try
            {
                _menu = PosRepository.Menuler();
                MenuKategorileriKur();
                KategoriChipStilleri();
                RenderMenu();
            }
            catch (Exception ex)
            {
                _menu = new List<MenuKalem>();
                MenuKategorileriKur();
                RenderMenu();
                SetStatus("Menü yüklenemedi: " + ex.Message);
            }
        }

        private void MusteriSecimiYerlestir()
        {
            _musteriYukleniyor = true;
            int indeks = 0;
            if (_musteriId.HasValue)
            {
                for (int i = 0; i < _musteriler.Count; i++)
                {
                    if (_musteriler[i].Id == _musteriId.Value) { indeks = i; break; }
                }
            }
            if (_cmbMusteri.Items.Count > 0) _cmbMusteri.SelectedIndex = indeks;
            _musteriYukleniyor = false;
        }

        private void LoadState(bool basaDon)
        {
            try
            {
                _yukleniyor = true;
                List<MasaOzet> harita = PosRepository.MasaHaritasi();
                _masa = harita.FirstOrDefault(m => m.MasaID == _masaId);
                if (_masa == null)
                {
                    _yukleniyor = false;
                    MessageBox.Show("Masa bulunamadı veya pasif durumda.", "Masa Siparişi",
                        MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    Close();
                    return;
                }

                int oncekiAdisyonId = _adisyonId;
                int? acikId = _masa.AdisyonID;
                if (acikId.HasValue)
                {
                    _adisyon = PosRepository.AdisyonGetir(acikId.Value);
                    if (_adisyon == null) acikId = null;
                }
                else
                {
                    _adisyon = null;
                }

                if (acikId.HasValue && _adisyon != null)
                {
                    _adisyonId = acikId.Value;
                    _indirimOrani = _adisyon.IndirimOrani;
                    _musteriId = _adisyon.MusteriID;
                    _satirlar = PosRepository.Siparisler(_adisyonId);
                }
                else
                {
                    _adisyonId = 0;
                    _adisyon = null;
                    _satirlar = new List<SiparisSatir>();
                    if (oncekiAdisyonId != 0)
                    {
                        // Adisyon başka bir ekranda kapatılmış / iptal edilmiş
                        _musteriId = null;
                        _indirimOrani = 0;
                    }
                }

                _yukleniyor = false;

                Text = string.Format("Masa {0} · {1} - Restoran Otomasyonu", _masa.MasaNo, _masa.Bolum);
                _numIndirim.Value = Math.Min(100, Math.Max(0, _indirimOrani));
                MusteriSecimiYerlestir();
                UpdateHeader();
                UpdateTotals();
                RenderLines(basaDon);
            }
            catch (Exception ex)
            {
                _yukleniyor = false;
                ShowError("Masa bilgisi yüklenemedi", ex);
            }
        }

        // =============================================================
        //  BAŞLIK / TOPLAMLAR
        // =============================================================
        private void UpdateHeader()
        {
            if (_masa == null) return;

            _lblBaslik.Text = "Masa " + _masa.MasaNo + " · " + _masa.Bolum;

            string garsonAdlari = string.Empty;
            if (_adisyon != null)
            {
                var adlar = _satirlar
                    .Where(s => s.Durum != "Iptal" && !string.IsNullOrEmpty(s.GarsonAdSoyad))
                    .Select(s => s.GarsonAdSoyad)
                    .Distinct()
                    .ToList();
                garsonAdlari = adlar.Count > 0 ? string.Join(", ", adlar) : "—";

                string acilis = _adisyon.AcilisTarihi.HasValue
                    ? _adisyon.AcilisTarihi.Value.ToString("HH:mm")
                    : "—";
                _lblAltBaslik.Text = string.Format("Adisyon {0} · Açılış {1} · Garson: {2}",
                    _adisyon.AdisyonNo, acilis, garsonAdlari);

                _lblAdisyonNo.Text = "Adisyon " + _adisyon.AdisyonNo;
                _lblAdisyonDurum.Text = "AÇIK";
                _lblAdisyonDurum.BackColor = Theme.GreenSoft;
                _lblAdisyonDurum.ForeColor = Theme.GreenText;

                _lblMeta.Text = string.Format("Açılış: {0}  ·  Siparişi alan: {1}",
                    _adisyon.AcilisTarihi.HasValue ? _adisyon.AcilisTarihi.Value.ToString("dd.MM.yyyy HH:mm") : "—",
                    garsonAdlari);
            }
            else
            {
                Garson aktif = Session.AktifGarson;
                _lblAltBaslik.Text = aktif != null
                    ? "Yeni adisyon · ilk ürün eklendiğinde açılır · Aktif garson: " + aktif.AdSoyad
                    : "Yeni adisyon · ilk ürün eklendiğinde açılır · Aktif garson seçilmedi";

                if (_masa.Rezerve)
                {
                    string saat = _masa.RezerveSaat.HasValue
                        ? _masa.RezerveSaat.Value.ToString(_masa.RezerveSaat.Value.Date == DateTime.Today ? "HH:mm" : "dd.MM HH:mm")
                        : "belirtilmedi";
                    string not = string.IsNullOrEmpty(_masa.RezerveNot) ? "—" : _masa.RezerveNot;

                    _lblAdisyonNo.Text = "Rezervasyon · Masa " + _masa.MasaNo;
                    _lblAdisyonDurum.Text = "REZERVE";
                    _lblAdisyonDurum.BackColor = Theme.RezerveYellow;
                    _lblAdisyonDurum.ForeColor = Theme.RezerveDark;

                    _lblMeta.Text = string.Format("Saat: {0}  ·  Not: {1}  ·  İlk ürün eklenince adisyon açılır, rezervasyon kalkar.",
                        saat, not);
                }
                else
                {
                    _lblAdisyonNo.Text = "Yeni Adisyon";
                    _lblAdisyonDurum.Text = "YENİ";
                    _lblAdisyonDurum.BackColor = Color.FromArgb(239, 234, 226);
                    _lblAdisyonDurum.ForeColor = Theme.Muted;

                    _lblMeta.Text = aktif != null
                        ? "İlk ürünü eklediğinizde adisyon açılır ve sipariş " + aktif.AdSoyad + " adına kaydedilir."
                        : "Garson seçili değil: sipariş eklemek için ana ekrandan aktif garson seçin.";
                }
            }

            LayoutAdisyonHeader();
        }

        private void UpdateTotals()
        {
            List<SiparisSatir> aktif = _satirlar.Where(s => s.Durum != "Iptal").ToList();
            decimal brut = aktif.Sum(s => s.Adet * s.BirimFiyat);
            decimal oran = Math.Min(100m, Math.Max(0m, _indirimOrani));
            decimal indirim = Math.Round(brut * oran / 100m, 2, MidpointRounding.AwayFromZero);
            decimal net = brut - indirim;
            int adet = aktif.Sum(s => s.Adet);

            _lblAraDeger.Text = "₺" + brut.ToString("N2");
            _lblIndirimDeger.Text = indirim > 0 ? "-₺" + indirim.ToString("N2") : "₺0,00";
            _lblGenelDeger.Text = "₺" + net.ToString("N2");
            _lblKalemOzet.Text = aktif.Count == 0
                ? "Sipariş yok"
                : string.Format("{0} kalem · {1} ürün", aktif.Count, adet);

            _btnHesabiKapat.Enabled = _adisyonId > 0 && aktif.Count > 0;
        }

        // =============================================================
        //  SİPARİŞ SATIRLARI
        // =============================================================
        private void RenderLines(bool basaDon)
        {
            if (_linesFlow == null) return;
            _satirCiziliyor = true;

            int kaydirma = basaDon ? 0 : Math.Max(0, -_linesFlow.AutoScrollPosition.Y);
            int width = Math.Max(310, _linesFlow.ClientSize.Width - SystemInformation.VerticalScrollBarWidth - 2);

            _linesFlow.SuspendLayout();
            _linesFlow.Controls.Clear();

            if (_satirlar.Count == 0)
            {
                _linesFlow.Controls.Add(new Label
                {
                    Text = "Henüz sipariş yok.\r\nSoldaki menüden bir ürüne tıklayarak ilk siparişi ekleyin.",
                    Font = Theme.Base,
                    ForeColor = Theme.Muted,
                    AutoSize = false,
                    Size = new Size(Math.Max(220, width - 8), 86),
                    TextAlign = ContentAlignment.MiddleCenter,
                    Margin = new Padding(0, 26, 0, 0),
                    BackColor = Color.Transparent
                });
            }
            else
            {
                foreach (SiparisSatir satir in _satirlar)
                {
                    _linesFlow.Controls.Add(BuildLineRow(satir, width));
                }
            }

            _linesFlow.ResumeLayout();
            _linesFlow.AutoScrollPosition = new Point(0, kaydirma);
            _satirCizilenGenislik = _linesFlow.ClientSize.Width;
            _satirCiziliyor = false;
        }

        private Control BuildLineRow(SiparisSatir s, int width)
        {
            bool iptal = s.Durum == "Iptal";
            bool teslim = s.Durum == "ServisEdildi";

            Color back;
            Color border;
            if (iptal)
            {
                back = Color.FromArgb(245, 242, 238);
                border = Theme.BorderSoft;
            }
            else if (teslim)
            {
                back = Color.FromArgb(243, 250, 245);
                border = ColorTranslator.FromHtml("#CFE2D3");
            }
            else
            {
                back = Color.FromArgb(255, 248, 236);
                border = ColorTranslator.FromHtml("#EFD0A0");
            }

            var row = new RoundedPanel
            {
                Size = new Size(width, RowH),
                Radius = 10,
                BackColor = back,
                BorderColor = border,
                BorderWidth = 1,
                Margin = new Padding(0, 0, 0, RowGap),
                Padding = new Padding(0)
            };

            var lblMenu = new Label
            {
                Text = s.MenuAdi,
                Font = new Font("Segoe UI Semibold", 10.5f),
                ForeColor = iptal ? Theme.Muted : Theme.TextColor,
                AutoSize = false,
                Size = new Size(Math.Max(80, width - 140), 22),
                Location = new Point(14, 8),
                AutoEllipsis = true,
                BackColor = Color.Transparent
            };

            string alt = string.Format("{0} × ₺{1:N2}  ·  {2}", s.Adet, s.BirimFiyat,
                string.IsNullOrEmpty(s.GarsonAdSoyad) ? "Garson: —" : s.GarsonAdSoyad);
            if (!string.IsNullOrEmpty(s.Notlar)) alt += "  ·  Not: " + s.Notlar;
            var lblAlt = new Label
            {
                Text = alt,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = false,
                Size = new Size(Math.Max(80, width - 140), 18),
                Location = new Point(14, 30),
                AutoEllipsis = true,
                BackColor = Color.Transparent
            };

            var lblTutar = new Label
            {
                Text = "₺" + (s.Adet * s.BirimFiyat).ToString("N2"),
                Font = new Font("Segoe UI Semibold", 10.5f, iptal ? FontStyle.Strikeout : FontStyle.Regular),
                ForeColor = iptal ? Theme.Muted : Theme.Burgundy,
                AutoSize = false,
                Size = new Size(106, 24),
                Location = new Point(width - 120, 8),
                TextAlign = ContentAlignment.MiddleRight,
                BackColor = Color.Transparent
            };

            string durumMetni;
            Color durumBack;
            Color durumFore;
            if (iptal)
            {
                durumMetni = "İptal";
                durumBack = Theme.RedSoft;
                durumFore = Theme.Red;
            }
            else if (teslim)
            {
                durumMetni = "Teslim edildi";
                durumBack = Theme.GreenSoft;
                durumFore = Theme.GreenText;
            }
            else
            {
                durumMetni = "Hazırlanıyor";
                durumBack = Theme.AmberSoft;
                durumFore = Theme.AmberText;
            }

            var badge = new Label
            {
                Text = durumMetni,
                AutoSize = true,
                BackColor = durumBack,
                ForeColor = durumFore,
                Font = new Font("Segoe UI Semibold", 8f),
                Padding = new Padding(8, 4, 8, 4),
                Location = new Point(14, 51)
            };

            // ---- butonlar (sağdan sola) ----
            const int btnY = 42;
            const int btnH = 28;
            int x = width - 10;

            Button btnSil = Theme.MakeButton("Sil", Glyph.Delete, Theme.Red,
                "Satırı adisyondan siler.", _tip, 62, btnH);
            btnSil.Font = new Font("Segoe UI Semibold", 9f);
            btnSil.Padding = new Padding(6, 0, 2, 0);
            btnSil.Image = Theme.GlyphImage(Glyph.Delete, Color.White, 16);
            x -= 62;
            btnSil.Location = new Point(x, btnY);
            btnSil.Margin = new Padding(0);

            bool geriAl = teslim || iptal;
            Button btnTeslim = Theme.MakeButton(geriAl ? "Geri Al" : "Teslim Et",
                geriAl ? Glyph.Refresh : Glyph.Check,
                geriAl ? Theme.GoldDark : Theme.Green,
                geriAl
                    ? "Satırı yeniden 'Hazırlanıyor' durumuna alır."
                    : "Siparişi teslim edildi olarak işaretler (Durum = ServisEdildi).",
                _tip, 104, btnH);
            btnTeslim.Font = new Font("Segoe UI Semibold", 9f);
            btnTeslim.Padding = new Padding(6, 0, 2, 0);
            btnTeslim.Image = Theme.GlyphImage(geriAl ? Glyph.Refresh : Glyph.Check, Color.White, 16);
            x -= 6 + 104;
            btnTeslim.Location = new Point(x, btnY);
            btnTeslim.Margin = new Padding(0);

            Button btnPlus = QtyButton("+", "Adedi 1 artırır.", !iptal);
            x -= 6 + 30;
            btnPlus.Location = new Point(x, btnY + 1);

            var lblAdet = new Label
            {
                Text = s.Adet.ToString(),
                Font = new Font("Segoe UI Semibold", 10.5f),
                ForeColor = iptal ? Theme.Muted : Theme.TextColor,
                AutoSize = false,
                Size = new Size(30, btnH),
                Location = new Point(x - 30, btnY),
                TextAlign = ContentAlignment.MiddleCenter,
                BackColor = Color.Transparent
            };
            x -= 30;

            Button btnMinus = QtyButton("−", "Adedi 1 azaltır.", !iptal && s.Adet > 1);
            x -= 30;
            btnMinus.Location = new Point(x, btnY + 1);

            // ---- olaylar ----
            SiparisSatir yakalanan = s;
            btnMinus.Click += delegate
            {
                if (yakalanan.Adet <= 1) return;
                AdetGuncelle(yakalanan, yakalanan.Adet - 1);
            };
            btnPlus.Click += delegate { AdetGuncelle(yakalanan, yakalanan.Adet + 1); };
            btnTeslim.Click += delegate { DurumDegistir(yakalanan); };
            btnSil.Click += delegate { SatirSil(yakalanan); };

            row.Controls.Add(lblMenu);
            row.Controls.Add(lblAlt);
            row.Controls.Add(lblTutar);
            row.Controls.Add(badge);
            row.Controls.Add(btnMinus);
            row.Controls.Add(lblAdet);
            row.Controls.Add(btnPlus);
            row.Controls.Add(btnTeslim);
            row.Controls.Add(btnSil);
            return row;
        }

        private Button QtyButton(string text, string tip, bool enabled)
        {
            var btn = new Button
            {
                Text = text,
                Size = new Size(30, 28),
                FlatStyle = FlatStyle.Flat,
                BackColor = Color.White,
                ForeColor = Theme.TextColor,
                Font = new Font("Segoe UI Semibold", 12f),
                Cursor = enabled ? Cursors.Hand : Cursors.Default,
                Margin = new Padding(0),
                Padding = new Padding(0),
                TabStop = false,
                Enabled = enabled,
                UseVisualStyleBackColor = false
            };
            btn.FlatAppearance.BorderSize = 1;
            btn.FlatAppearance.BorderColor = Theme.Border;
            btn.FlatAppearance.MouseOverBackColor = Theme.CreamSoft;
            _tip.SetToolTip(btn, tip);
            return btn;
        }

        // =============================================================
        //  İŞLEMLER
        // =============================================================
        private void AddMenu(MenuKalem kalem)
        {
            Garson garson = Session.AktifGarson;
            if (garson == null)
            {
                MessageBox.Show(
                    "Siparişi kaydedebilmek için aktif garson seçili olmalı.\r\n\r\n" +
                    "Masalara dönüp sağ üstteki 'Aktif Garson' listesinden garson seçin.",
                    "Garson seçilmedi", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            Cursor = Cursors.WaitCursor;
            try
            {
                if (_adisyonId == 0)
                {
                    AdisyonBaslik yeni = PosRepository.AdisyonAc(_masaId, _musteriId, _indirimOrani, null);
                    _adisyonId = yeni.AdisyonID;
                }

                PosRepository.SiparisEkle(_adisyonId, kalem.MenuID, 1, garson.GarsonID);
                LoadState(true);
                SetStatus(string.Format("{0} eklendi · 1 adet × ₺{1:N2} · Garson: {2}",
                    kalem.MenuAdi, kalem.Fiyat, garson.AdSoyad));
            }
            catch (Exception ex)
            {
                ShowError("Sipariş eklenemedi", ex);
                LoadState(false);
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void AdetGuncelle(SiparisSatir satir, int yeniAdet)
        {
            if (yeniAdet < 1 || yeniAdet > 50)
            {
                SetStatus("Bir satırda en fazla 50 adet olabilir.");
                return;
            }

            Cursor = Cursors.WaitCursor;
            try
            {
                PosRepository.SiparisGuncelle(satir.SiparisID, yeniAdet, satir.BirimFiyat, satir.Durum, satir.Notlar);
                LoadState(false);
                SetStatus(string.Format("{0}: adet {1} olarak güncellendi.", satir.MenuAdi, yeniAdet));
            }
            catch (Exception ex)
            {
                ShowError("Adet güncellenemedi", ex);
                LoadState(false);
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void DurumDegistir(SiparisSatir satir)
        {
            string yeniDurum = satir.Durum == "Hazirlaniyor" ? "ServisEdildi" : "Hazirlaniyor";

            Cursor = Cursors.WaitCursor;
            try
            {
                PosRepository.SiparisGuncelle(satir.SiparisID, satir.Adet, satir.BirimFiyat, yeniDurum, satir.Notlar);
                LoadState(false);
                SetStatus(yeniDurum == "ServisEdildi"
                    ? satir.MenuAdi + " teslim edildi."
                    : satir.MenuAdi + " yeniden hazırlanıyor olarak işaretlendi.");
            }
            catch (Exception ex)
            {
                ShowError("Sipariş durumu değiştirilemedi", ex);
                LoadState(false);
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void SatirSil(SiparisSatir satir)
        {
            if (MessageBox.Show(
                    string.Format("'{0}' ({1} adet) adisyondan silinsin mi?", satir.MenuAdi, satir.Adet),
                    "Siparişi Sil", MessageBoxButtons.YesNo, MessageBoxIcon.Question,
                    MessageBoxDefaultButton.Button2) != DialogResult.Yes)
            {
                return;
            }

            Cursor = Cursors.WaitCursor;
            try
            {
                PosRepository.SiparisSil(satir.SiparisID);

                int kalanAktif = _satirlar.Count(x => x.SiparisID != satir.SiparisID && x.Durum != "Iptal");
                if (kalanAktif == 0 && _adisyonId > 0)
                {
                    DialogResult cevap = MessageBox.Show(
                        "Bu adisyonda başka aktif sipariş kalmadı.\r\n\r\n" +
                        "Boş adisyon iptal edilip masa boş duruma alınsın mı?",
                        "Boş Adisyon", MessageBoxButtons.YesNo, MessageBoxIcon.Question);
                    if (cevap == DialogResult.Yes)
                    {
                        PosRepository.AdisyonGuncelle(_adisyonId, _masaId, _musteriId, _indirimOrani, "Iptal",
                            _adisyon != null ? _adisyon.Aciklama : null);
                        LoadState(true);
                        SetStatus(satir.MenuAdi + " silindi · boş adisyon iptal edildi, masa boş.");
                        return;
                    }
                }

                LoadState(false);
                SetStatus(satir.MenuAdi + " adisyondan silindi.");
            }
            catch (Exception ex)
            {
                ShowError("Sipariş silinemedi", ex);
                LoadState(false);
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void MusteriDegisti()
        {
            var item = _cmbMusteri.SelectedItem as MusteriItem;
            int? yeni = item != null && item.Id > 0 ? (int?)item.Id : null;
            if (yeni == _musteriId) return;

            int? eski = _musteriId;
            _musteriId = yeni;

            if (_adisyonId == 0)
            {
                SetStatus(yeni.HasValue
                    ? "Müşteri seçildi; adisyon ilk ürünle birlikte açılacak."
                    : "Müşteri seçimi kaldırıldı.");
                return;
            }

            try
            {
                PosRepository.AdisyonGuncelle(_adisyonId, _masaId, _musteriId, _indirimOrani, "Acik",
                    _adisyon != null ? _adisyon.Aciklama : null);
                if (_adisyon != null) _adisyon.MusteriID = _musteriId;
                SetStatus("Müşteri bilgisi güncellendi.");
            }
            catch (Exception ex)
            {
                _musteriId = eski;
                MusteriSecimiYerlestir();
                ShowError("Müşteri güncellenemedi", ex);
            }
        }

        private void IndirimUygula()
        {
            decimal yeniOran = _numIndirim.Value;
            decimal eskiOran = _indirimOrani;

            if (_adisyonId == 0)
            {
                _indirimOrani = yeniOran;
                UpdateTotals();
                SetStatus(string.Format("İndirim oranı %{0:0} kaydedildi; ilk ürün eklendiğinde adisyona uygulanacak.", yeniOran));
                return;
            }

            Cursor = Cursors.WaitCursor;
            try
            {
                _indirimOrani = yeniOran;
                PosRepository.AdisyonGuncelle(_adisyonId, _masaId, _musteriId, _indirimOrani, "Acik",
                    _adisyon != null ? _adisyon.Aciklama : null);
                if (_adisyon != null) _adisyon.IndirimOrani = _indirimOrani;
                UpdateTotals();
                UpdateHeader();
                SetStatus(string.Format("İndirim oranı %{0:0} olarak uygulandı.", yeniOran));
            }
            catch (Exception ex)
            {
                _indirimOrani = eskiOran;
                _numIndirim.Value = Math.Min(100, Math.Max(0, eskiOran));
                ShowError("İndirim uygulanamadı", ex);
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void HesabiKapat()
        {
            if (_adisyonId == 0 || _adisyon == null) return;

            List<SiparisSatir> aktif = _satirlar.Where(s => s.Durum != "Iptal").ToList();
            if (aktif.Count == 0)
            {
                MessageBox.Show(
                    "Adisyon kapatılamaz: aktif sipariş satırı yok.\r\n\r\n" +
                    "Boş adisyonu kapatmak yerine iptal edebilirsiniz (yönetim ekranı > Adisyonlar).",
                    "Hesabı Kapat", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }

            // Ekranda girilmiş ama henüz uygulanmamış indirim varsa hesap kapatılırken uygulanır.
            decimal uygulanacakOran = _numIndirim.Value;
            decimal brut = aktif.Sum(s => s.Adet * s.BirimFiyat);
            decimal indirim = Math.Round(brut * uygulanacakOran / 100m, 2, MidpointRounding.AwayFromZero);
            decimal net = brut - indirim;
            int adet = aktif.Sum(s => s.Adet);
            int bekleyen = aktif.Where(s => s.Durum == "Hazirlaniyor").Sum(s => s.Adet);

            var mesaj = new StringBuilder();
            mesaj.AppendFormat("Masa {0} hesabı kapatılsın mı?\r\n\r\n", _masa.MasaNo);
            mesaj.AppendFormat("• Adisyon: {0}\r\n", _adisyon.AdisyonNo);
            mesaj.AppendFormat("• Sipariş: {0} kalem · {1} ürün\r\n", aktif.Count, adet);
            if (uygulanacakOran > 0)
            {
                mesaj.AppendFormat("• İndirim: %{0:0} (-₺{1:N2})\r\n", uygulanacakOran, indirim);
            }
            mesaj.AppendFormat("• Genel toplam: ₺{0:N2}", net);
            if (bekleyen > 0)
            {
                mesaj.AppendFormat("\r\n\r\nDikkat: {0} ürün henüz teslim edilmedi. Yine de kapatılsın mı?", bekleyen);
            }

            if (MessageBox.Show(mesaj.ToString(), "Hesabı Kapat", MessageBoxButtons.YesNo, MessageBoxIcon.Question,
                    MessageBoxDefaultButton.Button2) != DialogResult.Yes)
            {
                return;
            }

            Cursor = Cursors.WaitCursor;
            try
            {
                _indirimOrani = uygulanacakOran;
                PosRepository.AdisyonGuncelle(_adisyonId, _masaId, _musteriId, _indirimOrani, "Kapali", _adisyon.Aciklama);
                SonMesaj = string.Format("Masa {0} hesabı kapatıldı · {1} · ₺{2:N2}",
                    _masa.MasaNo, _adisyon.AdisyonNo, net);
                DialogResult = DialogResult.OK;
                Close();
            }
            catch (Exception ex)
            {
                ShowError("Hesap kapatılamadı", ex);
                LoadState(false);
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        // =============================================================
        //  YARDIMCILAR
        // =============================================================
        private void ShowError(string baslik, Exception ex)
        {
            string mesaj = ex.Message;
            SqlException sqlEx = FindSqlException(ex);
            if (sqlEx != null) mesaj = sqlEx.Message;

            SetStatus(baslik + ": " + mesaj);
            MessageBox.Show(baslik + ":\r\n\r\n" + mesaj, baslik, MessageBoxButtons.OK, MessageBoxIcon.Warning);
        }

        private static System.Data.SqlClient.SqlException FindSqlException(Exception ex)
        {
            while (ex != null)
            {
                var sql = ex as System.Data.SqlClient.SqlException;
                if (sql != null) return sql;
                ex = ex.InnerException;
            }
            return null;
        }

        private void SetStatus(string text)
        {
            if (_status != null) _status.Text = text ?? string.Empty;
        }
    }
}
