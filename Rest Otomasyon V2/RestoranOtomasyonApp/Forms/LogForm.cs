using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>
    /// Trigger denetim kayıtlarını (IslemLoglari) görüntüler.
    /// Tablo / işlem türü / tarih / adet filtreleri sp_IslemLoglari_Listele ile uygulanır.
    /// Seçili kaydın açıklaması güncellenebilir, kayıt silinebilir.
    /// </summary>
    public class LogForm : Form
    {
        private static readonly string[] Tables =
        {
            "Musteriler", "Kategoriler", "Menuler", "Tedarikciler", "Masalar",
            "Adisyonlar", "Siparisler", "TedarikciMenuler", "IslemLoglari"
        };

        private readonly ToolTip _tip = new ToolTip { InitialDelay = 250, AutoPopDelay = 9000 };
        private readonly string _initialTable;

        private DataGridView _grid;
        private ComboBox _tableFilter;
        private ComboBox _typeFilter;
        private DateTimePicker _from;
        private DateTimePicker _to;
        private NumericUpDown _top;
        private TextBox _search;
        private TextBox _detail;
        private Label _summary;
        private Label _emptyHint;
        private ToolStripStatusLabel _status;
        private Button _btnUpdate;
        private Button _btnDelete;
        private DataTable _data;
        private long? _selectedLogId;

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
            Size = new Size(1260, 780);
            MinimumSize = new Size(1040, 640);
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
                "Trigger denetim kayıtları · IslemLoglari tablosu", Glyph.History);
            header.Dock = DockStyle.Fill;

            var body = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 3,
                Padding = new Padding(14, 12, 14, 10)
            };
            body.RowStyles.Add(new RowStyle(SizeType.Absolute, 118));
            body.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            body.RowStyles.Add(new RowStyle(SizeType.Absolute, 158));

            body.Controls.Add(BuildFilters(), 0, 0);
            body.Controls.Add(BuildGrid(), 0, 1);
            body.Controls.Add(BuildDetail(), 0, 2);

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
                Padding = new Padding(12, 8, 12, 8)
            };

            var layout = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 6,
                RowCount = 3,
                BackColor = Color.Transparent
            };
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 66));
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 196));
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 86));
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 148));
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 86));
            layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 32));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 32));
            layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            layout.Controls.Add(FilterLabel("Tablo:"), 0, 0);
            _tableFilter = new ComboBox
            {
                DropDownStyle = ComboBoxStyle.DropDownList,
                FlatStyle = FlatStyle.Flat,
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 3, 10, 3)
            };
            _tableFilter.Items.Add("(Tümü)");
            _tableFilter.Items.AddRange(Tables);
            _tableFilter.SelectedIndex = 0;
            _tableFilter.SelectionChangeCommitted += delegate { LoadLogs(); };
            layout.Controls.Add(_tableFilter, 1, 0);

            layout.Controls.Add(FilterLabel("İşlem:"), 2, 0);
            _typeFilter = new ComboBox
            {
                DropDownStyle = ComboBoxStyle.DropDownList,
                FlatStyle = FlatStyle.Flat,
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 3, 10, 3)
            };
            _typeFilter.Items.AddRange(new object[] { "(Tümü)", "INSERT", "UPDATE", "DELETE" });
            _typeFilter.SelectedIndex = 0;
            _typeFilter.SelectionChangeCommitted += delegate { LoadLogs(); };
            layout.Controls.Add(_typeFilter, 3, 0);

            layout.Controls.Add(FilterLabel("Adet:"), 4, 0);
            _top = new NumericUpDown
            {
                Minimum = 10,
                Maximum = 1000,
                Value = 200,
                Increment = 10,
                Dock = DockStyle.Left,
                Width = 90,
                Margin = new Padding(0, 3, 10, 3),
                TextAlign = HorizontalAlignment.Right
            };
            _top.ValueChanged += delegate { LoadLogs(); };
            layout.Controls.Add(_top, 5, 0);

            layout.Controls.Add(FilterLabel("Başlangıç:"), 0, 1);
            _from = new DateTimePicker
            {
                Format = DateTimePickerFormat.Short,
                ShowCheckBox = true,
                Checked = false,
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 3, 10, 3)
            };
            _from.ValueChanged += delegate { LoadLogs(); };
            layout.Controls.Add(_from, 1, 1);

            layout.Controls.Add(FilterLabel("Bitiş:"), 2, 1);
            _to = new DateTimePicker
            {
                Format = DateTimePickerFormat.Short,
                ShowCheckBox = true,
                Checked = false,
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 3, 10, 3)
            };
            _to.ValueChanged += delegate { LoadLogs(); };
            layout.Controls.Add(_to, 3, 1);

            layout.Controls.Add(FilterLabel("Ara:"), 4, 1);
            _search = new TextBox
            {
                Dock = DockStyle.Fill,
                BorderStyle = BorderStyle.FixedSingle,
                Margin = new Padding(0, 3, 10, 3)
            };
            _search.TextChanged += delegate { ApplySearch(); };
            layout.Controls.Add(_search, 5, 1);

            var actions = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.LeftToRight,
                WrapContents = false,
                BackColor = Color.Transparent,
                Margin = new Padding(0, 2, 0, 0)
            };
            Button btnFilter = Theme.MakeButton("Filtrele", Glyph.Filter, Theme.Burgundy,
                "Seçili filtrelere göre günlükleri getirir.", _tip, 118, 30);
            btnFilter.Click += delegate { LoadLogs(); };
            Button btnClear = Theme.MakeButton("Filtreyi Temizle", Glyph.Cancel, Theme.Gray,
                "Tüm filtreleri sıfırlar.", _tip, 160, 30);
            btnClear.Click += delegate { ClearFilters(); };
            Button btnRefresh = Theme.MakeButton("Yenile", Glyph.Refresh, Theme.Gray,
                "Listeyi yeniler (F5).", _tip, 100, 30);
            btnRefresh.Click += delegate { LoadLogs(); };

            actions.Controls.Add(btnFilter);
            actions.Controls.Add(btnClear);
            actions.Controls.Add(btnRefresh);

            _summary = new Label
            {
                Dock = DockStyle.Fill,
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                TextAlign = ContentAlignment.MiddleRight,
                AutoEllipsis = true,
                Margin = new Padding(0)
            };

            layout.Controls.Add(actions, 0, 2);
            layout.SetColumnSpan(actions, 4);
            layout.Controls.Add(_summary, 4, 2);
            layout.SetColumnSpan(_summary, 2);

            panel.Controls.Add(layout);
            return panel;
        }

        private static Label FilterLabel(string text)
        {
            return new Label
            {
                Text = text,
                Dock = DockStyle.Fill,
                TextAlign = ContentAlignment.MiddleLeft,
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                Margin = new Padding(0)
            };
        }

        private Control BuildGrid()
        {
            var host = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Card, Padding = new Padding(0) };

            _grid = new DataGridView { Dock = DockStyle.Fill };
            Theme.StyleGrid(_grid);
            _grid.SelectionChanged += Grid_SelectionChanged;
            _grid.CellFormatting += Grid_CellFormatting;

            _emptyHint = new Label
            {
                Dock = DockStyle.Fill,
                Text = "Kayıt bulunamadı.",
                TextAlign = ContentAlignment.MiddleCenter,
                Font = Theme.SemiBold,
                ForeColor = Theme.Muted,
                BackColor = Theme.Card,
                Visible = false
            };

            host.Controls.Add(_grid);
            host.Controls.Add(_emptyHint);
            return host;
        }

        private Control BuildDetail()
        {
            var panel = new RoundedPanel
            {
                Dock = DockStyle.Fill,
                BackColor = Theme.Card,
                Padding = new Padding(14, 10, 14, 10)
            };

            var layout = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 3,
                BackColor = Color.Transparent
            };
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 26));
            layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 44));

            var title = new Label
            {
                Dock = DockStyle.Fill,
                Text = "Seçili kayıt · açıklama",
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                TextAlign = ContentAlignment.MiddleLeft,
                BackColor = Color.Transparent
            };

            _detail = new TextBox
            {
                Dock = DockStyle.Fill,
                Multiline = true,
                BorderStyle = BorderStyle.FixedSingle,
                ScrollBars = ScrollBars.Vertical,
                Font = Theme.Base,
                Enabled = false,
                Margin = new Padding(0, 2, 0, 6)
            };

            var actions = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.RightToLeft,
                WrapContents = false,
                BackColor = Color.Transparent,
                Margin = new Padding(0)
            };

            _btnUpdate = Theme.MakeButton("Açıklamayı Güncelle", Glyph.Save, Theme.GoldDark,
                "Seçili günlük kaydının açıklamasını günceller (sp_IslemLoglari_Guncelle).", _tip, 210, 34);
            _btnUpdate.Enabled = false;
            _btnUpdate.Click += delegate { UpdateDetail(); };

            _btnDelete = Theme.MakeButton("Seçili Logu Sil", Glyph.Delete, Theme.Red,
                "Seçili günlük kaydını siler (sp_IslemLoglari_Sil).", _tip, 170, 34);
            _btnDelete.Enabled = false;
            _btnDelete.Click += delegate { DeleteLog(); };

            Button btnClose = Theme.MakeButton("Kapat", Glyph.Cancel, Theme.Gray,
                "Pencereyi kapatır.", _tip, 110, 34);
            btnClose.Click += delegate { Close(); };

            actions.Controls.Add(btnClose);
            actions.Controls.Add(_btnDelete);
            actions.Controls.Add(_btnUpdate);

            layout.Controls.Add(title, 0, 0);
            layout.Controls.Add(_detail, 0, 1);
            layout.Controls.Add(actions, 0, 2);

            panel.Controls.Add(layout);
            return panel;
        }

        // =============================================================
        //  VERİ
        // =============================================================
        private void LoadLogs()
        {
            try
            {
                var parameters = new List<SqlParameter>();

                if (_tableFilter.SelectedIndex > 0)
                    parameters.Add(Db.P("@TabloAdi", _tableFilter.SelectedItem.ToString()));

                if (_typeFilter.SelectedIndex > 0)
                    parameters.Add(Db.P("@IslemTuru", _typeFilter.SelectedItem.ToString()));

                if (_from.Checked)
                    parameters.Add(Db.P("@Baslangic", _from.Value.Date));

                if (_to.Checked)
                    parameters.Add(Db.P("@Bitis", _to.Value.Date));

                parameters.Add(Db.P("@Top", (int)_top.Value));

                _data = Db.Table("sp_IslemLoglari_Listele", parameters.ToArray());

                ApplySearch();
                SetStatus(_data.Rows.Count + " günlük kaydı listelendi.");
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message, "Günlükler yüklenemedi",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                SetStatus("Hata: " + ex.Message);
            }
        }

        private void ApplySearch()
        {
            if (_data == null) return;

            string query = _search.Text.Trim();
            DataTable view = _data;

            if (query.Length > 0)
            {
                view = _data.Clone();
                foreach (DataRow row in _data.Rows)
                {
                    string text = string.Concat(
                        Convert.ToString(row["TabloAdi"]), " ",
                        Convert.ToString(row["IslemTuru"]), " ",
                        Convert.ToString(row["KayitID"]), " ",
                        Convert.ToString(row["Aciklama"]), " ",
                        Convert.ToString(row["Kullanici"]));
                    if (text.IndexOf(query, StringComparison.CurrentCultureIgnoreCase) >= 0)
                        view.ImportRow(row);
                }
            }

            Theme.BindGrid(_grid, view, "LogID");
            _grid.ClearSelection();
            _selectedLogId = null;
            _detail.Text = string.Empty;
            _detail.Enabled = false;
            _btnUpdate.Enabled = false;
            _btnDelete.Enabled = false;

            _emptyHint.Visible = view.Rows.Count == 0;
            if (view.Rows.Count == 0)
            {
                _emptyHint.BringToFront();
            }
            else
            {
                _grid.BringToFront();
            }

            int insert = 0, update = 0, delete = 0;
            foreach (DataRow row in view.Rows)
            {
                string type = Convert.ToString(row["IslemTuru"]);
                if (type == "INSERT") insert++;
                else if (type == "UPDATE") update++;
                else if (type == "DELETE") delete++;
            }

            _summary.Text = string.Format("{0} kayıt   ·   INSERT {1}  ·  UPDATE {2}  ·  DELETE {3}",
                view.Rows.Count, insert, update, delete);
        }

        private void Grid_SelectionChanged(object sender, EventArgs e)
        {
            if (_grid.CurrentRow == null || !_grid.CurrentRow.Selected)
                return;

            var view = _grid.CurrentRow.DataBoundItem as DataRowView;
            if (view == null) return;

            DataRow row = view.Row;
            _selectedLogId = Convert.ToInt64(row["LogID"]);
            _detail.Text = Convert.ToString(row["Aciklama"]);
            _detail.Enabled = true;
            _btnUpdate.Enabled = true;
            _btnDelete.Enabled = true;
        }

        private void Grid_CellFormatting(object sender, DataGridViewCellFormattingEventArgs e)
        {
            if (e.RowIndex < 0 || _grid.Columns[e.ColumnIndex].Name != "IslemTuru") return;

            string type = Convert.ToString(e.Value);
            if (type == "INSERT") e.CellStyle.ForeColor = Theme.Green;
            else if (type == "UPDATE") e.CellStyle.ForeColor = Theme.Blue;
            else if (type == "DELETE") e.CellStyle.ForeColor = Theme.Red;
            if (!string.IsNullOrEmpty(type)) e.CellStyle.Font = Theme.SemiBold;
        }

        private void UpdateDetail()
        {
            if (!_selectedLogId.HasValue) return;

            if (_detail.Text.Length > 400)
            {
                MessageBox.Show("Açıklama en fazla 400 karakter olabilir.", "Doğrulama",
                    MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            try
            {
                DataTable result = Db.Table("sp_IslemLoglari_Guncelle",
                    Db.P("@LogID", _selectedLogId.Value),
                    Db.P("@Aciklama", _detail.Text));

                MessageBox.Show(Db.MessageOf(result, "Günlük açıklaması güncellendi."),
                    "Kayıt güncellendi", MessageBoxButtons.OK, MessageBoxIcon.Information);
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
            _tableFilter.SelectedIndex = 0;
            _typeFilter.SelectedIndex = 0;
            _from.Checked = false;
            _to.Checked = false;
            _top.Value = 200;
            _search.Text = string.Empty;
            LoadLogs();
        }

        private void SetStatus(string text)
        {
            if (_status != null) _status.Text = text;
        }
    }
}
