using System;
using System.Drawing;
using System.Windows.Forms;
using RestoranOtomasyonApp.Models;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Boş bir masa için rezervasyon saati ve notu (müşteri adı) alan küçük diyalog.</summary>
    public class RezervasyonForm : Form
    {
        private readonly DateTimePicker _dtSaat;
        private readonly TextBox _txtNot;
        private readonly Label _lblHata;

        public DateTime RezervasyonSaati { get; private set; }
        public string RezervasyonNotu { get; private set; }

        private RezervasyonForm(MasaOzet masa)
        {
            Text = "Rezervasyon · Masa " + masa.MasaNo;
            ClientSize = new Size(460, 306);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            StartPosition = FormStartPosition.CenterParent;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = false;
            Theme.Apply(this);

            var header = new Panel { Dock = DockStyle.Top, Height = 56, BackColor = Theme.Burgundy };
            header.Controls.Add(new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Calendar, Theme.Gold, 26),
                Size = new Size(32, 32),
                Location = new Point(16, 10),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            });
            header.Controls.Add(new Label
            {
                Text = "Rezervasyon · Masa " + masa.MasaNo,
                Font = new Font("Segoe UI Semibold", 14f),
                ForeColor = Color.White,
                AutoSize = true,
                Location = new Point(56, 12),
                BackColor = Color.Transparent
            });
            header.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 3, BackColor = Theme.RezerveYellow });

            var body = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Cream };

            body.Controls.Add(new Label
            {
                Text = string.Format("Masa {0} · {1} · {2} kişilik", masa.MasaNo, masa.Bolum, masa.Kapasite),
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(20, 14),
                BackColor = Color.Transparent
            });

            Label lblSaat = Theme.FieldLabel("Rezervasyon saati", 180);
            lblSaat.Location = new Point(20, 46);
            body.Controls.Add(lblSaat);

            _dtSaat = new DateTimePicker
            {
                Location = new Point(20, 72),
                Width = 180,
                Format = DateTimePickerFormat.Custom,
                CustomFormat = "HH:mm",
                ShowUpDown = true,
                Font = new Font("Segoe UI Semibold", 12f),
                Value = DateTime.Now.AddHours(1)
            };

            Label lblNot = Theme.FieldLabel("Not / müşteri adı (isteğe bağlı)", 220);
            lblNot.Location = new Point(220, 46);
            body.Controls.Add(lblNot);

            _txtNot = new TextBox
            {
                Location = new Point(220, 73),
                Width = 218,
                Font = Theme.Base,
                BorderStyle = BorderStyle.FixedSingle,
                MaxLength = 100
            };

            body.Controls.Add(new Label
            {
                Text = "Masa kartında sarı \"REZERVE\" olarak görünür. Adisyon açılınca rezervasyon otomatik kalkar.",
                Font = Theme.Small,
                ForeColor = Theme.Muted,
                AutoSize = false,
                Size = new Size(420, 34),
                Location = new Point(20, 116),
                BackColor = Color.Transparent
            });

            _lblHata = new Label
            {
                Location = new Point(20, 154),
                AutoSize = true,
                MaximumSize = new Size(420, 0),
                ForeColor = Theme.Red,
                Font = Theme.SemiBold,
                BackColor = Color.Transparent
            };

            var btnKaydet = Theme.MakeButton("Rezerve Et", Glyph.Calendar, Theme.GoldDark,
                "Masayı seçilen saat için rezerve eder.", null, 174, 42);
            btnKaydet.Location = new Point(20, 196);
            btnKaydet.Margin = new Padding(0);
            btnKaydet.Click += delegate { Kaydet(); };

            var btnIptal = Theme.MakeButton("Vazgeç", Glyph.Cancel, Theme.Gray,
                "Rezervasyon yapmadan kapatır.", null, 126, 42);
            btnIptal.Location = new Point(204, 196);
            btnIptal.Margin = new Padding(0);
            btnIptal.Click += delegate
            {
                DialogResult = DialogResult.Cancel;
                Close();
            };

            body.Controls.Add(_dtSaat);
            body.Controls.Add(_txtNot);
            body.Controls.Add(_lblHata);
            body.Controls.Add(btnKaydet);
            body.Controls.Add(btnIptal);

            Controls.Add(body);
            Controls.Add(header);

            AcceptButton = btnKaydet;
            CancelButton = btnIptal;
            Shown += delegate { _txtNot.Focus(); };
        }

        private void Kaydet()
        {
            DateTime bugun = DateTime.Today;
            DateTime saat = bugun.AddHours(_dtSaat.Value.Hour).AddMinutes(_dtSaat.Value.Minute);
            if (saat < DateTime.Now.AddMinutes(-5))
            {
                saat = saat.AddDays(1); // bugünkü saat geçtiyse yarın için kabul et
            }

            RezervasyonSaati = saat;
            RezervasyonNotu = _txtNot.Text.Trim();
            DialogResult = DialogResult.OK;
            Close();
        }

        /// <summary>Kullanıcı rezervasyon bilgilerini onaylarsa true döner.</summary>
        public static bool Ask(IWin32Window owner, MasaOzet masa, out DateTime saat, out string not)
        {
            using (var form = new RezervasyonForm(masa))
            {
                bool ok = form.ShowDialog(owner) == DialogResult.OK;
                saat = form.RezervasyonSaati;
                not = form.RezervasyonNotu;
                return ok;
            }
        }
    }
}
