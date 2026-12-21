using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Drawing;
using System.Globalization;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>
    /// Tüm tablolar için kullanılan ortak CRUD formu. Davranışını CrudConfig belirler.
    /// Her işlem Db sınıfı üzerinden stored procedure çağrısıyla yapılır.
    /// Trigger'lı tablolarda ek bir günlük paneli ve test butonları gösterilir.
    /// </summary>
    public class CrudForm : Form
    {
        private const int InputWidth = 330;

        private readonly CrudConfig _cfg;
        private readonly ToolTip _tip = new ToolTip { InitialDelay = 250, AutoPopDelay = 9000 };
        private readonly Dictionary<FieldDef, Control> _inputs = new Dictionary<FieldDef, Control>();
        private readonly Dictionary<string, object> _key = new Dictionary<string, object>(StringComparer.OrdinalIgnoreCase);

        private DataGridView _grid;
        private DataGridView _logGrid;
        private TextBox _search;
        private TextBox _logFilter;
        private ComboBox _filter;
        private CheckBox _showAll;
        private ToolStripStatusLabel _status;
        private Button _btnAdd;
        private Button _btnUpdate;
        private Button _btnDelete;
        private Label _triggerResult;
        private DataTable _logTable;
        private DataRowView _currentRow;
        private bool _binding;

        public CrudForm(CrudConfig cfg)
        {
            _cfg = cfg;
            BuildUi();
            Load += delegate
            {
                LoadLookups();
                RefreshList();
            };
        }

        // =============================================================
        //  ARAYÜZ OLUŞTURMA
        // =============================================================
        private void BuildUi()
        {
            Text = _cfg.Title + " - Restoran Otomasyonu";
            Size = new Size(1400, 880);
            MinimumSize = new Size(1120, 700);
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

            Panel header = Theme.Header(_cfg.Title, _cfg.Subtitle, _cfg.Glyph);
            header.Dock = DockStyle.Fill;

            var root = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 2,
                RowCount = 1,
                Padding = new Padding(14)
            };
            root.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 372));
            root.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
            root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            root.Controls.Add(BuildLeftCard(), 0, 0);
            root.Controls.Add(BuildRightPanel(), 1, 0);

            var statusStrip = new StatusStrip { BackColor = Theme.BurgundyDark, SizingGrip = false, Dock = DockStyle.Fill };
            _status = new ToolStripStatusLabel("Hazır") { ForeColor = Color.White };
            statusStrip.Items.Add(_status);

            page.Controls.Add(header, 0, 0);
            page.Controls.Add(root, 0, 1);
            page.Controls.Add(statusStrip, 0, 2);
            Controls.Add(page);

            KeyDown += delegate(object s, KeyEventArgs e)
            {
                if (e.KeyCode == Keys.F5) { RefreshList(); e.Handled = true; }
            };
        }

        private Control BuildLeftCard()
        {
            var left = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                FlowDirection = FlowDirection.TopDown,
                WrapContents = false,
                AutoScroll = true,
                BackColor = Theme.Card,
                Padding = new Padding(16, 12, 16, 12),
                Margin = new Padding(0)
            };

            left.Controls.Add(new Label
            {
                Text = "Kayıt Bilgileri",
                Font = new Font("Segoe UI Semibold", 13f),
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Margin = new Padding(0, 0, 0, 4)
            });
            left.Controls.Add(new Panel { Width = InputWidth, Height = 2, BackColor = Theme.Gold, Margin = new Padding(0, 0, 0, 4) });

            foreach (FieldDef field in _cfg.Fields)
            {
                if (field.Kind != FieldKind.Bool)
                {
                    left.Controls.Add(Theme.FieldLabel(field.Label + (field.Required ? " *" : ""), InputWidth));
                }
                Control input = CreateInput(field);
                _inputs[field] = input;
                left.Controls.Add(input);
            }

            // ---- CRUD butonları ----
            var buttons = new FlowLayoutPanel
            {
                Width = InputWidth + 6,
                AutoSize = true,
                AutoSizeMode = AutoSizeMode.GrowAndShrink,
                WrapContents = true,
                Margin = new Padding(0, 16, 0, 0)
            };

            _btnAdd = Theme.MakeButton("Ekle", Glyph.Add, Theme.Green, "Formdaki bilgilerle yeni kayıt ekler (stored procedure).", _tip, 150, 42);
            _btnUpdate = Theme.MakeButton("Güncelle", Glyph.Edit, Theme.Blue, "Tablodan seçilen kaydı günceller (stored procedure).", _tip, 150, 42);
            _btnDelete = Theme.MakeButton("Sil", Glyph.Delete, Theme.Red, "Tablodan seçilen kaydı siler; onay ister (stored procedure).", _tip, 150, 42);
            Button btnList = Theme.MakeButton("Listele", Glyph.Refresh, Theme.Gray, "Listeyi yeniler (F5).", _tip, 150, 42);
            Button btnClear = Theme.MakeButton("Temizle", Glyph.Cancel, Theme.Gray, "Formu boşaltır ve yeni kayıt moduna geçer.", _tip, 150, 42);

            _btnAdd.Click += delegate { AddRecord(); };
            _btnUpdate.Click += delegate { UpdateRecord(); };
            _btnDelete.Click += delegate { DeleteRecord(); };
            btnList.Click += delegate { RefreshList(); };
            btnClear.Click += delegate { ClearForm(true); };

            buttons.Controls.Add(_btnAdd);
            buttons.Controls.Add(_btnUpdate);
            buttons.Controls.Add(_btnDelete);
            buttons.Controls.Add(btnList);
            buttons.Controls.Add(btnClear);

            if (_cfg.TriggerLogTable != null)
            {
                Button btnLog = Theme.MakeButton("Trigger Günlüğü", Glyph.History, Theme.GoldDark,
                    "Bu tablodaki trigger'ların yazdığı son kayıtları açar.", _tip, 160, 42);
                btnLog.Click += delegate
                {
                    var log = new LogForm(_cfg.TriggerLogTable);
                    log.Show(this);
                };
                buttons.Controls.Add(btnLog);
            }
            left.Controls.Add(buttons);

            if (!string.IsNullOrEmpty(_cfg.InfoText))
            {
                left.Controls.Add(new Label
                {
                    Text = _cfg.InfoText,
                    AutoSize = true,
                    MaximumSize = new Size(InputWidth, 0),
                    Padding = new Padding(10, 8, 10, 8),
                    BackColor = Color.FromArgb(253, 243, 224),
                    ForeColor = Theme.TextColor,
                    Font = Theme.Small,
                    Margin = new Padding(0, 8, 0, 0)
                });
            }

            SetEditMode(false);
            return left;
        }

        private Control CreateInput(FieldDef field)
        {
            switch (field.Kind)
            {
                case FieldKind.Bool:
                    return new CheckBox
                    {
                        Text = field.Label,
                        Checked = true,
                        Width = InputWidth,
                        Height = 28,
                        Font = Theme.SemiBold,
                        ForeColor = Theme.Burgundy,
                        Margin = new Padding(0, 12, 0, 2)
                    };

                case FieldKind.Lookup:
                case FieldKind.Choice:
                    var combo = new ComboBox
                    {
                        DropDownStyle = ComboBoxStyle.DropDownList,
                        FlatStyle = FlatStyle.Flat,
                        Width = InputWidth,
                        Font = Theme.Base,
                        Margin = new Padding(0, 0, 0, 2)
                    };
                    if (field.Kind == FieldKind.Choice) combo.Items.AddRange(field.Choices);
                    return combo;

                case FieldKind.Integer:
                    return new TextBox
                    {
                        Width = InputWidth,
                        BorderStyle = BorderStyle.FixedSingle,
                        Font = Theme.Base,
                        MaxLength = field.MaxLength > 0 ? field.MaxLength : 6,
                        TextAlign = HorizontalAlignment.Right,
                        Margin = new Padding(0, 0, 0, 2)
                    };

                case FieldKind.Decimal:
                    return new TextBox
                    {
                        Width = InputWidth,
                        BorderStyle = BorderStyle.FixedSingle,
                        Font = Theme.Base,
                        MaxLength = field.MaxLength > 0 ? field.MaxLength : 14,
                        TextAlign = HorizontalAlignment.Right,
                        Margin = new Padding(0, 0, 0, 2)
                    };

                default:
                    return new TextBox
                    {
                        Width = InputWidth,
                        BorderStyle = BorderStyle.FixedSingle,
                        Font = Theme.Base,
                        MaxLength = field.MaxLength > 0 ? field.MaxLength : 0,
                        UseSystemPasswordChar = field.Password,
                        Margin = new Padding(0, 0, 0, 2)
                    };
            }
        }

        private Control BuildRightPanel()
        {
            var right = new Panel { Dock = DockStyle.Fill, Padding = new Padding(14, 0, 0, 0) };

            _grid = new DataGridView { Dock = DockStyle.Fill };
            Theme.StyleGrid(_grid);
            _grid.SelectionChanged += Grid_SelectionChanged;

            // Fill önce eklenir
            right.Controls.Add(_grid);

            if (_cfg.TriggerLogTable != null)
            {
                right.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 10 });
                right.Controls.Add(BuildTriggerPanel());
            }
            right.Controls.Add(BuildToolbar());
            return right;
        }

        private Control BuildToolbar()
        {
            var bar = new FlowLayoutPanel
            {
                Dock = DockStyle.Top,
                Height = 56,
                BackColor = Theme.Card,
                Padding = new Padding(10, 10, 0, 0),
                WrapContents = false
            };

            if (_cfg.SearchParam != null)
            {
                bar.Controls.Add(new Label
                {
                    Text = _cfg.SearchLabel, AutoSize = true, Font = Theme.SemiBold,
                    ForeColor = Theme.Burgundy, Margin = new Padding(0, 7, 6, 0)
                });
                _search = new TextBox { Width = 220, BorderStyle = BorderStyle.FixedSingle, Margin = new Padding(0, 4, 8, 0) };
                _search.KeyDown += delegate(object s, KeyEventArgs e)
                {
                    if (e.KeyCode == Keys.Enter) { e.SuppressKeyPress = true; RefreshList(); }
                };
                Button btnSearch = Theme.MakeButton("Ara", Glyph.Search, Theme.Burgundy, "Arama metnine göre listeyi filtreler (Enter).", _tip, 92, 32);
                btnSearch.Margin = new Padding(0, 1, 18, 0);
                btnSearch.Click += delegate { RefreshList(); };
                bar.Controls.Add(_search);
                bar.Controls.Add(btnSearch);
            }

            if (_cfg.Filter != null)
            {
                bar.Controls.Add(new Label
                {
                    Text = _cfg.Filter.Label, AutoSize = true, Font = Theme.SemiBold,
                    ForeColor = Theme.Burgundy, Margin = new Padding(0, 7, 6, 0)
                });
                _filter = new ComboBox
                {
                    DropDownStyle = ComboBoxStyle.DropDownList, FlatStyle = FlatStyle.Flat,
                    Width = 220, Margin = new Padding(0, 3, 18, 0)
                };
                if (_cfg.Filter.Choices != null)
                {
                    _filter.Items.Add("(Tümü)");
                    _filter.Items.AddRange(_cfg.Filter.Choices);
                    _filter.SelectedIndex = 0;
                }
                _filter.SelectionChangeCommitted += delegate { RefreshList(); };
                bar.Controls.Add(_filter);
            }

            if (_cfg.ShowAllParam != null)
            {
                _showAll = new CheckBox
                {
                    Text = _cfg.ShowAllText, AutoSize = true, Font = Theme.Base,
                    ForeColor = Theme.TextColor, Margin = new Padding(0, 7, 0, 0)
                };
                _showAll.CheckedChanged += delegate { RefreshList(); };
                bar.Controls.Add(_showAll);
            }

            if (_cfg.SearchParam == null && _cfg.Filter == null && _cfg.ShowAllParam == null)
            {
                bar.Controls.Add(new Label
                {
                    Text = "Liste", AutoSize = true, Font = Theme.SemiBold,
                    ForeColor = Theme.Burgundy, Margin = new Padding(0, 7, 0, 0)
                });
            }

            return bar;
        }

        private Control BuildTriggerPanel()
        {
            var panel = new Panel { Dock = DockStyle.Bottom, Height = 320, BackColor = Theme.Card };

            var layout = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 4,
                Padding = new Padding(0)
            };
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 32));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 44));
            layout.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            layout.RowStyles.Add(new RowStyle(SizeType.Absolute, 92));

            var title = new Label
            {
                Dock = DockStyle.Fill,
                Text = "  Trigger Günlüğü  ·  " + _cfg.TriggerLogTable + "  (son 25 işlem)",
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                BackColor = Color.FromArgb(253, 243, 224),
                TextAlign = ContentAlignment.MiddleLeft,
                Image = Theme.GlyphImage(Glyph.Flash, Theme.GoldDark, 18),
                ImageAlign = ContentAlignment.MiddleLeft,
                Padding = new Padding(22, 0, 0, 0)
            };

            var bar = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                WrapContents = false,
                Padding = new Padding(2, 6, 0, 0),
                BackColor = Theme.Card
            };
            bar.Controls.Add(new Label
            {
                Text = "Günlük ara:", AutoSize = true, Font = Theme.Small,
                ForeColor = Theme.Burgundy, Margin = new Padding(0, 6, 6, 0)
            });
            _logFilter = new TextBox { Width = 190, BorderStyle = BorderStyle.FixedSingle, Margin = new Padding(0, 3, 8, 0) };
            _logFilter.TextChanged += delegate { ApplyLogFilter(); };
            bar.Controls.Add(_logFilter);

            Button btnRefresh = Theme.MakeButton("Yenile", Glyph.Refresh, Theme.Gray, "Trigger günlüğünü yeniler.", _tip, 96, 30);
            btnRefresh.Margin = new Padding(0, 0, 8, 0);
            btnRefresh.Click += delegate { RefreshLog(); };
            bar.Controls.Add(btnRefresh);

            Button btnAll = Theme.MakeButton("Tüm Günlükler", Glyph.History, Theme.GoldDark, "Tüm tabloların işlem günlüklerini açar.", _tip, 150, 30);
            btnAll.Click += delegate { new LogForm(_cfg.TriggerLogTable).Show(this); };
            bar.Controls.Add(btnAll);

            _logGrid = new DataGridView { Dock = DockStyle.Fill };
            Theme.StyleGrid(_logGrid);

            var actionArea = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Card };
            var actions = new FlowLayoutPanel
            {
                Dock = DockStyle.Top,
                Height = 44,
                WrapContents = true,
                Padding = new Padding(0, 2, 0, 0),
                BackColor = Theme.Card
            };
            foreach (TriggerActionDef action in _cfg.TriggerActions)
            {
                Color color = action.Color.IsEmpty ? Theme.Burgundy : action.Color;
                Button button = Theme.MakeButton(action.Text, action.Glyph, color, action.Tip, _tip, 276, 34);
                TriggerActionDef captured = action;
                button.Click += delegate { RunTriggerAction(captured); };
                actions.Controls.Add(button);
            }

            _triggerResult = new Label
            {
                Dock = DockStyle.Fill,
                Text = "Trigger hazır. Bir işlem yapın veya test butonunu kullanın.",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                TextAlign = ContentAlignment.MiddleLeft,
                Padding = new Padding(4, 0, 0, 0),
                AutoEllipsis = true
            };

            actionArea.Controls.Add(_triggerResult);
            actionArea.Controls.Add(actions);

            layout.Controls.Add(title, 0, 0);
            layout.Controls.Add(bar, 0, 1);
            layout.Controls.Add(_logGrid, 0, 2);
            layout.Controls.Add(actionArea, 0, 3);
            panel.Controls.Add(layout);
            return panel;
        }

        // =============================================================
        //  VERİ YÜKLEME (hepsi stored procedure)
        // =============================================================
        private void LoadLookups()
        {
            try
            {
                foreach (FieldDef field in _cfg.Fields)
                {
                    if (field.Kind != FieldKind.Lookup) continue;
                    var combo = (ComboBox)_inputs[field];
                    DataTable table = LookupLoader.Load(field.LookupSp, field.LookupDisplay, false, !field.Required);
                    combo.DisplayMember = LookupLoader.DisplayColumn;
                    combo.ValueMember = field.LookupValue;
                    combo.DataSource = table;
                    combo.SelectedIndex = -1;
                }

                if (_cfg.Filter != null && _cfg.Filter.LookupSp != null)
                {
                    DataTable table = LookupLoader.Load(_cfg.Filter.LookupSp, _cfg.Filter.LookupDisplay, true, false);
                    _filter.DisplayMember = LookupLoader.DisplayColumn;
                    _filter.ValueMember = _cfg.Filter.LookupValue;
                    _filter.DataSource = table;
                    _filter.SelectedIndex = 0;
                }
            }
            catch (Exception ex)
            {
                ShowError(ex);
            }
        }

        private void RefreshList()
        {
            try
            {
                var parameters = new List<SqlParameter>();

                if (_cfg.SearchParam != null && _search != null && _search.Text.Trim().Length > 0)
                    parameters.Add(Db.P(_cfg.SearchParam, _search.Text.Trim()));

                if (_cfg.ShowAllParam != null && _showAll != null)
                    parameters.Add(Db.P(_cfg.ShowAllParam, _showAll.Checked));

                if (_cfg.Filter != null && _filter != null && _filter.SelectedIndex > 0)
                {
                    object value = _cfg.Filter.Choices != null
                        ? (object)_filter.SelectedItem.ToString()
                        : _filter.SelectedValue;
                    if (value != null && value != DBNull.Value)
                        parameters.Add(Db.P(_cfg.Filter.Param, value));
                }

                DataTable table = Db.Table(_cfg.ListSp, parameters.ToArray());

                _binding = true;
                try { Theme.BindGrid(_grid, table, _cfg.HiddenColumns); }
                finally { _binding = false; }

                _grid.ClearSelection();
                ClearForm(false);
                RefreshLog();
                SetStatus(table.Rows.Count + " kayıt listelendi.");
            }
            catch (Exception ex)
            {
                ShowError(ex);
            }
        }

        private void RefreshLog()
        {
            if (_cfg.TriggerLogTable == null || _logGrid == null) return;
            try
            {
                _logTable = Db.Table("sp_IslemLoglari_Listele",
                    Db.P("@TabloAdi", _cfg.TriggerLogTable), Db.P("@Top", 25));
                ApplyLogFilter();
            }
            catch (Exception ex)
            {
                SetStatus("Günlük yüklenemedi: " + ex.Message);
            }
        }

        private void ApplyLogFilter()
        {
            if (_logTable == null || _logGrid == null) return;

            string query = _logFilter == null ? string.Empty : _logFilter.Text.Trim();
            DataTable view = _logTable;

            if (query.Length > 0)
            {
                view = _logTable.Clone();
                foreach (DataRow row in _logTable.Rows)
                {
                    string text = string.Concat(
                        Convert.ToString(row["Aciklama"]), " ",
                        Convert.ToString(row["IslemTuru"]), " ",
                        Convert.ToString(row["KayitID"]));
                    if (text.IndexOf(query, StringComparison.CurrentCultureIgnoreCase) >= 0)
                        view.ImportRow(row);
                }
            }

            Theme.BindGrid(_logGrid, view, "LogID", "TabloAdi", "Kullanici");
            _logGrid.ClearSelection();
        }

        // =============================================================
        //  CRUD İŞLEMLERİ
        // =============================================================
        private void AddRecord()
        {
            try
            {
                var parameters = new List<SqlParameter>();
                foreach (FieldDef field in _cfg.Fields)
                {
                    if (!field.InAdd) continue;
                    object value;
                    if (!TryGetValue(field, false, out value)) return;
                    if (value != null) parameters.Add(Db.P(field.Param, value));
                }

                DataTable result = Db.Table(_cfg.AddSp, parameters.ToArray());
                string message = Db.MessageOf(result, "Kayıt eklendi.");
                string key = KeyFromResult(result);

                RefreshList();
                SetStatus(message + (key.Length > 0 ? "  (" + key + ")" : string.Empty));
                SetTriggerResult("Ekleme tamamlandı; trigger günlüğü güncellendi.", true);
            }
            catch (Exception ex)
            {
                ShowError(ex);
            }
        }

        private void UpdateRecord()
        {
            if (_key.Count == 0)
            {
                MessageBox.Show("Önce tablodan güncellenecek kaydı seçin.", "Kayıt seçilmedi",
                    MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            try
            {
                List<SqlParameter> parameters = KeyParameters();
                foreach (FieldDef field in _cfg.Fields)
                {
                    if (!field.InUpdate) continue;
                    object value;
                    if (!TryGetValue(field, true, out value)) return;
                    if (value != null) parameters.Add(Db.P(field.Param, value));
                }

                DataTable result = Db.Table(_cfg.UpdateSp, parameters.ToArray());
                string message = Db.MessageOf(result, "Kayıt güncellendi.");
                string keyText = KeyText();
                RefreshList();
                SetStatus(message + "  (" + keyText + ")");
                SetTriggerResult("Güncelleme tamamlandı; trigger günlüğü güncellendi.", true);
            }
            catch (Exception ex)
            {
                ShowError(ex);
            }
        }

        private void DeleteRecord()
        {
            if (_key.Count == 0)
            {
                MessageBox.Show("Önce tablodan silinecek kaydı seçin.", "Kayıt seçilmedi",
                    MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }

            DialogResult answer = MessageBox.Show(
                "Seçili kayıt (" + KeyText() + ") silinsin mi?",
                _cfg.Title + " - Silme onayı", MessageBoxButtons.YesNo, MessageBoxIcon.Question);
            if (answer != DialogResult.Yes) return;

            try
            {
                DataTable result = Db.Table(_cfg.DeleteSp, KeyParameters().ToArray());
                string message = Db.MessageOf(result, _cfg.DeleteSuccessText ?? "Kayıt silindi.");
                RefreshList();
                SetStatus(message);
                SetTriggerResult("Silme tamamlandı; trigger günlüğü güncellendi.", true);
            }
            catch (Exception ex)
            {
                ShowError(ex);
            }
        }

        // =============================================================
        //  TRIGGER EK İŞLEMLERİ
        // =============================================================
        private void RunTriggerAction(TriggerActionDef action)
        {
            try
            {
                switch (action.Kind)
                {
                    case TriggerActionKind.RefreshLog:
                        RefreshLog();
                        SetTriggerResult("Günlük yenilendi.", true);
                        break;

                    case TriggerActionKind.OpenAllLogs:
                        new LogForm(_cfg.TriggerLogTable).Show(this);
                        break;

                    case TriggerActionKind.CloseSelectedAdisyon:
                        CloseSelectedAdisyon();
                        break;

                    case TriggerActionKind.SoftDeleteSelected:
                        SoftDeleteSelected();
                        break;

                    case TriggerActionKind.AddToClosedAdisyonTest:
                        AddToClosedAdisyonTest();
                        break;

                    case TriggerActionKind.UpdateClosedOrderTest:
                        UpdateClosedOrderTest();
                        break;

                    case TriggerActionKind.DeleteMenuWithOrdersTest:
                        DeleteMenuWithOrdersTest();
                        break;

                    case TriggerActionKind.ReopenClosedAdisyonTest:
                        ReopenClosedAdisyonTest();
                        break;
                }
            }
            catch (Exception ex)
            {
                ShowError(ex);
            }
        }

        private void CloseSelectedAdisyon()
        {
            if (_key.Count == 0 || _currentRow == null)
            {
                ShowSelectInfo("kapatmak");
                return;
            }

            int adisyonId = Convert.ToInt32(_key["AdisyonID"]);
            int masaId = Convert.ToInt32(_currentRow["MasaID"]);
            object musteriId = _currentRow["MusteriID"];
            if (musteriId == DBNull.Value) musteriId = null;
            decimal indirim = Convert.ToDecimal(_currentRow["IndirimOrani"]);
            string aciklama = _currentRow.Row.Table.Columns.Contains("Aciklama")
                ? Convert.ToString(_currentRow["Aciklama"])
                : null;

            DataTable result = Db.Table("sp_Adisyonlar_Guncelle",
                Db.P("@AdisyonID", adisyonId),
                Db.P("@MasaID", masaId),
                Db.P("@MusteriID", musteriId),
                Db.P("@IndirimOrani", indirim),
                Db.P("@Durum", "Kapali"),
                Db.P("@Aciklama", aciklama));

            string message = Db.MessageOf(result, "Adisyon kapatıldı.");
            RefreshList();
            SetTriggerResult("Adisyon kapatıldı: " + message, true);
        }

        private void SoftDeleteSelected()
        {
            if (_key.Count == 0)
            {
                ShowSelectInfo("soft delete etmek");
                return;
            }

            DialogResult answer = MessageBox.Show(
                "Seçili müşteri (" + KeyText() + ") soft delete edilsin mi?\n\n" +
                "Fiziksel silme yapılmaz; kayıt maskelenir ve geçmiş adisyonlar korunur.",
                "INSTEAD OF DELETE", MessageBoxButtons.YesNo, MessageBoxIcon.Question);
            if (answer != DialogResult.Yes) return;

            DataTable result = Db.Table(_cfg.DeleteSp, KeyParameters().ToArray());
            string message = Db.MessageOf(result, _cfg.DeleteSuccessText ?? "Müşteri soft-delete edildi.");
            RefreshList();
            SetTriggerResult("Soft delete tamamlandı: " + message, true);
        }

        private void AddToClosedAdisyonTest()
        {
            DataTable closed = Db.Table("sp_Adisyonlar_Listele", Db.P("@Durum", "Kapali"));
            if (closed.Rows.Count == 0)
            {
                SetTriggerResult("Test için kapalı adisyon bulunamadı.", false);
                MessageBox.Show("Önce bir adisyonu kapatın; ardından bu testi tekrar deneyin.",
                    "Kapalı adisyon yok", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }

            DataTable menus = Db.Table("sp_Menuler_Listele", Db.P("@SadeceAktif", true));
            if (menus.Rows.Count == 0)
            {
                SetTriggerResult("Test için aktif menü bulunamadı.", false);
                return;
            }

            int adisyonId = Convert.ToInt32(closed.Rows[0]["AdisyonID"]);
            int menuId = Convert.ToInt32(menus.Rows[0]["MenuID"]);

            try
            {
                DataTable result = Db.Table("sp_Siparisler_Ekle",
                    Db.P("@AdisyonID", adisyonId),
                    Db.P("@MenuID", menuId),
                    Db.P("@Adet", (short)1));

                // Beklenmeyen başarı: oluşan satırı temizle
                if (result.Rows.Count > 0 && result.Columns.Contains("SiparisID"))
                {
                    try
                    {
                        Db.Table("sp_Siparisler_Sil", Db.P("@SiparisID", result.Rows[0]["SiparisID"]));
                    }
                    catch { /* temizlik denemesi */ }
                }

                SetTriggerResult("Test başarısız: kapalı adisyona sipariş eklenebildi!", false);
                MessageBox.Show("Beklenmeyen sonuç: kapalı adisyona sipariş eklenebildi.\n" +
                                "Trigger ve SP kontrolünü inceleyin.",
                    "Trigger testi başarısız", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            catch (Exception ex)
            {
                SetTriggerResult("Test başarılı: kapalı adisyona sipariş engellendi.", true);
                MessageBox.Show("Beklenen iş kuralı hatası alındı:\n\n" + ex.Message,
                    "Trigger testi başarılı", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            finally
            {
                RefreshLog();
            }
        }

        private void UpdateClosedOrderTest()
        {
            DataTable closed = Db.Table("sp_Adisyonlar_Listele", Db.P("@Durum", "Kapali"));
            if (closed.Rows.Count == 0)
            {
                SetTriggerResult("Test için kapalı adisyon bulunamadı.", false);
                return;
            }

            int adisyonId = Convert.ToInt32(closed.Rows[0]["AdisyonID"]);
            DataTable orders = Db.Table("sp_Siparisler_Listele", Db.P("@AdisyonID", adisyonId));
            if (orders.Rows.Count == 0)
            {
                SetTriggerResult("Kapalı adisyonun sipariş satırı yok; test yapılamadı.", false);
                return;
            }

            DataRow order = orders.Rows[0];
            try
            {
                Db.Table("sp_Siparisler_Guncelle",
                    Db.P("@SiparisID", order["SiparisID"]),
                    Db.P("@Adet", order["Adet"]),
                    Db.P("@BirimFiyat", order["BirimFiyat"]),
                    Db.P("@Durum", order["Durum"]),
                    Db.P("@Notlar", order["Notlar"]));

                SetTriggerResult("Test başarısız: kapalı sipariş güncellenebildi!", false);
                MessageBox.Show("Beklenmeyen sonuç: kapalı adisyonun siparişi güncellenebildi.",
                    "Trigger testi başarısız", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            catch (Exception ex)
            {
                SetTriggerResult("Test başarılı: kapalı sipariş güncellemesi engellendi.", true);
                MessageBox.Show("Beklenen iş kuralı hatası alındı:\n\n" + ex.Message,
                    "Trigger testi başarılı", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            finally
            {
                RefreshLog();
            }
        }

        private void DeleteMenuWithOrdersTest()
        {
            DataTable menus = Db.Table("sp_Menuler_Listele");
            DataRow target = null;
            foreach (DataRow row in menus.Rows)
            {
                if (row["ToplamSatilanAdet"] != DBNull.Value &&
                    Convert.ToInt32(row["ToplamSatilanAdet"]) > 0)
                {
                    target = row;
                    break;
                }
            }

            if (target == null)
            {
                SetTriggerResult("Siparişi olan menü bulunamadı; test yapılamadı.", false);
                return;
            }

            try
            {
                Db.Table("sp_Menuler_Sil", Db.P("@MenuID", target["MenuID"]));
                SetTriggerResult("Test başarısız: siparişi olan menü silinebildi!", false);
                MessageBox.Show("Beklenmeyen sonuç: siparişi olan menü silinebildi.",
                    "Trigger testi başarısız", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            catch (Exception ex)
            {
                SetTriggerResult("Test başarılı: siparişi olan menü silinemedi.", true);
                MessageBox.Show("Beklenen iş kuralı hatası alındı:\n\n" + ex.Message,
                    "Trigger testi başarılı", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            finally
            {
                RefreshLog();
            }
        }

        private void ReopenClosedAdisyonTest()
        {
            DataTable closed = Db.Table("sp_Adisyonlar_Listele", Db.P("@Durum", "Kapali"));
            if (closed.Rows.Count == 0)
            {
                SetTriggerResult("Test için kapalı adisyon bulunamadı.", false);
                return;
            }

            DataRow adisyon = closed.Rows[0];
            try
            {
                Db.Table("sp_Adisyonlar_Guncelle",
                    Db.P("@AdisyonID", adisyon["AdisyonID"]),
                    Db.P("@MasaID", adisyon["MasaID"]),
                    Db.P("@MusteriID", adisyon["MusteriID"]),
                    Db.P("@IndirimOrani", adisyon["IndirimOrani"]),
                    Db.P("@Durum", "Acik"),
                    Db.P("@Aciklama", adisyon["Aciklama"]));

                SetTriggerResult("Test başarısız: kapalı adisyon yeniden açılabildi!", false);
                MessageBox.Show("Beklenmeyen sonuç: kapalı adisyon yeniden açılabildi.",
                    "Trigger testi başarısız", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            catch (Exception ex)
            {
                SetTriggerResult("Test başarılı: kapalı adisyon yeniden açılamadı.", true);
                MessageBox.Show("Beklenen iş kuralı hatası alındı:\n\n" + ex.Message,
                    "Trigger testi başarılı", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            finally
            {
                RefreshLog();
            }
        }

        private void ShowSelectInfo(string action)
        {
            MessageBox.Show("Önce tablodan bir kayıt seçin.", "Kayıt seçilmedi",
                MessageBoxButtons.OK, MessageBoxIcon.Information);
            SetTriggerResult("İşlem için önce bir kayıt seçmelisiniz (" + action + ").", false);
        }

        private void SetTriggerResult(string message, bool success)
        {
            if (_triggerResult == null) return;
            _triggerResult.Text = message;
            _triggerResult.ForeColor = success ? Theme.Green : Theme.Red;
        }

        // =============================================================
        //  FORM <-> GRID
        // =============================================================
        private void Grid_SelectionChanged(object sender, EventArgs e)
        {
            if (_binding || _grid.CurrentRow == null || !_grid.CurrentRow.Selected) return;
            var view = _grid.CurrentRow.DataBoundItem as DataRowView;
            if (view != null) FillForm(view);
        }

        private void FillForm(DataRowView view)
        {
            DataRow row = view.Row;
            _currentRow = view;
            _key.Clear();
            foreach (string columnName in _cfg.EffectiveKeyColumns)
            {
                if (row.Table.Columns.Contains(columnName))
                    _key[columnName] = row[columnName];
            }

            foreach (FieldDef field in _cfg.Fields)
            {
                Control input = _inputs[field];
                if (field.Password)
                {
                    // Şifre listeleme sonucunda gelmez; her seçimde kutu boşaltılır.
                    input.Text = string.Empty;
                    continue;
                }
                if (!row.Table.Columns.Contains(field.Name)) continue;
                object value = row[field.Name];
                bool isNull = value == DBNull.Value;

                switch (field.Kind)
                {
                    case FieldKind.Bool:
                        ((CheckBox)input).Checked = !isNull && Convert.ToBoolean(value);
                        break;

                    case FieldKind.Lookup:
                        var lookup = (ComboBox)input;
                        if (isNull)
                        {
                            lookup.SelectedIndex = field.Required ? -1 : (lookup.Items.Count > 0 ? 0 : -1);
                        }
                        else
                        {
                            lookup.SelectedValue = value;
                        }
                        break;

                    case FieldKind.Choice:
                        var choice = (ComboBox)input;
                        choice.SelectedIndex = isNull ? -1 : choice.Items.IndexOf(Convert.ToString(value));
                        break;

                    case FieldKind.Decimal:
                        input.Text = isNull ? string.Empty : Convert.ToDecimal(value).ToString("0.00", CultureInfo.CurrentCulture);
                        break;

                    default:
                        input.Text = isNull ? string.Empty : Convert.ToString(value, CultureInfo.CurrentCulture);
                        break;
                }
            }

            SetEditMode(true);
            SetStatus("Seçili kayıt: " + KeyText() + "  (Güncelle / Sil kullanılabilir)");
        }

        private void ClearForm(bool clearSelection)
        {
            foreach (FieldDef field in _cfg.Fields)
            {
                Control input = _inputs[field];
                switch (field.Kind)
                {
                    case FieldKind.Bool:
                        ((CheckBox)input).Checked = true;
                        break;
                    case FieldKind.Lookup:
                        var lookup = (ComboBox)input;
                        lookup.SelectedIndex = field.Required ? -1 : (lookup.Items.Count > 0 ? 0 : -1);
                        break;
                    case FieldKind.Choice:
                        ((ComboBox)input).SelectedIndex = -1;
                        break;
                    default:
                        input.Text = string.Empty;
                        break;
                }
            }

            _currentRow = null;
            _key.Clear();
            SetEditMode(false);

            if (clearSelection)
            {
                _grid.ClearSelection();
                SetStatus("Form temizlendi. Yeni kayıt ekleyebilirsiniz.");
            }
        }

        /// <summary>Düzenleme modunda yalnızca güncellenebilir alanlar, yeni kayıt modunda yalnızca eklenebilir alanlar açıktır.</summary>
        private void SetEditMode(bool editing)
        {
            foreach (FieldDef field in _cfg.Fields)
            {
                Control input = _inputs[field];
                input.Enabled = editing ? field.InUpdate : field.InAdd;
            }
            if (_btnAdd != null) _btnAdd.Enabled = !editing;
            if (_btnUpdate != null) _btnUpdate.Enabled = editing;
            if (_btnDelete != null) _btnDelete.Enabled = editing;
        }

        // =============================================================
        //  DOĞRULAMA VE DEĞER OKUMA
        // =============================================================
        private bool TryGetValue(FieldDef field, bool editing, out object value)
        {
            value = null;
            Control input = _inputs[field];
            bool required = field.Required || (editing && field.RequiredForUpdate);

            switch (field.Kind)
            {
                case FieldKind.Bool:
                    value = ((CheckBox)input).Checked;
                    return true;

                case FieldKind.Lookup:
                    var lookup = (ComboBox)input;
                    object selected = lookup.SelectedValue;
                    if (lookup.SelectedIndex < 0 || selected == null || selected == DBNull.Value)
                    {
                        if (required) return Warn(field, input, field.Label + " seçmelisiniz.");
                        return true;
                    }
                    value = selected;
                    return true;

                case FieldKind.Choice:
                    var choice = (ComboBox)input;
                    if (choice.SelectedIndex < 0)
                    {
                        if (required) return Warn(field, input, field.Label + " seçmelisiniz.");
                        return true;
                    }
                    value = choice.SelectedItem.ToString();
                    return true;

                default:
                    string text = input.Text.Trim();
                    if (text.Length == 0)
                    {
                        if (required) return Warn(field, input, field.Label + " alanı boş bırakılamaz.");
                        return true;
                    }

                    if (field.Kind == FieldKind.Integer)
                    {
                        int number;
                        if (!int.TryParse(text, out number))
                            return Warn(field, input, field.Label + " için geçerli bir tam sayı girin.");
                        value = number;
                        return true;
                    }

                    if (field.Kind == FieldKind.Decimal)
                    {
                        decimal amount;
                        if (!TryParseDecimal(text, out amount))
                            return Warn(field, input, field.Label + " için geçerli bir sayı girin (örn. 125,50).");
                        value = amount;
                        return true;
                    }

                    value = text;
                    return true;
            }
        }

        /// <summary>Türkçe (virgül) ve İngilizce (nokta) ondalık ayırıcılarını birlikte destekler.</summary>
        private static bool TryParseDecimal(string text, out decimal amount)
        {
            string normalized = text.Trim();

            if (CultureInfo.CurrentCulture.NumberFormat.NumberDecimalSeparator == ",")
            {
                if (normalized.Contains(".") && !normalized.Contains(","))
                    normalized = normalized.Replace('.', ',');
                normalized = normalized.Replace(" ", string.Empty);
            }

            if (decimal.TryParse(normalized, NumberStyles.Number, CultureInfo.CurrentCulture, out amount))
                return true;

            return decimal.TryParse(normalized, NumberStyles.Number, CultureInfo.InvariantCulture, out amount);
        }

        private bool Warn(FieldDef field, Control input, string message)
        {
            MessageBox.Show(message, "Eksik veya hatalı bilgi", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            input.Focus();
            return false;
        }

        // =============================================================
        //  ANAHTAR / DURUM YARDIMCILARI
        // =============================================================
        private List<SqlParameter> KeyParameters()
        {
            var parameters = new List<SqlParameter>();
            string[] columns = _cfg.EffectiveKeyColumns;
            string[] names = _cfg.EffectiveKeyParams;

            for (int i = 0; i < columns.Length; i++)
            {
                if (_key.ContainsKey(columns[i]))
                    parameters.Add(Db.P(names[i], _key[columns[i]]));
            }
            return parameters;
        }

        private string KeyText()
        {
            string[] columns = _cfg.EffectiveKeyColumns;
            var parts = new List<string>();
            foreach (string column in columns)
            {
                object value;
                parts.Add(_key.TryGetValue(column, out value) ? Convert.ToString(value) : "?");
            }

            string text = string.Join(" / ", parts);
            return columns.Length == 1 ? "#" + text : text;
        }

        private string KeyFromResult(DataTable result)
        {
            if (result == null || result.Rows.Count == 0) return string.Empty;

            var parts = new List<string>();
            foreach (string column in _cfg.EffectiveKeyColumns)
            {
                if (result.Columns.Contains(column))
                    parts.Add(result.Rows[0][column].ToString());
            }

            if (parts.Count > 0) return string.Join(" / ", parts);
            if (result.Columns.Count > 0) return result.Rows[0][0].ToString();
            return string.Empty;
        }

        private void SetStatus(string text)
        {
            if (_status != null) _status.Text = text;
        }

        private void ShowError(Exception ex)
        {
            // THROW ile fırlatılan Türkçe iş kuralı mesajları doğrudan kullanıcıya gösterilir
            MessageBox.Show(ex.Message, "İşlem yapılamadı", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            SetStatus("Hata: " + ex.Message);
            SetTriggerResult("Hata: " + ex.Message, false);
        }
    }
}
