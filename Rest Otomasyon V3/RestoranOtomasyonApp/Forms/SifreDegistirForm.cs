using System;
using System.Drawing;
using System.Windows.Forms;
using RestoranOtomasyonApp.Data;
using RestoranOtomasyonApp.UI;

namespace RestoranOtomasyonApp.Forms
{
    /// <summary>Giriş yapmış personelin kendi şifresini değiştirdiği diyalog.</summary>
    public class SifreDegistirForm : Form
    {
        private readonly TextBox _txtEski;
        private readonly TextBox _txtYeni;
        private readonly TextBox _txtTekrar;
        private readonly Label _lblHata;
        private readonly int _garsonId;

        private SifreDegistirForm(int garsonId, string adSoyad)
        {
            _garsonId = garsonId;

            Text = "Şifre Değiştir";
            ClientSize = new Size(440, 402);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            StartPosition = FormStartPosition.CenterParent;
            MaximizeBox = false;
            MinimizeBox = false;
            ShowInTaskbar = false;
            Theme.Apply(this);

            var header = new Panel { Dock = DockStyle.Top, Height = 56, BackColor = Theme.Burgundy };
            header.Controls.Add(new PictureBox
            {
                Image = Theme.GlyphImage(Glyph.Lock, Theme.Gold, 26),
                Size = new Size(32, 32),
                Location = new Point(16, 10),
                SizeMode = PictureBoxSizeMode.CenterImage,
                BackColor = Color.Transparent
            });
            header.Controls.Add(new Label
            {
                Text = "Şifre Değiştir",
                Font = new Font("Segoe UI Semibold", 14f),
                ForeColor = Color.White,
                AutoSize = true,
                Location = new Point(56, 12),
                BackColor = Color.Transparent
            });
            header.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 3, BackColor = Theme.Gold });

            var body = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Cream };
            body.Controls.Add(new Label
            {
                Text = "Giriş yapan: " + adSoyad,
                Font = Theme.SemiBold,
                ForeColor = Theme.Burgundy,
                AutoSize = true,
                Location = new Point(20, 14),
                BackColor = Color.Transparent
            });

            _txtEski = AddField(body, "Mevcut şifre", 44);
            _txtYeni = AddField(body, "Yeni şifre (en az 4 karakter)", 102);
            _txtTekrar = AddField(body, "Yeni şifre (tekrar)", 160);

            _lblHata = new Label
            {
                Location = new Point(20, 244),
                AutoSize = true,
                MaximumSize = new Size(400, 0),
                ForeColor = Theme.Red,
                Font = Theme.SemiBold,
                BackColor = Color.Transparent
            };

            var btnKaydet = Theme.MakeButton("Kaydet", Glyph.Save, Theme.Green,
                "Yeni şifreyi kaydeder (sp_Garsonlar_SifreDegistir).", null, 160, 42);
            btnKaydet.Location = new Point(20, 284);
            btnKaydet.Margin = new Padding(0);
            btnKaydet.Click += delegate { Kaydet(); };

            var btnIptal = Theme.MakeButton("Vazgeç", Glyph.Cancel, Theme.Gray,
                "Şifre değiştirmeden kapatır.", null, 120, 42);
            btnIptal.Location = new Point(190, 284);
            btnIptal.Margin = new Padding(0);
            btnIptal.Click += delegate
            {
                DialogResult = DialogResult.Cancel;
                Close();
            };

            body.Controls.Add(_lblHata);
            body.Controls.Add(btnKaydet);
            body.Controls.Add(btnIptal);

            Controls.Add(body);
            Controls.Add(header);

            AcceptButton = btnKaydet;
            CancelButton = btnIptal;
            Shown += delegate { _txtEski.Focus(); };
        }

        private TextBox AddField(Panel body, string label, int y)
        {
            Label lbl = Theme.FieldLabel(label, 400);
            lbl.Location = new Point(20, y);
            body.Controls.Add(lbl);

            var box = new TextBox
            {
                Location = new Point(20, y + 26),
                Width = 400,
                Font = new Font("Segoe UI", 11.5f),
                BorderStyle = BorderStyle.FixedSingle,
                UseSystemPasswordChar = true,
                MaxLength = 60
            };
            body.Controls.Add(box);
            return box;
        }

        private void Kaydet()
        {
            string eski = _txtEski.Text;
            string yeni = _txtYeni.Text;
            string tekrar = _txtTekrar.Text;

            if (eski.Length == 0) { Hata("Mevcut şifrenizi girin.", _txtEski); return; }
            if (yeni.Length < 4) { Hata("Yeni şifre en az 4 karakter olmalıdır.", _txtYeni); return; }
            if (yeni != tekrar) { Hata("Yeni şifreler birbiriyle eşleşmiyor.", _txtTekrar); return; }

            try
            {
                string mesaj = PosRepository.SifreDegistir(_garsonId, eski, yeni);
                MessageBox.Show(mesaj, "Şifre değiştirildi", MessageBoxButtons.OK, MessageBoxIcon.Information);
                DialogResult = DialogResult.OK;
                Close();
            }
            catch (Exception ex)
            {
                Hata(ex.Message, _txtEski);
            }
        }

        private void Hata(string mesaj, TextBox odak)
        {
            _lblHata.Text = mesaj;
            if (odak != null)
            {
                odak.SelectAll();
                odak.Focus();
            }
        }

        public static bool Ask(IWin32Window owner, int garsonId, string adSoyad)
        {
            using (var form = new SifreDegistirForm(garsonId, adSoyad))
            {
                return form.ShowDialog(owner) == DialogResult.OK;
            }
        }
    }
}
