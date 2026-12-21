using System;
using System.Drawing;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>
    /// Patron (yönetici) girişi. Şifre App.config içindeki "PatronSifresi" ayarından okunur.
    /// Yalnızca patron modunda: Yönetim Paneli ve Ayın Çalışanı ekranları açılabilir.
    /// </summary>
    public class PatronGirisForm : Form
    {
        private readonly TextBox _txtSifre;
        private readonly Label _lblHata;

        private PatronGirisForm()
        {
            Text = "Patron Girişi";
            ClientSize = new Size(430, 286);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            StartPosition = FormStartPosition.CenterParent;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = false;
            Theme.Apply(this);

            var page = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 2,
                Padding = new Padding(0)
            };
            page.RowStyles.Add(new RowStyle(SizeType.Absolute, 58));
            page.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            var header = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Burgundy };
            header.Controls.Add(new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Lock, Theme.Gold, 26),
                Size = new Size(32, 32),
                Location = new Point(18, 11),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            });
            header.Controls.Add(new Label
            {
                Text = "Patron Girişi",
                Font = new Font("Segoe UI Semibold", 14f),
                ForeColor = Color.White,
                AutoSize = true,
                Location = new Point(58, 13),
                BackColor = Color.Transparent
            });
            header.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 3, BackColor = Theme.Gold });

            var body = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Cream };
            body.Controls.Add(new Label
            {
                Text = "Yönetici şifresi",
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(22, 16)
            });
            _txtSifre = new TextBox
            {
                Location = new Point(22, 42),
                Width = 386,
                Font = new Font("Segoe UI", 13f),
                BorderStyle = BorderStyle.FixedSingle,
                UseSystemPasswordChar = true,
                MaxLength = 40
            };
            _lblHata = new Label
            {
                Location = new Point(22, 80),
                AutoSize = true,
                ForeColor = Theme.Red,
                Font = Theme.Small,
                Text = string.Empty
            };
            body.Controls.Add(new Label
            {
                Text = "Ayın Çalışanı ve Yönetim Paneli yalnızca patron modundadır.",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = true,
                Location = new Point(22, 104)
            });

            var btnGiris = Theme.MakeButton("Giriş Yap", Glyph.Lock, Theme.Green,
                "Şifreyi doğrular ve patron modunu açar.", null, 158, 40);
            btnGiris.Location = new Point(22, 140);
            btnGiris.Margin = new Padding(0);
            var btnIptal = Theme.MakeButton("İptal", Glyph.Cancel, Theme.Gray,
                "Vazgeçer ve garson ekranına döner.", null, 120, 40);
            btnIptal.Location = new Point(190, 140);
            btnIptal.Margin = new Padding(0);

            btnGiris.Click += delegate { TryLogin(); };
            btnIptal.Click += delegate
            {
                DialogResult = DialogResult.Cancel;
                Close();
            };

            body.Controls.Add(_txtSifre);
            body.Controls.Add(_lblHata);
            body.Controls.Add(btnGiris);
            body.Controls.Add(btnIptal);

            page.Controls.Add(header, 0, 0);
            page.Controls.Add(body, 0, 1);
            Controls.Add(page);

            AcceptButton = btnGiris;
            CancelButton = btnIptal;
            Shown += delegate { _txtSifre.Focus(); };
        }

        private void TryLogin()
        {
            if (Session.PatronSifresiDogru(_txtSifre.Text))
            {
                DialogResult = DialogResult.OK;
                Close();
                return;
            }

            _lblHata.Text = "Şifre hatalı. Tekrar deneyin.";
            _txtSifre.SelectAll();
            _txtSifre.Focus();
        }

        /// <summary>Şifre doğruysa true döner.</summary>
        public static bool Ask(IWin32Window owner)
        {
            using (var form = new PatronGirisForm())
            {
                return form.ShowDialog(owner) == DialogResult.OK;
            }
        }
    }
}
