using System;
using System.Collections.Generic;
using System.Drawing;
using System.Globalization;
using System.Linq;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>
    /// Patron raporu: seçilen ayda en çok sipariş alan garson "Ayın Çalışanı" ilan edilir.
    /// Yalnızca patron modunda (şifre ile) açılabilir; veri sp_AyinCalisani'den gelir.
    /// </summary>
    public class AyinCalisaniForm : Form
    {
        private const int RowHeight = 62;
        private const int RowGap = 8;

        private readonly DateTimePicker _picker;
        private readonly Label _lblDonem;
        private readonly Label _lblSampiyonUst;
        private readonly Label _lblSampiyonAd;
        private readonly Label _lblSampiyonOzet;
        private readonly Label _lblSampiyonAlt;
        private readonly PictureBox _picYildiz;
        private readonly FlowLayoutPanel _list;
        private readonly Label _lblListeBos;
        private readonly ToolStripStatusLabel _status;

        private List<GarsonPerformans> _veri = new List<GarsonPerformans>();
        private bool _hazir;

        public AyinCalisaniForm()
        {
            Text = "Ayın Çalışanı - Restoran Otomasyonu";
            Size = new Size(1040, 760);
            MinimumSize = new Size(900, 640);
            StartPosition = FormStartPosition.CenterParent;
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

            Panel header = Theme.Header("Ayın Çalışanı",
                "Patron raporu · seçili ayda en çok sipariş alan garson", Glyph.Star);
            header.Dock = DockStyle.Fill;

            // ---- gövde ----
            var body = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 5,
                Padding = new Padding(20, 12, 20, 8),
                BackColor = Theme.Cream
            };
            body.RowStyles.Add(new RowStyle(SizeType.Absolute, 50));
            body.RowStyles.Add(new RowStyle(SizeType.Absolute, 176));
            body.RowStyles.Add(new RowStyle(SizeType.Absolute, 36));
            body.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            body.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));

            // dönem seçimi
            var filtre = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
            filtre.Controls.Add(new Label
            {
                Text = "Dönem:",
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(2, 13),
                BackColor = Color.Transparent
            });
            _picker = new DateTimePicker
            {
                Location = new Point(70, 7),
                Width = 190,
                Format = DateTimePickerFormat.Custom,
                CustomFormat = "MMMM yyyy",
                ShowUpDown = true,
                Font = new Font("Segoe UI Semibold", 11f),
                Value = DateTime.Today
            };
            _lblDonem = new Label
            {
                Dock = DockStyle.Right,
                Width = 460,
                TextAlign = ContentAlignment.MiddleRight,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                BackColor = Color.Transparent,
                Text = string.Empty
            };
            filtre.Controls.Add(_picker);
            filtre.Controls.Add(_lblDonem);

            // şampiyon kartı
            var winner = new RoundedPanel
            {
                Dock = DockStyle.Fill,
                BackColor = Theme.CreamSoft,
                BorderColor = Theme.Gold,
                BorderWidth = 2,
                Radius = 16,
                Margin = new Padding(0, 2, 0, 10),
                Padding = new Padding(0)
            };
            _picYildiz = new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Star, Theme.Gold, 62),
                Size = new Size(78, 78),
                Location = new Point(24, 32),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            };
            _lblSampiyonUst = new Label
            {
                Text = "AYIN ÇALIŞANI",
                Font = new Font("Segoe UI Semibold", 9.5f),
                ForeColor = Theme.GoldDark,
                AutoSize = true,
                Location = new Point(116, 20),
                BackColor = Color.Transparent
            };
            _lblSampiyonAd = new Label
            {
                Text = "—",
                Font = new Font("Segoe UI Semibold", 25f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(113, 38),
                BackColor = Color.Transparent
            };
            _lblSampiyonOzet = new Label
            {
                Text = string.Empty,
                Font = new Font("Segoe UI", 11f),
                ForeColor = Theme.TextColor,
                AutoSize = true,
                Location = new Point(117, 96),
                BackColor = Color.Transparent
            };
            _lblSampiyonAlt = new Label
            {
                Text = string.Empty,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(117, 122),
                BackColor = Color.Transparent
            };
            winner.Controls.Add(_picYildiz);
            winner.Controls.Add(_lblSampiyonUst);
            winner.Controls.Add(_lblSampiyonAd);
            winner.Controls.Add(_lblSampiyonOzet);
            winner.Controls.Add(_lblSampiyonAlt);

            // sıralama başlığı
            var listeBaslik = new Label
            {
                Text = "Tüm Garsonların Sıralaması",
                Font = new Font("Segoe UI Semibold", 12f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(0, 6),
                BackColor = Color.Transparent
            };
            var listePanel = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
            listePanel.Controls.Add(listeBaslik);

            // sıralama listesi
            var listeAlan = new Panel { Dock = DockStyle.Fill, BackColor = Color.Transparent };
            _list = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.TopDown,
                WrapContents = false,
                AutoScroll = true,
                BackColor = Color.Transparent,
                Padding = new Padding(0, 0, 8, 0)
            };
            _lblListeBos = new Label
            {
                Dock = DockStyle.Fill,
                TextAlign = ContentAlignment.MiddleCenter,
                Font = Theme.Base,
                ForeColor = Theme.Muted,
                Text = "Bu dönemde kayıtlı garson yok.",
                BackColor = Color.Transparent,
                Visible = false
            };
            _list.Resize += delegate { ResizeRows(); };
            listeAlan.Controls.Add(_list);
            listeAlan.Controls.Add(_lblListeBos);

            var not = new Label
            {
                Text = "Bu rapor yalnızca patron modunda görüntülenebilir  ·  kaynak: sp_AyinCalisani  ·  sıralama sipariş satırı sayısına göre yapılır",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                Dock = DockStyle.Fill,
                TextAlign = ContentAlignment.MiddleLeft,
                BackColor = Color.Transparent
            };

            body.Controls.Add(filtre, 0, 0);
            body.Controls.Add(winner, 0, 1);
            body.Controls.Add(listePanel, 0, 2);
            body.Controls.Add(listeAlan, 0, 3);
            body.Controls.Add(not, 0, 4);

            var strip = new StatusStrip { BackColor = Theme.BurgundyDark, SizingGrip = false, Dock = DockStyle.Fill };
            _status = new ToolStripStatusLabel("Hazır") { ForeColor = Color.White };
            strip.Items.Add(_status);

            page.Controls.Add(header, 0, 0);
            page.Controls.Add(body, 0, 1);
            page.Controls.Add(strip, 0, 2);
            Controls.Add(page);

            _picker.ValueChanged += delegate
            {
                if (_hazir) LoadRapor();
            };
            Load += delegate
            {
                _hazir = true;
                LoadRapor();
            };
            Shown += delegate { ResizeRows(); };
            KeyDown += delegate(object sender, KeyEventArgs e)
            {
                if (e.KeyCode == Keys.Escape) Close();
            };
        }

        // =============================================================
        //  VERİ
        // =============================================================
        private void LoadRapor()
        {
            try
            {
                DateTime secili = _picker.Value;
                _veri = PosRepository.AyinCalisani(secili.Year, secili.Month);
                string donem = DonemAdi(secili);

                _lblDonem.Text = string.Format("{0}  ·  {1} garson", donem, _veri.Count);

                GarsonPerformans sampiyon = _veri.FirstOrDefault(g => g.SiparisSayisi > 0);
                if (sampiyon != null)
                {
                    _lblSampiyonUst.Text = "AYIN ÇALIŞANI";
                    _lblSampiyonAd.Text = sampiyon.AdSoyad;
                    _lblSampiyonOzet.Text = string.Format("{0} sipariş satırı   ·   {1} ürün   ·   ₺{2:N2} ciro",
                        sampiyon.SiparisSayisi, sampiyon.ToplamAdet, sampiyon.Ciro);
                    _lblSampiyonAlt.Text = donem + " döneminde en çok sipariş alan garson";
                    _picYildiz.Image = Theme.GlyphImage(Glyph.Star, Theme.Gold, 62);
                    _status.Text = donem + " · Ayın çalışanı: " + sampiyon.AdSoyad;
                }
                else
                {
                    _lblSampiyonUst.Text = "AYIN ÇALIŞANI";
                    _lblSampiyonAd.Text = "Bu dönemde sipariş alınmadı";
                    _lblSampiyonOzet.Text = "Sipariş girildikçe en çok sipariş alan garson burada görünür.";
                    _lblSampiyonAlt.Text = donem;
                    _picYildiz.Image = Theme.GlyphImage(Glyph.Star, Theme.Border, 62);
                    _status.Text = donem + " · Sipariş kaydı yok";
                }

                _list.Visible = _veri.Count > 0;
                _lblListeBos.Visible = _veri.Count == 0;
                if (_veri.Count == 0) _lblListeBos.BringToFront();

                RenderList();
            }
            catch (Exception ex)
            {
                _status.Text = "Rapor yüklenemedi.";
                MessageBox.Show("Ayın çalışanı raporu yüklenemedi:\n\n" + ex.Message,
                    "Rapor hatası", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }

        private static string DonemAdi(DateTime date)
        {
            string text = date.ToString("MMMM yyyy", new CultureInfo("tr-TR"));
            return char.ToUpper(text[0], new CultureInfo("tr-TR")) + text.Substring(1);
        }

        private void RenderList()
        {
            _list.SuspendLayout();
            _list.Controls.Clear();

            int maxSiparis = _veri.Count == 0 ? 0 : _veri.Max(g => g.SiparisSayisi);
            int width = Math.Max(640, _list.ClientSize.Width - 26);

            foreach (GarsonPerformans garson in _veri)
            {
                _list.Controls.Add(BuildRow(garson, width, maxSiparis));
            }

            _list.ResumeLayout();
        }

        // =============================================================
        //  SATIR
        // =============================================================
        private Control BuildRow(GarsonPerformans g, int width, int maxSiparis)
        {
            bool birinci = g.Sira == 1 && g.SiparisSayisi > 0;

            var row = new RoundedPanel
            {
                Size = new Size(width, RowHeight),
                Radius = 10,
                BorderColor = birinci ? Theme.Gold : Theme.Border,
                BorderWidth = birinci ? 2 : 1,
                BackColor = birinci ? Color.FromArgb(255, 248, 234) : Theme.Card,
                Margin = new Padding(0, 0, 0, RowGap),
                Padding = new Padding(0)
            };

            // sıra rozeti
            Color rankBack;
            Color rankFore;
            if (g.Sira == 1) { rankBack = Theme.Gold; rankFore = Color.White; }
            else if (g.Sira == 2) { rankBack = ColorTranslator.FromHtml("#B9BDC2"); rankFore = Color.White; }
            else if (g.Sira == 3) { rankBack = ColorTranslator.FromHtml("#C98B5B"); rankFore = Color.White; }
            else { rankBack = Color.FromArgb(239, 231, 218); rankFore = Theme.Muted; }

            var rank = new Label
            {
                Text = g.Sira.ToString(),
                Location = new Point(14, 15),
                Size = new Size(32, 32),
                TextAlign = ContentAlignment.MiddleCenter,
                BackColor = rankBack,
                ForeColor = rankFore,
                Font = new Font("Segoe UI Semibold", 11f)
            };

            // ad + alt bilgi
            const int nameLeft = 58;
            const int nameWidth = 220;

            var name = new Label
            {
                Text = g.AdSoyad,
                Location = new Point(nameLeft, 10),
                Size = new Size(nameWidth, 22),
                AutoEllipsis = true,
                Font = new Font("Segoe UI Semibold", 11f),
                ForeColor = birinci ? Theme.Burgundy : Theme.TextColor,
                BackColor = Color.Transparent
            };
            var alt = new Label
            {
                Text = (g.AktifMi ? "Aktif" : "Pasif") + string.Format("  ·  ₺{0:N2} ciro", g.Ciro),
                Location = new Point(nameLeft, 33),
                Size = new Size(nameWidth, 18),
                AutoEllipsis = true,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                BackColor = Color.Transparent
            };

            // oransal çubuk
            const int trackLeft = 292;
            int trackWidth = Math.Max(60, width - trackLeft - 238);
            var track = new Panel
            {
                Location = new Point(trackLeft, 22),
                Size = new Size(trackWidth, 18),
                BackColor = Color.FromArgb(241, 233, 220),
                Anchor = AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right
            };
            var bar = new Panel
            {
                Location = new Point(0, 0),
                Height = 18,
                Width = 0,
                BackColor = birinci ? Theme.Gold : Color.FromArgb(199, 168, 124)
            };
            track.Controls.Add(bar);

            double oran = maxSiparis > 0 ? (double)g.SiparisSayisi / maxSiparis : 0;
            Action uygula = delegate
            {
                int w = (int)Math.Round(track.Width * oran);
                if (g.SiparisSayisi > 0 && w < 10) w = 10;
                if (w > track.Width) w = track.Width;
                bar.Width = w;
            };
            track.Resize += delegate { uygula(); };
            uygula();

            // sağ blok: sipariş / ürün / ciro
            var sayi = new Label
            {
                Text = g.SiparisSayisi + " sipariş",
                Location = new Point(width - 224, 11),
                Size = new Size(92, 22),
                TextAlign = ContentAlignment.MiddleRight,
                Font = new Font("Segoe UI Semibold", 10.5f),
                ForeColor = Theme.TextColor,
                BackColor = Color.Transparent,
                Anchor = AnchorStyles.Top | AnchorStyles.Right
            };
            var urun = new Label
            {
                Text = g.ToplamAdet + " ürün",
                Location = new Point(width - 224, 33),
                Size = new Size(92, 18),
                TextAlign = ContentAlignment.MiddleRight,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                BackColor = Color.Transparent,
                Anchor = AnchorStyles.Top | AnchorStyles.Right
            };
            var ciro = new Label
            {
                Text = string.Format("₺{0:N2}", g.Ciro),
                Location = new Point(width - 126, 11),
                Size = new Size(112, 22),
                TextAlign = ContentAlignment.MiddleRight,
                Font = new Font("Segoe UI Semibold", 10.5f),
                ForeColor = Theme.GreenText,
                BackColor = Color.Transparent,
                Anchor = AnchorStyles.Top | AnchorStyles.Right
            };
            var ciroAlt = new Label
            {
                Text = "ciro",
                Location = new Point(width - 126, 33),
                Size = new Size(112, 18),
                TextAlign = ContentAlignment.MiddleRight,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                BackColor = Color.Transparent,
                Anchor = AnchorStyles.Top | AnchorStyles.Right
            };

            row.Controls.Add(rank);
            row.Controls.Add(name);
            row.Controls.Add(alt);
            row.Controls.Add(track);
            row.Controls.Add(sayi);
            row.Controls.Add(urun);
            row.Controls.Add(ciro);
            row.Controls.Add(ciroAlt);
            return row;
        }

        private void ResizeRows()
        {
            if (_list.Controls.Count == 0) return;
            int width = Math.Max(640, _list.ClientSize.Width - 26);
            _list.SuspendLayout();
            foreach (Control control in _list.Controls)
            {
                if (control.Width != width) control.Width = width;
            }
            _list.ResumeLayout();
        }
    }
}
