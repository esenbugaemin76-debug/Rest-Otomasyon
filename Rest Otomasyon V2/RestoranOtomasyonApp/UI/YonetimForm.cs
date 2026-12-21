using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Reflection;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.Forms;

namespace RestoranOtomasyonApp.UI
{
    /// <summary>
    /// Yönetim Paneli (eski ana ekran). Yalnızca patron modunda açılır.
    /// Tablo formları [Screen] özniteliği ile otomatik bulunur; her tablo için bir kart üretilir.
    /// Kartlar tıklanınca ilgili CRUD ekranı açılır.
    /// </summary>
    public class YonetimForm : Form
    {
        private readonly ToolTip _tip = new ToolTip { InitialDelay = 250, AutoPopDelay = 9000 };
        private readonly List<Type> _screenTypes = new List<Type>();

        private Label _connLabel;
        private ToolStripStatusLabel _statusLabel;
        private Label _masaValue;
        private Label _adisyonValue;
        private Label _menuValue;
        private Label _siparisValue;
        private Button _btnTest;

        public YonetimForm()
        {
            BuildUi();
            Load += delegate
            {
                LoadStats();
                if (!Db.TestConnection(out string error))
                {
                    SetConnection(false, "Bağlantı yok: " + error);
                }
            };
            KeyDown += delegate(object sender, KeyEventArgs e)
            {
                if (e.KeyCode == Keys.F5)
                {
                    LoadStats();
                    e.Handled = true;
                }
            };
        }

