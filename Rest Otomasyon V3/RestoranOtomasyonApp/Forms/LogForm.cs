using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>
    /// İşlem Günlükleri — "Kim, ne zaman, ne yaptı?" tasarımı.
    /// Kayıtlar zaman çizelgesi kartları halinde listelenir: renkli işlem etiketi (Ekleme /
    /// Güncelleme / Silme), tablo, saat ve işlemi yapan kişi. Sağ panelde seçili kaydın
    /// ayrıntıları görünür; açıklama güncellenebilir veya kayıt silinebilir.
    /// </summary>
    public class LogForm : Form
    {
        private static readonly string[] Tables =
        {
            "Adisyonlar", "Siparisler", "Masalar", "Menuler", "Musteriler", "Garsonlar",
            "Kategoriler", "Tedarikciler", "TedarikciMenuler", "IslemLoglari"
        };

        private static readonly Dictionary<string, string> TableNames =
            new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
            {
                { "Adisyonlar", "Adisyonlar" }, { "Siparisler", "Siparişler" },
                { "Masalar", "Masalar" }, { "Menuler", "Menüler" },
                { "Musteriler", "Müşteriler" }, { "Garsonlar", "Garsonlar" },
                { "Kategoriler", "Kategoriler" }, { "Tedarikciler", "Tedarikçiler" },
                { "TedarikciMenuler", "Tedarikçi Menüleri" }, { "IslemLoglari", "İşlem Günlükleri" }
            };

        private static readonly Dictionary<string, string> ActionNames =
            new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
            {
                { "INSERT", "Ekleme" }, { "UPDATE", "Güncelleme" }, { "DELETE", "Silme" }
            };

        private readonly ToolTip _tip = new ToolTip { InitialDelay = 250, AutoPopDelay = 9000 };
        private readonly string _initialTable;

        private ListBox _list;
        private ComboBox _tableFilter;
        private ComboBox _typeFilter;
        private DateTimePicker _from;
        private DateTimePicker _to;
        private NumericUpDown _top;
        private TextBox _search;
        private Label _emptyHint;
        private ToolStripStatusLabel _status;

        private Label _chipTotal;
        private Label _chipInsert;
        private Label _chipUpdate;
        private Label _chipDelete;
        private Label _chipToday;

        private TextBox _txtAciklama;
        private Label _lblKim;
        private Label _lblZaman;
        private Label _lblNe;
        private Label _lblKayit;
        private Label _lblTeknik;
        private Label _lblKullaniciHam;
        private Label _lblSecimBaslik;
        private Button _btnUpdate;
        private Button _btnDelete;

        private DataTable _data;
        private DataTable _view;
        private long? _selectedLogId;
        private bool _loading;

        // ListBox çizimi için önbelleklenmiş yazı tipleri
        private readonly Font _fBadge = new Font("Segoe UI Semibold", 8f);
        private readonly Font _fChip = new Font("Segoe UI Semibold", 8.5f);
        private readonly Font _fTime = new Font("Segoe UI Semibold", 9f);
        private readonly Font _fWho = new Font("Segoe UI Semibold", 10.5f);
        private readonly Font _fDesc = new Font("Segoe UI", 9.5f);
        private readonly Font _fGlyph = new Font("Segoe MDL2 Assets", 11f);

        public LogForm(string tableName)
        {
            _initialTable = tableName;
            BuildUi();

            if (!string.IsNullOrEmpty(_initialTable))
            {
                int index = Array.IndexOf(Tables, _initialTable);
                if (index >= 0) _tableFilter.SelectedIndex = index + 1;
            }

            Load += delegate { LoadLogs(); };
        }

        // =============================================================
        //  ARAYÜZ
        // =============================================================
        private void BuildUi()
        {
            Text = "İşlem Günlükleri - Restoran Otomasyonu";
            Size = new Size(1300, 800);
            MinimumSize = new Size(1100, 680);
            StartPosition = FormStartPosition.CenterParent;
            Theme.Apply(this);
            KeyPreview = true;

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

            Panel header = Theme.Header("İşlem Günlükleri",
                "Kim, ne zaman, ne yaptı? — her işlem giriş yapan kullanıcının adıyla kayıtlıdır", Glyph.History);
            header.Dock = DockStyle.Fill;

            var body = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 3,
                Padding = new Padding(14, 10, 14, 8)
            };
            body.RowStyles.Add(new RowStyle(SizeType.Absolute, 62));
            body.RowStyles.Add(new RowStyle(SizeType.Absolute, 44));
            body.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            body.Controls.Add(BuildFilters(), 0, 0);
            body.Controls.Add(BuildStatChips(), 0, 1);
            body.Controls.Add(BuildContent(), 0, 2);

            var strip = new StatusStrip { BackColor = Theme.BurgundyDark, SizingGrip = false, Dock = DockStyle.Fill };
            _status = new ToolStripStatusLabel("Hazır") { ForeColor = Color.White };
            strip.Items.Add(_status);

            page.Controls.Add(header, 0, 0);
            page.Controls.Add(body, 0, 1);
            page.Controls.Add(strip, 0, 2);
            Controls.Add(page);

            KeyDown += delegate(object sender, KeyEventArgs e)
            {
                if (e.KeyCode == Keys.F5) { LoadLogs(); e.Handled = true; }
            };
        }

        private Control BuildFilters()
        {
            var panel = new RoundedPanel
            {
                Dock = DockStyle.Fill,
                BackColor = Theme.Card,
                BorderColor = Theme.BorderSoft,
                Padding = new Padding(0)
            };

            panel.Controls.Add(FilterLabel("Tablo:", 10, 20));
            _tableFilter = new ComboBox
            {
                DropDownStyle = ComboBoxStyle.DropDownList,
                FlatStyle = FlatStyle.Flat,
                Location = new Point(54, 17),
                Width = 152,
                Font = Theme.Base
            };
            _tableFilter.Items.Add("(Tümü)");
            _tableFilter.Items.AddRange(Tables);
            _tableFilter.SelectedIndex = 0;
            _tableFilter.SelectionChangeCommitted += delegate { LoadLogs(); };
            panel.Controls.Add(_tableFilter);

            panel.Controls.Add(FilterLabel("İşlem:", 216, 20));
            _typeFilter = new ComboBox
            {
                DropDownStyle = ComboBoxStyle.DropDownList,
                FlatStyle = FlatStyle.Flat,
                Location = new Point(262, 17),
                Width = 106,
                Font = Theme.Base
            };
            _typeFilter.Items.AddRange(new object[] { "(Tümü)", "Ekleme", "Güncelleme", "Silme" });
            _typeFilter.SelectedIndex = 0;
            _typeFilter.SelectionChangeCommitted += delegate { LoadLogs(); };
            panel.Controls.Add(_typeFilter);

            panel.Controls.Add(FilterLabel("Başlangıç:", 376, 18));
            _from = new DateTimePicker
            {
                Format = DateTimePickerFormat.Short,
                ShowCheckBox = true,
                Checked = false,
                Location = new Point(446, 18),
                Width = 104,
                Font = Theme.Base
            };
            _from.ValueChanged += delegate { if (!_loading) LoadLogs(); };
            panel.Controls.Add(_from);

            panel.Controls.Add(FilterLabel("Bitiş:", 558, 18));
            _to = new DateTimePicker
            {
                Format = DateTimePickerFormat.Short,
                ShowCheckBox = true,
                Checked = false,
                Location = new Point(598, 18),
                Width = 104,
                Font = Theme.Base
            };
            _to.ValueChanged += delegate { if (!_loading) LoadLogs(); };
            panel.Controls.Add(_to);

            panel.Controls.Add(FilterLabel("Ara:", 712, 18));
            _search = new TextBox
            {
                Location = new Point(744, 19),
                Width = 170,
                BorderStyle = BorderStyle.FixedSingle,
                Font = Theme.Base
            };
            _search.TextChanged += delegate { ApplySearch(); };
            panel.Controls.Add(_search);

            panel.Controls.Add(FilterLabel("Adet:", 924, 18));
            _top = new NumericUpDown
            {
                Minimum = 10,
                Maximum = 1000,
                Value = 200,
                Increment = 10,
                Location = new Point(958, 19),
                Width = 54,
                TextAlign = HorizontalAlignment.Right,
                Font = Theme.Base
            };
            _top.ValueChanged += delegate { if (!_loading) LoadLogs(); };
            panel.Controls.Add(_top);

            Button btnFilter = Theme.MakeButton("Filtrele", Glyph.Filter, Theme.Burgundy,
                "Seçili filtrelere göre günlükleri getirir.", _tip, 96, 34);
            btnFilter.Location = new Point(1022, 13);
            btnFilter.Margin = new Padding(0);
            btnFilter.Click += delegate { LoadLogs(); };

            Button btnClear = Theme.MakeButton("Temizle", Glyph.Cancel, Theme.Gray,
                "Tüm filtreleri sıfırlar.", _tip, 108, 34);
            btnClear.Location = new Point(1126, 13);
            btnClear.Margin = new Padding(0);
            btnClear.Click += delegate { ClearFilters(); };

            panel.Controls.Add(btnFilter);
            panel.Controls.Add(btnClear);
            return panel;
        }

        private static Label FilterLabel(string text, int x, int y)
        {
            return new Label
            {
                Text = text,
                Location = new Point(x, y),
                AutoSize = true,
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                BackColor = Color.Transparent
            };
        }

        private Control BuildStatChips()
        {
            var flow = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.LeftToRight,
                WrapContents = false,
                BackColor = Color.Transparent,
                Padding = new Padding(2, 2, 0, 0)
            };

            _chipTotal = StatChip("Toplam kayıt", Color.FromArgb(247, 233, 238), Theme.Burgundy);
            _chipInsert = StatChip("Ekleme", Theme.GreenSoft, Theme.GreenText);
            _chipUpdate = StatChip("Güncelleme", Color.FromArgb(231, 241, 253), Theme.Blue);
            _chipDelete = StatChip("Silme", Theme.RedSoft, Theme.DoluDark);
            _chipToday = StatChip("Bugün", Color.FromArgb(255, 243, 214), Theme.RezerveDark);

            flow.Controls.Add(_chipTotal);
            flow.Controls.Add(_chipInsert);
            flow.Controls.Add(_chipUpdate);
            flow.Controls.Add(_chipDelete);
            flow.Controls.Add(_chipToday);
            return flow;
        }

        private static Label StatChip(string caption, Color back, Color fore)
        {
            return new Label
            {
                Text = caption,
                AutoSize = true,
                BackColor = back,
                ForeColor = fore,
                Font = new Font("Segoe UI Semibold", 9.5f),
                Padding = new Padding(10, 5, 10, 5),
                Margin = new Padding(0, 0, 8, 0)
            };
        }

        private Control BuildContent()
        {
            var split = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 2,
                RowCount = 1,
                BackColor = Color.Transparent,
                Margin = new Padding(0),
                Padding = new Padding(0)
            };
            split.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 59f));
            split.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 41f));
            split.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            split.Controls.Add(BuildTimeline(), 0, 0);
            split.Controls.Add(BuildDetail(), 1, 0);
            return split;
        }

        private Control BuildTimeline()
        {
            var host = new RoundedPanel
            {
                Dock = DockStyle.Fill,
                BackColor = Theme.Card,
                BorderColor = Theme.BorderSoft,
                Padding = new Padding(6, 6, 6, 6),
                Margin = new Padding(0, 0, 10, 0)
            };

            _list = new ListBox
            {
                Dock = DockStyle.Fill,
                BorderStyle = BorderStyle.None,
                DrawMode = DrawMode.OwnerDrawFixed,
                ItemHeight = 86,
                IntegralHeight = false,
                BackColor = Theme.Card,
                SelectionMode = SelectionMode.One
            };
            _list.DrawItem += List_DrawItem;
            _list.SelectedIndexChanged += delegate { SyncDetailFromSelection(); };

            _emptyHint = new Label
            {
                Dock = DockStyle.Fill,
                Text = "Kayıt bulunamadı.\r\nFiltreleri değiştirip Yenile'ye basın.",
                TextAlign = ContentAlignment.MiddleCenter,
                Font = Theme.SemiBold,
                ForeColor = Theme.Muted,
                BackColor = Theme.Card,
                Visible = false
            };

            host.Controls.Add(_list);
            host.Controls.Add(_emptyHint);
            return host;
        }

        private Control BuildDetail()
        {
            var panel = new RoundedPanel
            {
                Dock = DockStyle.Fill,
                BackColor = Theme.Card,
                BorderColor = Theme.BorderSoft,
                Padding = new Padding(16, 12, 16, 12),
                Margin = new Padding(0)
            };

            var layout = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 2,
                RowCount = 11,
                BackColor = Color.Transparent
            };
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 112));
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 34));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 22));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 96));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 34));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
            layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 46));

            _lblSecimBaslik = new Label
            {
                Dock = DockStyle.Fill,
                Text = "Seçili İşlem",
                Font = new Font("Segoe UI Semibold", 13f),
                ForeColor = Theme.Burgundy,
                TextAlign = ContentAlignment.MiddleLeft,
                BackColor = Color.Transparent
            };
            layout.Controls.Add(_lblSecimBaslik, 0, 0);
            layout.SetColumnSpan(_lblSecimBaslik, 2);

            var caption = new Label
            {
                Dock = DockStyle.Fill,
                Text = "AÇIKLAMA (düzenlenebilir)",
                Font = new Font("Segoe UI Semibold", 8f),
                ForeColor = Theme.Muted,
                TextAlign = ContentAlignment.MiddleLeft,
                BackColor = Color.Transparent
            };
            layout.Controls.Add(caption, 0, 1);
            layout.SetColumnSpan(caption, 2);

            _txtAciklama = new TextBox
            {
                Dock = DockStyle.Fill,
                Multiline = true,
                BorderStyle = BorderStyle.FixedSingle,
                ScrollBars = ScrollBars.Vertical,
                Font = new Font("Segoe UI", 10.5f),
                Enabled = false,
                BackColor = Color.FromArgb(253, 249, 243),
                Margin = new Padding(0, 0, 0, 8)
            };
            layout.Controls.Add(_txtAciklama, 0, 2);
            layout.SetColumnSpan(_txtAciklama, 2);

            _lblKim = AddDetailRow(layout, 3, "Kim yaptı:", true);
            _lblKim.Font = new Font("Segoe UI Semibold", 12f);
            _lblKim.ForeColor = Theme.Burgundy;

            _lblZaman = AddDetailRow(layout, 4, "Ne zaman:", false);
            _lblNe = AddDetailRow(layout, 5, "Ne yaptı:", false);
            _lblNe.Font = Theme.SemiBold;
            _lblKayit = AddDetailRow(layout, 6, "Kayıt:", false);
            _lblTeknik = AddDetailRow(layout, 7, "Tablo / tür:", false);
            _lblTeknik.Font = Theme.Small;
            _lblTeknik.ForeColor = Theme.Muted;
            _lblKullaniciHam = AddDetailRow(layout, 8, "Kayıtlı kullanıcı:", false);
            _lblKullaniciHam.Font = Theme.Small;
            _lblKullaniciHam.ForeColor = Theme.Muted;

            var actions = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.LeftToRight,
                WrapContents = false,
                BackColor = Color.Transparent,
                Margin = new Padding(0, 6, 0, 0)
            };

            _btnUpdate = Theme.MakeButton("Açıklamayı Güncelle", Glyph.Save, Theme.GoldDark,
                "Seçili günlük kaydının açıklamasını günceller (sp_IslemLoglari_Guncelle).", _tip, 196, 36);
            _btnUpdate.Enabled = false;
            _btnUpdate.Click += delegate { UpdateDetail(); };

            _btnDelete = Theme.MakeButton("Seçili Logu Sil", Glyph.Delete, Theme.Red,
                "Seçili günlük kaydını siler (sp_IslemLoglari_Sil).", _tip, 150, 36);
            _btnDelete.Enabled = false;
            _btnDelete.Click += delegate { DeleteLog(); };

            actions.Controls.Add(_btnUpdate);
            actions.Controls.Add(_btnDelete);

            layout.Controls.Add(actions, 0, 10);
            layout.SetColumnSpan(actions, 2);

            panel.Controls.Add(layout);
            return panel;
        }

        private static Label AddDetailRow(TableLayoutPanel layout, int row, string caption, bool big)
        {
            var lblCaption = new Label
            {
                Text = caption,
                Dock = DockStyle.Fill,
                Font = Theme.SemiBold,
                ForeColor = Theme.Muted,
                TextAlign = ContentAlignment.MiddleLeft,
                BackColor = Color.Transparent
            };
            var lblValue = new Label
            {
                Text = "—",
                Dock = DockStyle.Fill,
                Font = big ? Theme.SemiBold : Theme.Base,
                ForeColor = Theme.TextColor,
                TextAlign = ContentAlignment.MiddleLeft,
                AutoEllipsis = true,
                BackColor = Color.Transparent,
                Margin = new Padding(0)
            };
            layout.Controls.Add(lblCaption, 0, row);
            layout.Controls.Add(lblValue, 1, row);
            return lblValue;
        }

        // =============================================================
        //  ZAMAN ÇİZELGESİ ÇİZİMİ
        // =============================================================
        private static Color ActionColor(string type)
        {
            if (type == "INSERT") return Theme.Green;
            if (type == "UPDATE") return Theme.Blue;
            if (type == "DELETE") return Theme.DoluRed;
            return Theme.Gray;
        }

        private static string TableText(string raw)
        {
            if (string.IsNullOrEmpty(raw)) return "Diğer";
            string name;
            return TableNames.TryGetValue(raw, out name) ? name : raw;
        }

        private static string ActionText(string raw)
        {
            if (string.IsNullOrEmpty(raw)) return "İşlem";
            string name;
            return ActionNames.TryGetValue(raw, out name) ? name : raw;
        }

        private static string DisplayUser(string raw)
        {
            if (string.IsNullOrWhiteSpace(raw)) return "Bilinmeyen";
            if (raw.IndexOf('\\') >= 0) return "Sistem (Windows oturumu)";
            return raw;
        }

        private static string TimeText(DateTime dt)
        {
            if (dt.Date == DateTime.Today) return "Bugün · " + dt.ToString("HH:mm");
            if (dt.Date == DateTime.Today.AddDays(-1)) return "Dün · " + dt.ToString("HH:mm");
            return dt.ToString("dd.MM.yyyy · HH:mm");
        }

        private void List_DrawItem(object sender, DrawItemEventArgs e)
        {
            if (e.Index < 0 || e.Index >= _list.Items.Count) return;

            var view = _list.Items[e.Index] as DataRowView;
            if (view == null) return;
            DataRow row = view.Row;

            Graphics g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;

            bool selected = (e.State & DrawItemState.Selected) == DrawItemState.Selected;
            Rectangle b = e.Bounds;
            var card = new Rectangle(b.X + 2, b.Y + 3, Math.Max(60, b.Width - 8), b.Height - 6);

            string type = Convert.ToString(row["IslemTuru"]);
            Color actColor = ActionColor(type);

            using (var back = new SolidBrush(selected ? Color.FromArgb(255, 242, 208) : Color.White))
                g.FillRectangle(back, card);
            using (var pen = new Pen(selected ? Theme.Gold : Theme.BorderSoft))
                g.DrawRectangle(pen, card.X, card.Y, card.Width - 1, card.Height - 1);
            using (var strip = new SolidBrush(actColor))
                g.FillRectangle(strip, card.X, card.Y, 6, card.Height);

            int x = card.X + 16;

            // 1. satır: işlem etiketi + tablo etiketi ............. zaman (sağda)
            string actText = ActionText(type).ToUpperInvariant();
            Size actSize = TextRenderer.MeasureText(actText, _fBadge);
            var actRect = new Rectangle(x, card.Y + 10, actSize.Width + 8, 20);
            using (var actBrush = new SolidBrush(actColor))
                g.FillRectangle(actBrush, actRect);
            TextRenderer.DrawText(g, actText, _fBadge, actRect, Color.White,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);

            string tblText = TableText(Convert.ToString(row["TabloAdi"]));
            Size tblSize = TextRenderer.MeasureText(tblText, _fChip);
            var tblRect = new Rectangle(actRect.Right + 8, card.Y + 10, tblSize.Width + 14, 20);
            using (var tblBrush = new SolidBrush(Color.FromArgb(244, 238, 230)))
                g.FillRectangle(tblBrush, tblRect);
            TextRenderer.DrawText(g, tblText, _fChip, tblRect, Theme.TextColor,
                TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);

            string timeText = TimeText(Convert.ToDateTime(row["LogTarihi"]));
            Size timeSize = TextRenderer.MeasureText(timeText, _fTime);
            var timeRect = new Rectangle(card.Right - timeSize.Width - 12, card.Y + 10, timeSize.Width, 20);
            TextRenderer.DrawText(g, timeText, _fTime, timeRect, selected ? Theme.Burgundy : Theme.Muted,
                TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);

            // 2. satır: işlemi yapan kişi
            int y2 = card.Y + 38;
            TextRenderer.DrawText(g, Glyph.Contact, _fGlyph, new Point(x, y2 + 3), Theme.Muted,
                TextFormatFlags.NoPadding);
            string who = DisplayUser(Convert.ToString(row["Kullanici"]));
            TextRenderer.DrawText(g, who, _fWho, new Point(x + 24, y2 + 1), Theme.Burgundy,
                TextFormatFlags.NoPadding | TextFormatFlags.EndEllipsis);

            // 3. satır: ne yaptı (açıklama)
            string desc = Convert.ToString(row["Aciklama"]);
            if (string.IsNullOrWhiteSpace(desc)) desc = "(açıklama yok)";
            var descRect = new Rectangle(x, card.Y + 59, card.Width - (x - card.X) - 10, 18);
            TextRenderer.DrawText(g, desc, _fDesc, descRect, Theme.TextColor,
                TextFormatFlags.EndEllipsis | TextFormatFlags.NoPrefix | TextFormatFlags.VerticalCenter |
                TextFormatFlags.SingleLine);
        }

        // =============================================================
        //  VERİ
        // =============================================================
        private static string TypeParam(string selectedText)
        {
            switch (selectedText)
            {
                case "Ekleme": return "INSERT";
                case "Güncelleme": return "UPDATE";
                case "Silme": return "DELETE";
                default: return null;
            }
        }

        private void LoadLogs()
        {
            if (_loading) return;
            long? oncekiSecim = _selectedLogId;
            try
            {
                _loading = true;
                var parameters = new List<SqlParameter>();

                if (_tableFilter.SelectedIndex > 0)
                    parameters.Add(Db.P("@TabloAdi", _tableFilter.SelectedItem.ToString()));

                string type = TypeParam(_typeFilter.SelectedItem != null ? _typeFilter.SelectedItem.ToString() : null);
                if (type != null)
                    parameters.Add(Db.P("@IslemTuru", type));

                if (_from.Checked)
                    parameters.Add(Db.P("@Baslangic", _from.Value.Date));

                if (_to.Checked)
                    parameters.Add(Db.P("@Bitis", _to.Value.Date));

                parameters.Add(Db.P("@Top", (int)_top.Value));

                _data = Db.Table("sp_IslemLoglari_Listele", parameters.ToArray());
                _selectedLogId = oncekiSecim;
                ApplySearch();
                SetStatus(_view.Rows.Count + " günlük kaydı listelendi.");
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message, "Günlükler yüklenemedi",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                SetStatus("Hata: " + ex.Message);
            }
            finally
            {
                _loading = false;
            }
        }

        private void ApplySearch()
        {
            if (_data == null) return;

            string query = (_search.Text ?? string.Empty).Trim();
            DataTable view = _data;

            if (query.Length > 0)
            {
                view = _data.Clone();
                foreach (DataRow row in _data.Rows)
                {
                    string rawUser = Convert.ToString(row["Kullanici"]);
                    string text = string.Concat(
                        Convert.ToString(row["TabloAdi"]), " ",
                        TableText(Convert.ToString(row["TabloAdi"])), " ",
                        Convert.ToString(row["IslemTuru"]), " ",
                        ActionText(Convert.ToString(row["IslemTuru"])), " ",
                        Convert.ToString(row["KayitID"]), " ",
                        Convert.ToString(row["Aciklama"]), " ",
                        rawUser, " ", DisplayUser(rawUser));
                    if (text.IndexOf(query, StringComparison.CurrentCultureIgnoreCase) >= 0)
                        view.ImportRow(row);
                }
            }

            _view = view;

            int insert = 0, update = 0, delete = 0, today = 0;
            foreach (DataRow row in view.Rows)
            {
                string type = Convert.ToString(row["IslemTuru"]);
                if (type == "INSERT") insert++;
                else if (type == "UPDATE") update++;
                else if (type == "DELETE") delete++;
                object tarih = row["LogTarihi"];
                if (tarih != DBNull.Value && Convert.ToDateTime(tarih).Date == DateTime.Today) today++;
            }

            _chipTotal.Text = "Toplam kayıt: " + view.Rows.Count;
            _chipInsert.Text = "Ekleme: " + insert;
            _chipUpdate.Text = "Güncelleme: " + update;
            _chipDelete.Text = "Silme: " + delete;
            _chipToday.Text = "Bugün: " + today;

            long? hedef = _selectedLogId;
            _list.BeginUpdate();
            _list.DataSource = null;
            _list.DataSource = view;
            _list.DisplayMember = "LogID";
            _list.ClearSelected();
            _list.EndUpdate();

            if (hedef.HasValue)
            {
                for (int i = 0; i < view.Rows.Count; i++)
                {
                    if (Convert.ToInt64(view.Rows[i]["LogID"]) == hedef.Value)
                    {
                        _list.SelectedIndex = i;
                        break;
                    }
                }
            }
            else if (view.Rows.Count > 0)
            {
                // İlk açılışta en güncel kayıt seçili gelsin; sağ panel hemen dolsun.
                _list.SelectedIndex = 0;
            }

            _emptyHint.Visible = view.Rows.Count == 0;
            if (view.Rows.Count == 0)
            {
                _emptyHint.BringToFront();
                ClearDetail();
            }
            else
            {
                _emptyHint.SendToBack();
                _list.BringToFront();
                SyncDetailFromSelection();
            }
        }

        private void SyncDetailFromSelection()
        {
            var view = _list.SelectedItem as DataRowView;
            if (view == null)
            {
                if (_list.SelectedIndex < 0) ClearDetail();
                return;
            }
            ShowDetail(view.Row);
        }

        private void ShowDetail(DataRow row)
        {
            _selectedLogId = Convert.ToInt64(row["LogID"]);
            string rawUser = Convert.ToString(row["Kullanici"]);
            string type = Convert.ToString(row["IslemTuru"]);
            string table = Convert.ToString(row["TabloAdi"]);
            DateTime zaman = Convert.ToDateTime(row["LogTarihi"]);
            object kayit = row["KayitID"];

            _lblSecimBaslik.Text = ActionText(type) + " · " + TableText(table);
            _txtAciklama.Text = Convert.ToString(row["Aciklama"]);
            _txtAciklama.Enabled = true;
            _btnUpdate.Enabled = true;
            _btnDelete.Enabled = true;

            _lblKim.Text = DisplayUser(rawUser);
            _lblZaman.Text = zaman.ToString("dd.MM.yyyy HH:mm:ss") + "  (" + TimeText(zaman) + ")";
            _lblNe.Text = ActionText(type) + " · " + TableText(table);
            _lblKayit.Text = (kayit == DBNull.Value ? "—" : "#" + kayit) + "   ·   Log #" + _selectedLogId.Value;
            _lblTeknik.Text = table + " · " + type;
            _lblKullaniciHam.Text = string.IsNullOrEmpty(rawUser) ? "—" : rawUser +
                (rawUser.IndexOf('\\') >= 0 ? "  (uygulama dışı / eski kayıt)" : string.Empty);
        }

        private void ClearDetail()
        {
            _selectedLogId = null;
            _lblSecimBaslik.Text = "Seçili İşlem";
            _txtAciklama.Text = string.Empty;
            _txtAciklama.Enabled = false;
            _btnUpdate.Enabled = false;
            _btnDelete.Enabled = false;
            _lblKim.Text = "—";
            _lblZaman.Text = "—";
            _lblNe.Text = "—";
            _lblKayit.Text = "—";
            _lblTeknik.Text = "—";
            _lblKullaniciHam.Text = "—";
        }

        // =============================================================
        //  DÜZENLEME / SİLME
        // =============================================================
        private void UpdateDetail()
        {
            if (!_selectedLogId.HasValue) return;

            if (_txtAciklama.Text.Length > 400)
            {
                MessageBox.Show("Açıklama en fazla 400 karakter olabilir.", "Doğrulama",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            try
            {
                DataTable result = Db.Table("sp_IslemLoglari_Guncelle",
                    Db.P("@LogID", _selectedLogId.Value),
                    Db.P("@Aciklama", _txtAciklama.Text));

                MessageBox.Show(Db.MessageOf(result, "Günlük açıklaması güncellendi."),
                    "Kayıt güncellendi", MessageBoxButtons.OK, MessageBoxIcon.Information);
                long? secili = _selectedLogId;
                _selectedLogId = secili;
                LoadLogs();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message, "Güncelleme yapılamadı",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private void DeleteLog()
        {
            if (!_selectedLogId.HasValue) return;

            DialogResult answer = MessageBox.Show(
                "Seçili günlük kaydı (#" + _selectedLogId.Value + ") silinsin mi?\n\n" +
                "Bu işlem denetim kaydını kalıcı olarak siler.",
                "Günlük silme onayı", MessageBoxButtons.YesNo, MessageBoxIcon.Question);
            if (answer != DialogResult.Yes) return;

            try
            {
                DataTable result = Db.Table("sp_IslemLoglari_Sil",
                    Db.P("@LogID", _selectedLogId.Value));
                SetStatus(Db.MessageOf(result, "Günlük kaydı silindi."));
                _selectedLogId = null;
                LoadLogs();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message, "Silme yapılamadı",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        private void ClearFilters()
        {
            _loading = true;
            _tableFilter.SelectedIndex = 0;
            _typeFilter.SelectedIndex = 0;
            _from.Checked = false;
            _to.Checked = false;
            _top.Value = 200;
            _search.Text = string.Empty;
            _selectedLogId = null;
            _loading = false;
            LoadLogs();
        }

        private void SetStatus(string text)
        {
            if (_status != null) _status.Text = text;
        }
    }
}
