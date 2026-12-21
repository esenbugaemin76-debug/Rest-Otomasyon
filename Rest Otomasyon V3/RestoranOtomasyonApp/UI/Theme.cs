using System;
using System.Collections.Generic;
using System.Data;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.Reflection;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace RestoranOtomasyonApp.UI
{
    /// <summary>Segoe MDL2 Assets ikon kodları (Windows 10 / 11).</summary>
    public static class Glyph
    {
        public const string Add = "\uE710";
        public const string Edit = "\uE70F";
        public const string Delete = "\uE74D";
        public const string Refresh = "\uE72C";
        public const string Search = "\uE721";
        public const string Cancel = "\uE711";
        public const string Home = "\uE80F";
        public const string History = "\uE81C";
        public const string People = "\uE716";
        public const string Shop = "\uE719";
        public const string Tag = "\uE8EC";
        public const string List = "\uE8FD";
        public const string Document = "\uE8A5";
        public const string Cart = "\uE7BF";
        public const string Chart = "\uE9D2";
        public const string View = "\uE7B3";
        public const string Calendar = "\uE787";
        public const string Flash = "\uE945";
        public const string Filter = "\uE71C";
        public const string Link = "\uE71B";
        public const string Check = "\uE73E";
        public const string Warning = "\uE7BA";
        public const string Error = "\uE783";
        public const string Save = "\uE74E";
        public const string Globe = "\uE774";
        public const string Grid = "\uE80A";
        public const string Clock = "\uE823";
        public const string Info = "\uE946";
        public const string Contact = "\uE77B";
        public const string Lock = "\uE72E";
        public const string Star = "\uE735";
        public const string Remove = "\uE738";
    }

    /// <summary>Restoran temasına uygun renkler, yazı tipleri ve yardımcı kontrol üreticileri.</summary>
    public static class Theme
    {
        // ---- Renk paleti (canlı ve ayırt edici) ----
        public static readonly Color Burgundy = ColorTranslator.FromHtml("#7A1F3D");
        public static readonly Color BurgundyDark = ColorTranslator.FromHtml("#4A0E22");
        public static readonly Color Gold = ColorTranslator.FromHtml("#F2B233");
        public static readonly Color GoldDark = ColorTranslator.FromHtml("#B47B0A");
        public static readonly Color Cream = ColorTranslator.FromHtml("#FFF8EF");
        public static readonly Color RowAlt = ColorTranslator.FromHtml("#FBF1E3");
        public static readonly Color Card = Color.White;
        public static readonly Color Green = ColorTranslator.FromHtml("#2F9E6B");
        public static readonly Color Blue = ColorTranslator.FromHtml("#2E7DD1");
        public static readonly Color Red = ColorTranslator.FromHtml("#D63B3B");
        public static readonly Color Gray = ColorTranslator.FromHtml("#6B6B6B");
        public static readonly Color TextColor = ColorTranslator.FromHtml("#2B2B2B");
        public static readonly Color Muted = ColorTranslator.FromHtml("#7E6E5E");
        public static readonly Color Border = ColorTranslator.FromHtml("#EAD7BC");

        // ---- Garson ekranı durum renkleri ----
        public static readonly Color Amber = ColorTranslator.FromHtml("#E07B00");
        public static readonly Color AmberSoft = ColorTranslator.FromHtml("#FDEFD9");
        public static readonly Color AmberText = ColorTranslator.FromHtml("#9A5200");
        public static readonly Color GreenSoft = ColorTranslator.FromHtml("#E4F6EC");
        public static readonly Color GreenText = ColorTranslator.FromHtml("#1B6B47");
        public static readonly Color BorderSoft = ColorTranslator.FromHtml("#EADFCB");
        public static readonly Color CreamSoft = ColorTranslator.FromHtml("#FDF8F1");
        public static readonly Color HoverCard = ColorTranslator.FromHtml("#FFF6E2");
        public static readonly Color RedSoft = ColorTranslator.FromHtml("#FDEBEA");

        // ---- Masa durum renkleri: DOLU = kırmızı, REZERVE = sarı, BOŞ = yeşil ----
        public static readonly Color DoluRed = ColorTranslator.FromHtml("#D63B3B");
        public static readonly Color DoluDark = ColorTranslator.FromHtml("#A12424");
        public static readonly Color DoluSoft = ColorTranslator.FromHtml("#FFF3F2");
        public static readonly Color DoluHover = ColorTranslator.FromHtml("#FFE5E3");
        public static readonly Color DoluBorder = ColorTranslator.FromHtml("#F2B8B8");

        public static readonly Color RezerveYellow = ColorTranslator.FromHtml("#F5B400");
        public static readonly Color RezerveDark = ColorTranslator.FromHtml("#6E4B00");
        public static readonly Color RezerveSoft = ColorTranslator.FromHtml("#FFFAE3");
        public static readonly Color RezerveHover = ColorTranslator.FromHtml("#FFF1BE");
        public static readonly Color RezerveBorder = ColorTranslator.FromHtml("#F0D37A");

        public static readonly Color BosGreen = ColorTranslator.FromHtml("#2F9E6B");
        public static readonly Color BosDark = ColorTranslator.FromHtml("#1B6B47");
        public static readonly Color BosSoft = ColorTranslator.FromHtml("#F1FBF6");
        public static readonly Color BosHover = ColorTranslator.FromHtml("#E0F5EB");
        public static readonly Color BosBorder = ColorTranslator.FromHtml("#B9E3CE");

        // ---- Yazı tipleri ----
        public static readonly Font Base = new Font("Segoe UI", 10f);
        public static readonly Font SemiBold = new Font("Segoe UI Semibold", 10f);
        public static readonly Font Title = new Font("Segoe UI Semibold", 17f);
        public static readonly Font Small = new Font("Segoe UI", 9f);
        public static readonly Font Big = new Font("Segoe UI Semibold", 22f);

        // ---- İkon üretimi ----
        private static readonly Dictionary<string, Bitmap> IconCache = new Dictionary<string, Bitmap>();

        /// <summary>Bir MDL2 glyph'ini istenen renk ve boyutta bitmap olarak çizer.</summary>
        public static Bitmap GlyphImage(string glyph, Color color, int size)
        {
            string key = glyph + "|" + color.ToArgb() + "|" + size;
            Bitmap cached;
            if (IconCache.TryGetValue(key, out cached)) return cached;

            var bitmap = new Bitmap(size, size);
            using (Graphics g = Graphics.FromImage(bitmap))
            using (var font = new Font("Segoe MDL2 Assets", size * 0.72f, FontStyle.Regular, GraphicsUnit.Pixel))
            using (var brush = new SolidBrush(color))
            using (var format = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
            {
                g.SmoothingMode = SmoothingMode.AntiAlias;
                g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
                g.DrawString(glyph, font, brush, new RectangleF(0, 0, size, size), format);
            }
            IconCache[key] = bitmap;
            return bitmap;
        }

        private static Icon _appIcon;

        /// <summary>Pencere ve görev çubuğu simgesi (bordo daire içinde altın mağaza ikonu).</summary>
        public static Icon AppIcon
        {
            get
            {
                if (_appIcon == null)
                {
                    var bitmap = new Bitmap(32, 32);
                    using (Graphics g = Graphics.FromImage(bitmap))
                    using (var brush = new SolidBrush(Burgundy))
                    {
                        g.SmoothingMode = SmoothingMode.AntiAlias;
                        g.FillEllipse(brush, 0, 0, 31, 31);
                        g.DrawImage(GlyphImage(Glyph.Shop, Gold, 20), 6, 6);
                    }
                    _appIcon = Icon.FromHandle(bitmap.GetHicon());
                }
                return _appIcon;
            }
        }

        /// <summary>Formun temel görünümünü (zemin, yazı tipi, simge) ayarlar.</summary>
        public static void Apply(Form form)
        {
            form.BackColor = Cream;
            form.Font = Base;
            form.Icon = AppIcon;
        }

        // ---- Ortak kontroller ----

        /// <summary>Formun üstündeki bordo başlık şeridi.</summary>
        public static Panel Header(string title, string subtitle, string glyph)
        {
            var panel = new Panel { Dock = DockStyle.Top, Height = 80, BackColor = Burgundy };

            var picture = new PictureBox
            {
                Image = GlyphImage(glyph, Gold, 40),
                SizeMode = PictureBoxSizeMode.CenterImage,
                Location = new Point(18, 14),
                Size = new Size(52, 52),
                BackColor = Color.Transparent
            };
            var titleLabel = new Label
            {
                Text = title,
                ForeColor = Color.White,
                Font = Title,
                AutoSize = true,
                Location = new Point(78, 9),
                BackColor = Color.Transparent
            };
            var subtitleLabel = new Label
            {
                Text = subtitle,
                ForeColor = Color.FromArgb(240, 214, 160),
                Font = Small,
                AutoSize = true,
                Location = new Point(80, 48),
                BackColor = Color.Transparent
            };
            var goldLine = new Panel { Dock = DockStyle.Bottom, Height = 3, BackColor = Gold };

            panel.Controls.Add(picture);
            panel.Controls.Add(titleLabel);
            panel.Controls.Add(subtitleLabel);
            panel.Controls.Add(goldLine);
            return panel;
        }

        /// <summary>İkonlu, düz (flat) renkli buton. ToolTip ile kullanıcıya ne yaptığını söyler.</summary>
        public static Button MakeButton(string text, string glyph, Color back, string tip, ToolTip toolTip, int width, int height)
        {
            var button = new Button
            {
                Text = text,
                Width = width,
                Height = height,
                FlatStyle = FlatStyle.Flat,
                BackColor = back,
                ForeColor = Color.White,
                Font = SemiBold,
                Cursor = Cursors.Hand,
                Image = GlyphImage(glyph, Color.White, 20),
                ImageAlign = ContentAlignment.MiddleLeft,
                TextImageRelation = TextImageRelation.ImageBeforeText,
                TextAlign = ContentAlignment.MiddleCenter,
                Padding = new Padding(10, 0, 6, 0),
                Margin = new Padding(0, 0, 8, 8),
                UseVisualStyleBackColor = false,
                AutoEllipsis = true
            };
            button.FlatAppearance.BorderSize = 0;
            button.FlatAppearance.MouseOverBackColor = ControlPaint.Light(back, 0.25f);
            button.FlatAppearance.MouseDownBackColor = ControlPaint.Dark(back, 0.1f);
            if (toolTip != null && !string.IsNullOrEmpty(tip)) toolTip.SetToolTip(button, tip);
            return button;
        }

        public static Label FieldLabel(string text, int width)
        {
            return new Label
            {
                Text = text,
                Width = width,
                Height = 22,
                Font = SemiBold,
                ForeColor = Burgundy,
                Margin = new Padding(0, 8, 0, 2),
                TextAlign = ContentAlignment.BottomLeft
            };
        }

        public static Label SectionTitle(string text)
        {
            return new Label
            {
                Text = text,
                AutoSize = true,
                Font = new Font("Segoe UI Semibold", 13f),
                ForeColor = Burgundy,
                Margin = new Padding(0, 14, 0, 8)
            };
        }

        public static Label Badge(string text, Color back, Color fore)
        {
            return new Label
            {
                Text = text,
                AutoSize = true,
                BackColor = back,
                ForeColor = fore,
                Font = new Font("Segoe UI Semibold", 8f),
                Padding = new Padding(8, 3, 8, 3),
                Margin = new Padding(0, 0, 0, 0)
            };
        }

        // ---- DataGridView ----

        public static void StyleGrid(DataGridView grid)
        {
            grid.BorderStyle = BorderStyle.None;
            grid.BackgroundColor = Card;
            grid.EnableHeadersVisualStyles = false;
            grid.ColumnHeadersDefaultCellStyle.BackColor = Burgundy;
            grid.ColumnHeadersDefaultCellStyle.ForeColor = Color.White;
            grid.ColumnHeadersDefaultCellStyle.Font = SemiBold;
            grid.ColumnHeadersDefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleLeft;
            grid.ColumnHeadersDefaultCellStyle.Padding = new Padding(6, 0, 0, 0);
            grid.ColumnHeadersDefaultCellStyle.SelectionBackColor = Burgundy;
            grid.ColumnHeadersBorderStyle = DataGridViewHeaderBorderStyle.None;
            grid.ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.DisableResizing;
            grid.ColumnHeadersHeight = 38;
            grid.RowHeadersVisible = false;
            grid.ReadOnly = true;
            grid.AllowUserToAddRows = false;
            grid.AllowUserToDeleteRows = false;
            grid.AllowUserToResizeRows = false;
            grid.SelectionMode = DataGridViewSelectionMode.FullRowSelect;
            grid.MultiSelect = false;
            grid.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
            grid.RowTemplate.Height = 32;
            grid.CellBorderStyle = DataGridViewCellBorderStyle.SingleHorizontal;
            grid.GridColor = Border;
            grid.DefaultCellStyle.BackColor = Card;
            grid.DefaultCellStyle.ForeColor = TextColor;
            grid.DefaultCellStyle.Padding = new Padding(6, 0, 0, 0);
            grid.DefaultCellStyle.SelectionBackColor = Gold;
            grid.DefaultCellStyle.SelectionForeColor = TextColor;
            grid.AlternatingRowsDefaultCellStyle.BackColor = RowAlt;
            grid.AlternatingRowsDefaultCellStyle.SelectionBackColor = Gold;
            grid.AlternatingRowsDefaultCellStyle.SelectionForeColor = TextColor;

            // Çift tamponlama: veri bağlama / kaydırma sırasında titremeyi ve eksik boyamayı önler.
            PropertyInfo doubleBuffered = typeof(DataGridView).GetProperty(
                "DoubleBuffered", BindingFlags.Instance | BindingFlags.NonPublic);
            if (doubleBuffered != null) doubleBuffered.SetValue(grid, true, null);

            grid.CellFormatting -= Grid_CellFormatting;
            grid.CellFormatting += Grid_CellFormatting;
        }

        private static void Grid_CellFormatting(object sender, DataGridViewCellFormattingEventArgs e)
        {
            if (e.RowIndex < 0) return;

            var grid = (DataGridView)sender;

            // Onay kutusu hücrelerinde değer bool olarak kalmalı; metne çevirmek FormatException üretir.
            if (grid.Columns[e.ColumnIndex] is DataGridViewCheckBoxColumn) return;

            if (e.Value == null || e.Value == DBNull.Value)
            {
                e.Value = "—";
                e.FormattingApplied = true;
                return;
            }

            if (e.Value is bool && e.DesiredType == typeof(string))
            {
                e.Value = (bool)e.Value ? "Evet" : "Hayır";
                e.FormattingApplied = true;
                e.CellStyle.Alignment = DataGridViewContentAlignment.MiddleCenter;
            }
        }

        /// <summary>Tabloyu gride bağlar; başlıkları Türkçeleştirir, sayı / tarih biçimlerini uygular.</summary>
        public static void BindGrid(DataGridView grid, DataTable table, params string[] hiddenColumns)
        {
            grid.DataSource = table;
            foreach (DataGridViewColumn column in grid.Columns)
            {
                column.HeaderText = Pretty(column.Name);
                column.MinimumWidth = 60;

                if (column.Name == "AdisyonNo" || column.Name == "MusteriAdSoyad") column.MinimumWidth = 100;
                else if (column.Name.EndsWith("No", StringComparison.Ordinal)) column.MinimumWidth = 72;

                if (column.ValueType == typeof(decimal))
                {
                    column.DefaultCellStyle.Format = "N2";
                    column.DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleRight;
                    column.MinimumWidth = 72;
                }
                else if (column.ValueType == typeof(DateTime))
                {
                    bool creationDate = column.Name == "OlusturmaTarihi" || column.Name == "KayitTarihi";
                    column.DefaultCellStyle.Format = creationDate ? "dd.MM.yyyy" : "dd.MM.yyyy HH:mm";
                    column.MinimumWidth = creationDate ? 90 : 122;
                }
                else if (column.ValueType == typeof(bool))
                {
                    column.DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleCenter;
                }

                if (column.Name.EndsWith("ID", StringComparison.Ordinal)) column.FillWeight = 45;

                if (hiddenColumns != null && Array.IndexOf(hiddenColumns, column.Name) >= 0)
                {
                    column.Visible = false;
                }
            }
        }

        // ---- Başlık güzelleştirme ----

        private static readonly Dictionary<string, string> Words =
            new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
            {
                { "Adi", "Adı" }, { "Aciklama", "Açıklama" }, { "Tedarikci", "Tedarikçi" },
                { "Musteri", "Müşteri" }, { "Menu", "Menü" }, { "Menuler", "Menüler" },
                { "Siparis", "Sipariş" }, { "Email", "E-posta" }, { "Kapanis", "Kapanış" },
                { "Acilis", "Açılış" }, { "Odeme", "Ödeme" }, { "Tutari", "Tutarı" },
                { "Satir", "Satır" }, { "Satis", "Satış" }, { "Satilan", "Satılan" },
                { "Sayisi", "Sayısı" }, { "Kisi", "Kişi" }, { "Islem", "İşlem" },
                { "Kullanici", "Kullanıcı" }, { "Gun", "Gün" }, { "Kayit", "Kayıt" },
                { "Adedi", "Adedi" }, { "Ozet", "Özet" }, { "Durum", "Durum" },
                { "Fiyati", "Fiyatı" }, { "Suresi", "Süresi" }, { "Orani", "Oranı" },
                { "Adisyon", "Adisyon" }, { "Tedarik", "Tedarik" }, { "Masa", "Masa" },
                { "Bolum", "Bölüm" }, { "Doluluk", "Doluluk" }, { "Cesidi", "Çeşidi" },
                { "Brut", "Brüt" }, { "Net", "Net" }, { "Tutar", "Tutar" },
                { "Tarihi", "Tarihi" }, { "Mi", "Mı" }, { "No", "No" }
            };

        public static string Pretty(string columnName)
        {
            if (string.IsNullOrEmpty(columnName)) return string.Empty;
            string spaced = Regex.Replace(columnName, "(?<=[a-z])(?=[A-Z])", " ");
            string[] parts = spaced.Split(' ');
            for (int i = 0; i < parts.Length; i++)
            {
                string replacement;
                if (Words.TryGetValue(parts[i], out replacement)) parts[i] = replacement;
            }
            return string.Join(" ", parts);
        }
    }

    /// <summary>Yuvarlatılmış köşeli, ince çerçeveli kart paneli.</summary>
    public class RoundedPanel : Panel
    {
        private int _radius = 12;
        private Color _borderColor = Theme.Border;
        private int _borderWidth = 1;

        public int Radius
        {
            get { return _radius; }
            set { _radius = Math.Max(0, value); UpdateRegion(); Invalidate(); }
        }

        public Color BorderColor
        {
            get { return _borderColor; }
            set { _borderColor = value; Invalidate(); }
        }

        /// <summary>Çerçeve kalınlığı (varsayılan 1 px).</summary>
        public int BorderWidth
        {
            get { return _borderWidth; }
            set { _borderWidth = Math.Max(0, value); Invalidate(); }
        }

        public RoundedPanel()
        {
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.UserPaint |
                     ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
            BackColor = Theme.Card;
            Resize += delegate { UpdateRegion(); };
        }

        private GraphicsPath CreatePath(float inset)
        {
            var path = new GraphicsPath();
            float w = Width - inset * 2f;
            float h = Height - inset * 2f;
            float d = Math.Min(_radius * 2f, Math.Min(w, h));
            if (d <= 0 || w <= 0 || h <= 0)
            {
                path.AddRectangle(new RectangleF(inset, inset, Math.Max(0.1f, w), Math.Max(0.1f, h)));
                return path;
            }
            path.AddArc(inset, inset, d, d, 180, 90);
            path.AddArc(inset + w - d, inset, d, d, 270, 90);
            path.AddArc(inset + w - d, inset + h - d, d, d, 0, 90);
            path.AddArc(inset, inset + h - d, d, d, 90, 90);
            path.CloseFigure();
            return path;
        }

        private void UpdateRegion()
        {
            if (Width <= 0 || Height <= 0) return;
            using (GraphicsPath path = CreatePath(0f))
            {
                Region old = Region;
                Region = new Region(path);
                if (old != null) old.Dispose();
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
            float inset = _borderWidth / 2f;
            using (GraphicsPath path = CreatePath(inset))
            using (var brush = new SolidBrush(BackColor))
            using (var pen = new Pen(_borderColor, Math.Max(1, _borderWidth)))
            {
                e.Graphics.FillPath(brush, path);
                e.Graphics.DrawPath(pen, path);
            }
            base.OnPaint(e);
        }
    }
}