        // =============================================================
        //  ARAYÜZ
        // =============================================================
        private void BuildUi()
        {
            Text = "Yönetim Paneli - Restoran Otomasyonu";
            Size = new Size(1380, 900);
            MinimumSize = new Size(1180, 740);
            StartPosition = FormStartPosition.CenterParent;
            KeyPreview = true;
            Theme.Apply(this);

            var page = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 4,
                Padding = new Padding(0)
            };
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 118));
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 106));
            page.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 26));

            page.Controls.Add(BuildHeader(), 0, 0);
            page.Controls.Add(BuildStats(), 0, 1);
            page.Controls.Add(BuildTableArea(), 0, 2);
            page.Controls.Add(BuildStatusBar(), 0, 3);

            Controls.Add(page);
        }

        private Control BuildHeader()
        {
            var header = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Burgundy };

            var icon = new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Shop, Theme.Gold, 56),
                Size = new Size(60, 60),
                Location = new Point(22, 20),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            };

            var title = new Label
            {
                Text = "Yönetim Paneli",
                Font = new Font("Segoe UI Semibold", 24f),
                ForeColor = Color.White,
                AutoSize = true,
                Location = new Point(94, 12),
                BackColor = Color.Transparent
            };
            var subtitle = new Label
            {
                Text = "MSSQL · Stored procedure tabanlı satış, adisyon ve tedarik yönetimi",
                Font = new Font("Segoe UI", 10.5f),
                ForeColor = Color.FromArgb(240, 214, 160),
                AutoSize = true,
                Location = new Point(97, 62),
                BackColor = Color.Transparent
            };
            var summary = new Label
            {
                Text = "10 tablo  ·  42 stored procedure  ·  10 trigger  ·  13 view  ·  16 index",
                Font = new Font("Segoe UI", 8.5f),
                ForeColor = Color.FromArgb(214, 184, 151),
                AutoSize = true,
                Location = new Point(98, 88),
                BackColor = Color.Transparent
            };

            var right = new Panel
            {
                Dock = DockStyle.Right,
                Width = 486,
                BackColor = Color.Transparent
            };
            var rightLayout = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 2,
                Padding = new Padding(0, 14, 16, 10)
            };
            rightLayout.RowStyles.Add(new RowStyle(SizeType.Absolute, 26));
            rightLayout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            _connLabel = new Label
            {
                Dock = DockStyle.Fill,
                Text = "●  Bağlantı denetleniyor…",
                Font = Theme.Small,
                ForeColor = Color.FromArgb(240, 214, 160),
                TextAlign = ContentAlignment.MiddleRight,
                AutoEllipsis = true
            };

            var buttons = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.LeftToRight,
                WrapContents = false,
                Padding = new Padding(0, 8, 0, 0),
                BackColor = Color.Transparent
            };

            _btnTest = Theme.MakeButton("Bağlantı Testi", Glyph.Globe, Theme.BurgundyDark,
                "Sunucuya bağlanmayı dener ve sonucu gösterir.", _tip, 144, 34);
            _btnTest.FlatAppearance.BorderSize = 1;
            _btnTest.FlatAppearance.BorderColor = Theme.Gold;
            _btnTest.ForeColor = Theme.Gold;
            _btnTest.Image = Theme.GlyphImage(Glyph.Globe, Theme.Gold, 18);
            _btnTest.Click += delegate { TestConnection(); };

            Button btnLogs = Theme.MakeButton("İşlem Günlükleri", Glyph.History, Theme.GoldDark,
                "Tüm trigger denetim kayıtlarını açar.", _tip, 174, 34);
            btnLogs.Click += delegate { OpenLogs(null); };

            Button btnRefresh = Theme.MakeButton("Yenile", Glyph.Refresh, Theme.Gray,
                "Özet sayıları ve bağlantı durumunu yeniler (F5).", _tip, 104, 34);
            btnRefresh.Click += delegate { LoadStats(); };

            buttons.Controls.Add(_btnTest);
            buttons.Controls.Add(btnLogs);
            buttons.Controls.Add(btnRefresh);

            rightLayout.Controls.Add(_connLabel, 0, 0);
            rightLayout.Controls.Add(buttons, 0, 1);
            right.Controls.Add(rightLayout);

            header.Controls.Add(right);
            header.Controls.Add(icon);
            header.Controls.Add(title);
            header.Controls.Add(subtitle);
            header.Controls.Add(summary);
            header.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 3, BackColor = Theme.Gold });
            return header;
        }

        private Control BuildStats()
        {
            var panel = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Cream };

            var layout = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 4,
                RowCount = 1,
                Padding = new Padding(18, 10, 18, 12)
            };
            for (int i = 0; i < 4; i++)
                layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 25));

            _masaValue = null;
            layout.Controls.Add(StatCard(Glyph.Home, "Aktif masa", Theme.Burgundy, out _masaValue), 0, 0);
            layout.Controls.Add(StatCard(Glyph.Cart, "Açık adisyon", Theme.Green, out _adisyonValue), 1, 0);
            layout.Controls.Add(StatCard(Glyph.List, "Satıştaki menü", Theme.GoldDark, out _menuValue), 2, 0);
            layout.Controls.Add(StatCard(Glyph.Document, "Sipariş satırı", Theme.Blue, out _siparisValue), 3, 0);

            panel.Controls.Add(layout);
            return panel;
        }

        private Control StatCard(string glyph, string caption, Color accent, out Label valueLabel)
        {
            var card = new RoundedPanel
            {
                Dock = DockStyle.Fill,
                BackColor = Theme.Card,
                Margin = new Padding(0, 0, 14, 0),
                Padding = new Padding(18, 10, 12, 10)
            };

            var value = new Label
            {
                Text = "—",
                Font = Theme.Big,
                ForeColor = accent,
                AutoSize = true,
                Location = new Point(18, 12),
                BackColor = Color.Transparent
            };
            var text = new Label
            {
                Text = caption,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(20, 52),
                BackColor = Color.Transparent
            };
            var picture = new PictureBox
            {
                Image = Theme.GlyphImage(glyph, accent, 34),
                Size = new Size(40, 40),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent,
                Anchor = AnchorStyles.Top | AnchorStyles.Right,
                Location = new Point(card.Width - 58, 16)
            };

            card.Controls.Add(picture);
            card.Controls.Add(value);
            card.Controls.Add(text);
            valueLabel = value;
            return card;
        }

        private Control BuildTableArea()
        {
            var area = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 2,
                Padding = new Padding(18, 8, 18, 0),
                BackColor = Theme.Cream
            };
            area.RowStyles.Add(new RowStyle(SizeType.Absolute, 36));
            area.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            var heading = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
            var title = new Label
            {
                Text = "Tablolar",
                Font = new Font("Segoe UI Semibold", 13f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(0, 5),
                BackColor = Color.Transparent
            };
            var hint = new Label
            {
                Text = "Her tablo için ayrı ekran · ekleme, güncelleme ve silme işlemleri stored procedure ile yapılır",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                Dock = DockStyle.Right,
                Width = 690,
                TextAlign = ContentAlignment.MiddleRight,
                BackColor = Color.Transparent
            };
            heading.Controls.Add(hint);
            heading.Controls.Add(title);

            var cards = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                AutoScroll = true,
                WrapContents = true,
                BackColor = Color.Transparent,
                Padding = new Padding(0, 4, 0, 8),
                Margin = new Padding(0)
            };

            var screens = Assembly.GetExecutingAssembly()
                .GetTypes()
                .Select(type => new { Type = type, Attr = type.GetCustomAttribute<ScreenAttribute>() })
                .Where(x => x.Attr != null && !x.Type.IsAbstract && typeof(Form).IsAssignableFrom(x.Type))
                .OrderBy(x => x.Attr.Order)
                .ToList();

            foreach (var screen in screens)
            {
                _screenTypes.Add(screen.Type);
                cards.Controls.Add(BuildScreenCard(screen.Type, screen.Attr));
            }

            area.Controls.Add(heading, 0, 0);
            area.Controls.Add(cards, 0, 1);
            return area;
        }

        private Control BuildScreenCard(Type formType, ScreenAttribute screen)
        {
            var card = new RoundedPanel
            {
                Size = new Size(408, 112),
                Margin = new Padding(0, 0, 16, 12),
                BackColor = Theme.Card,
                BorderColor = Theme.Border,
                Cursor = Cursors.Hand,
                Padding = new Padding(0)
            };

            var icon = new PictureBox
            {
                Image = Theme.GlyphImage(screen.Glyph, Theme.Burgundy, 32),
                Size = new Size(42, 42),
                Location = new Point(18, 14),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };
            var title = new Label
            {
                Text = screen.Title,
                Font = new Font("Segoe UI Semibold", 13f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(68, 10),
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };
            var description = new Label
            {
                Text = screen.Description,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = false,
                Size = new Size(318, 34),
                Location = new Point(69, 38),
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };

            Color badgeBack = screen.Badge != null
                ? Color.FromArgb(246, 227, 195)
                : Color.FromArgb(239, 234, 226);
            Color badgeFore = screen.Badge != null
                ? Color.FromArgb(122, 83, 16)
                : Theme.Gray;

            var badge = Theme.Badge(screen.Badge ?? "CRUD", badgeBack, badgeFore);
            badge.Location = new Point(68, 76);
            badge.Cursor = Cursors.Hand;

            var arrow = new Label
            {
                Text = "Aç  ›",
                Font = new Font("Segoe UI Semibold", 9f),
                ForeColor = Theme.GoldDark,
                AutoSize = true,
                Location = new Point(332, 76),
                BackColor = Color.Transparent,
                Cursor = Cursors.Hand
            };

            card.Controls.Add(icon);
            card.Controls.Add(title);
            card.Controls.Add(description);
            card.Controls.Add(badge);
            card.Controls.Add(arrow);

            _tip.SetToolTip(card, screen.Title + " ekranını açar.");
            _tip.SetToolTip(icon, screen.Title + " ekranını açar.");

            Action enter = delegate
            {
                card.BackColor = Color.FromArgb(255, 248, 235);
                card.BorderColor = Theme.Gold;
            };
            Action leave = delegate
            {
                card.BackColor = Theme.Card;
                card.BorderColor = Theme.Border;
            };
            Action open = delegate { OpenScreen(formType, screen.Title); };

            WireCard(card, enter, leave, open);
            return card;
        }

        private static void WireCard(Control control, Action enter, Action leave, Action click)
        {
            control.MouseEnter += delegate { enter(); };
            control.MouseLeave += delegate { leave(); };
            control.Click += delegate { click(); };

            foreach (Control child in control.Controls)
            {
                WireCard(child, enter, leave, click);
            }
        }

        private Control BuildStatusBar()
        {
            var strip = new StatusStrip
            {
                BackColor = Theme.BurgundyDark,
                SizingGrip = false,
                Dock = DockStyle.Fill
            };
            _statusLabel = new ToolStripStatusLabel("Hazır") { ForeColor = Color.White };
            var version = new ToolStripStatusLabel("v2.0 · WinForms / .NET Framework 4.8")
            {
                ForeColor = Color.FromArgb(214, 184, 151),
                Alignment = ToolStripItemAlignment.Right
            };
            strip.Items.Add(_statusLabel);
            strip.Items.Add(version);
            return strip;
        }

        // =============================================================
        //  VERİ / DURUM
        // =============================================================
        private void LoadStats()
        {
            try
            {
                int masa = Db.Table("sp_Masalar_Listele").Rows.Count;
                int acik = Db.Table("sp_Adisyonlar_Listele", Db.P("@Durum", "Acik")).Rows.Count;
                int menu = Db.Table("sp_Menuler_Listele", Db.P("@SadeceAktif", true)).Rows.Count;
                int siparis = Db.Table("sp_Siparisler_Listele").Rows.Count;

                if (_masaValue != null) _masaValue.Text = masa.ToString();
                if (_adisyonValue != null) _adisyonValue.Text = acik.ToString();
                if (_menuValue != null) _menuValue.Text = menu.ToString();
                if (_siparisValue != null) _siparisValue.Text = siparis.ToString();

                SetConnection(true, null);
                if (_statusLabel != null)
                    _statusLabel.Text = string.Format(
                        "Bağlantı kuruldu · {0} masa, {1} açık adisyon, {2} sipariş satırı", masa, acik, siparis);
            }
            catch (Exception ex)
            {
                SetConnection(false, ex.Message);
                SetStatPlaceholder();
                if (_statusLabel != null) _statusLabel.Text = "Veritabanına ulaşılamadı.";
            }
        }

        private void SetStatPlaceholder()
        {
            if (_masaValue != null) _masaValue.Text = "—";
            if (_adisyonValue != null) _adisyonValue.Text = "—";
            if (_menuValue != null) _menuValue.Text = "—";
            if (_siparisValue != null) _siparisValue.Text = "—";
        }

        private void TestConnection()
        {
            Cursor = Cursors.WaitCursor;
            try
            {
                if (Db.TestConnection(out string error))
                {
                    SetConnection(true, null);
                    LoadStats();
                    MessageBox.Show(
                        "Bağlantı başarılı.\n\nSunucu / veritabanı: " + Db.Describe(),
                        "Bağlantı testi", MessageBoxButtons.OK, MessageBoxIcon.Information);
                }
                else
                {
                    SetConnection(false, error);
                    MessageBox.Show(
                        "Bağlantı kurulamadı.\n\n" + error +
                        "\n\nApp.config içindeki \"RestoranDb\" bağlantı dizesini denetleyin.",
                        "Bağlantı testi", MessageBoxButtons.OK, MessageBoxIcon.Error);
                }
            }
            finally
            {
                Cursor = Cursors.Default;
            }
        }

        private void SetConnection(bool ok, string error)
        {
            if (_connLabel == null) return;
            _connLabel.Text = ok
                ? "●  " + Db.Describe()
                : "●  " + (string.IsNullOrEmpty(error) ? "Bağlantı yok" : "Bağlantı yok");
            _connLabel.ForeColor = ok ? Color.FromArgb(158, 220, 170) : Color.FromArgb(255, 154, 142);
            _connLabel.Tag = error;
            if (_connLabel.Tag != null)
                _tip.SetToolTip(_connLabel, Convert.ToString(_connLabel.Tag));
            else
                _tip.SetToolTip(_connLabel, Db.Describe());
        }

        // =============================================================
        //  EKRAN AÇMA
        // =============================================================
        private void OpenScreen(Type formType, string title)
        {
            try
            {
                var form = (Form)Activator.CreateInstance(formType);
                form.ShowDialog(this);
                LoadStats();
            }
            catch (Exception ex)
            {
                MessageBox.Show(
                    title + " ekranı açılamadı:\n\n" + ex.Message,
                    "Ekran hatası", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private void OpenLogs(string tableName)
        {
            try
            {
                using (var form = new LogForm(tableName))
                {
                    form.ShowDialog(this);
                }
                LoadStats();
            }
            catch (Exception ex)
            {
                MessageBox.Show("İşlem günlükleri açılamadı:\n\n" + ex.Message,
                    "Ekran hatası", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }
    }
}
