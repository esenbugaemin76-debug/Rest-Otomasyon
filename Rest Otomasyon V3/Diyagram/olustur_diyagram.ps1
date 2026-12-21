# =====================================================================================
#  Restoran Satış Otomasyonu — ER Diyagramı (SVG) üretici
#  Kullanım: powershell -ExecutionPolicy Bypass -File .\Diyagram\olustur_diyagram.ps1
#  Çıktı   : Diyagram/ER_Diyagram.svg
# =====================================================================================
$ErrorActionPreference = 'Stop'
$outPath = Join-Path $PSScriptRoot 'ER_Diyagram.svg'

$W = 1600; $H = 1120; $TW = 280; $HH = 36; $RH = 21

$tables = @(
    [pscustomobject]@{ Id='Kategoriler'; X=50; Y=80; Color='#D35400'; Cols=@(
        @('KategoriID','INT','PK'), @('KategoriAdi','NVARCHAR(60)','UQ'), @('Aciklama','NVARCHAR(250)',''),
        @('AktifMi','BIT',''), @('OlusturmaTarihi','DATETIME2(0)','')) }
    [pscustomobject]@{ Id='Menuler'; X=430; Y=80; Color='#E67E22'; Cols=@(
        @('MenuID','INT','PK'), @('KategoriID','INT','FK'), @('MenuAdi','NVARCHAR(100)','UQ'),
        @('Fiyat','DECIMAL(10,2)',''), @('HazirlamaSuresiDk','SMALLINT',''), @('AktifMi','BIT','')) }
    [pscustomobject]@{ Id='Musteriler'; X=50; Y=400; Color='#2980B9'; Cols=@(
        @('MusteriID','INT','PK'), @('Ad','NVARCHAR(50)',''), @('Soyad','NVARCHAR(50)',''),
        @('Telefon','VARCHAR(15)','UQ'), @('Email','NVARCHAR(120)',''), @('AktifMi','BIT',''),
        @('SilindiMi','BIT','')) }
    [pscustomobject]@{ Id='Masalar'; X=50; Y=760; Color='#16A085'; Cols=@(
        @('MasaID','INT','PK'), @('MasaNo','VARCHAR(10)','UQ'), @('Kapasite','TINYINT',''),
        @('Bolum','NVARCHAR(40)',''), @('AktifMi','BIT','')) }
    [pscustomobject]@{ Id='Adisyonlar'; X=430; Y=400; Color='#8E44AD'; Cols=@(
        @('AdisyonID','INT','PK'), @('AdisyonNo','VARCHAR(10)','UQ'), @('MusteriID','INT','FK'),
        @('MasaID','INT','FK'), @('AcilisTarihi','DATETIME2(0)',''), @('KapanisTarihi','DATETIME2(0)',''),
        @('Durum','VARCHAR(10)',''), @('IndirimOrani','DECIMAL(5,2)',''), @('Aciklama','NVARCHAR(250)','')) }
    [pscustomobject]@{ Id='Siparisler'; X=850; Y=620; Color='#C0392B'; Cols=@(
        @('SiparisID','INT','PK'), @('AdisyonID','INT','FK'), @('MenuID','INT','FK'), @('GarsonID','INT','FK'),
        @('Adet','SMALLINT',''), @('BirimFiyat','DECIMAL(10,2)',''), @('Durum','VARCHAR(15)',''),
        @('SiparisTarihi','DATETIME2(0)',''), @('Notlar','NVARCHAR(200)','')) }
    [pscustomobject]@{ Id='Garsonlar'; X=1230; Y=560; Color='#D68910'; Cols=@(
        @('GarsonID','INT','PK'), @('AdSoyad','NVARCHAR(60)','UQ'),
        @('AktifMi','BIT',''), @('KayitTarihi','DATETIME2(0)','')) }
    [pscustomobject]@{ Id='Tedarikciler'; X=1230; Y=80; Color='#27AE60'; Cols=@(
        @('TedarikciID','INT','PK'), @('FirmaAdi','NVARCHAR(120)','UQ'), @('YetkiliKisi','NVARCHAR(100)',''),
        @('Telefon','VARCHAR(15)',''), @('Email','NVARCHAR(120)',''), @('AktifMi','BIT','')) }
    [pscustomobject]@{ Id='TedarikciMenuler'; X=1230; Y=360; Color='#1E8449'; Cols=@(
        @('TedarikciID','INT','PK,FK'), @('MenuID','INT','PK,FK'),
        @('TedarikFiyati','DECIMAL(10,2)',''), @('TedarikSuresiGun','TINYINT','')) }
    [pscustomobject]@{ Id='IslemLoglari'; X=1230; Y=720; Color='#7F8C8D'; Cols=@(
        @('LogID','BIGINT','PK'), @('TabloAdi','SYSNAME',''), @('IslemTuru','VARCHAR(10)',''),
        @('KayitID','INT',''), @('LogTarihi','DATETIME2(0)','')) }
)

function Esc([string]$s) { $s.Replace('&','&amp;').Replace('<','&lt;').Replace('>','&gt;') }

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$sb.AppendLine("<svg xmlns=""http://www.w3.org/2000/svg"" width=""$W"" height=""$H"" viewBox=""0 0 $W $H"" font-family=""Segoe UI, Arial, sans-serif"">")
[void]$sb.AppendLine('<defs>')
[void]$sb.AppendLine('  <filter id="shadow" x="-10%" y="-10%" width="130%" height="130%"><feDropShadow dx="0" dy="3" stdDeviation="4" flood-color="#1b2631" flood-opacity="0.18"/></filter>')
[void]$sb.AppendLine('  <marker id="many" markerWidth="16" markerHeight="14" refX="15" refY="7" orient="auto" markerUnits="userSpaceOnUse"><path d="M15,7 L1,1 M15,7 L1,7 M15,7 L1,13" fill="none" stroke="#566573" stroke-width="1.6"/></marker>')
[void]$sb.AppendLine('  <marker id="one" markerWidth="12" markerHeight="12" refX="6" refY="6" orient="auto" markerUnits="userSpaceOnUse"><path d="M6,1 L6,11" fill="none" stroke="#566573" stroke-width="1.8"/></marker>')
[void]$sb.AppendLine('</defs>')
[void]$sb.AppendLine('<rect width="100%" height="100%" fill="#F4F6F7"/>')
[void]$sb.AppendLine('<rect x="0" y="0" width="1600" height="8" fill="#8E44AD"/>')

# Başlık
[void]$sb.AppendLine('<text x="50" y="45" font-size="27" font-weight="700" fill="#1B2631">Restoran Satış Otomasyonu — ER Diyagramı</text>')
[void]$sb.AppendLine('<text x="50" y="68" font-size="13" fill="#5D6D7E">Microsoft SQL Server • RestoranOtomasyon • 10 tablo • 3. Normal Form (3NF) • Kalın çizgi = FK ilişkisi, kesikli = trigger/audit akışı</text>')

# Tablolar
foreach ($t in $tables) {
    $rows = $t.Cols.Count
    $th = $HH + ($rows * $RH) + 8
    $x = $t.X; $y = $t.Y
    [void]$sb.AppendLine("<g transform=""translate($x,$y)"" filter=""url(#shadow)"">")
    [void]$sb.AppendLine("  <rect x=""0"" y=""0"" width=""$TW"" height=""$th"" rx=""7"" fill=""#FFFFFF"" stroke=""#BDC3C7"" stroke-width=""1""/>")
    [void]$sb.AppendLine("  <path d=""M0,7 A7,7 0 0 1 7,0 H$($TW-7) A7,7 0 0 1 $TW,7 V$HH H0 Z"" fill=""$($t.Color)""/>")
    [void]$sb.AppendLine("  <text x=""12"" y=""24"" font-size=""14"" font-weight=""700"" fill=""#FFFFFF"">$(Esc $t.Id)</text>")
    [void]$sb.AppendLine("  <text x=""$($TW-12)"" y=""23"" font-size=""9.5"" fill=""#FFFFFF"" opacity=""0.85"" text-anchor=""end"">TABLO</text>")
    $i = 0
    foreach ($c in $t.Cols) {
        $name = Esc $c[0]; $type = Esc $c[1]; $key = $c[2]
        $ry = $HH + ($i * $RH)
        if ($key -like '*PK*') { [void]$sb.AppendLine("  <rect x=""1"" y=""$ry"" width=""$($TW-2)"" height=""$RH"" fill=""#FEF9E7""/>") }
        elseif ($key -eq 'FK')  { [void]$sb.AppendLine("  <rect x=""1"" y=""$ry"" width=""$($TW-2)"" height=""$RH"" fill=""#EBF5FB""/>") }
        [void]$sb.AppendLine("  <line x1=""1"" y1=""$ry"" x2=""$($TW-1)"" y2=""$ry"" stroke=""#EAECEE"" stroke-width=""1""/>")
        if ($key) {
            $bw = if ($key -eq 'PK,FK') { 40 } elseif ($key -eq 'UQ') { 24 } else { 24 }
            $bc = if ($key -like '*PK*') { '#B7950B' } elseif ($key -eq 'FK') { '#2471A3' } else { '#1E8449' }
            [void]$sb.AppendLine("  <rect x=""8"" y=""$($ry+4)"" width=""$bw"" height=""14"" rx=""3"" fill=""$bc""/>")
            [void]$sb.AppendLine("  <text x=""$(8 + $bw/2)"" y=""$($ry+14.5)"" font-size=""8"" font-weight=""700"" fill=""#FFFFFF"" text-anchor=""middle"">$key</text>")
        }
        $tx = if ($key) { 54 } else { 12 }
        [void]$sb.AppendLine("  <text x=""$tx"" y=""$($ry+14.5)"" font-size=""10.8"" fill=""#1B2631"">$name</text>")
        [void]$sb.AppendLine("  <text x=""$($TW-10)"" y=""$($ry+14.5)"" font-size=""9.2"" font-family=""Consolas, monospace"" fill=""#7F8C8D"" text-anchor=""end"">$type</text>")
        $i++
    }
    [void]$sb.AppendLine("</g>")
}

# İlişkiler (1 : N)
$relations = @(
    @{ D='M330,145 H430'; Label='1 : N'; LX=360; LY=136 },
    @{ D='M710,215 H820 V340 H1215 V400 H1230'; Label='1 : N'; LX=1000; LY=333 },
    @{ D='M1370,250 V360'; Label='1 : N'; LX=1380; LY=310 },
    @{ D='M330,470 H430'; Label='1 : N'; LX=360; LY=461 },
    @{ D='M330,820 H380 V570 H430'; Label='1 : N'; LX=386; LY=700 },
    @{ D='M710,500 H760 V700 H850'; Label='1 : N'; LX=766; LY=620 },
    @{ D='M650,250 V330 H800 V650 H850'; Label='1 : N'; LX=806; LY=560 },
    @{ D='M1230,624 H1150 V800 H1130'; Label='1 : N'; LX=1156; LY=612 }
)
foreach ($r in $relations) {
    [void]$sb.AppendLine("<path d=""$($r.D)"" fill=""none"" stroke=""#566573"" stroke-width=""1.7"" marker-start=""url(#one)"" marker-end=""url(#many)""/>")
    [void]$sb.AppendLine("<rect x=""$($r.LX-14)"" y=""$($r.LY-13)"" width=""42"" height=""17"" rx=""3"" fill=""#F4F6F7"" opacity=""0.95""/>")
    [void]$sb.AppendLine("<text x=""$($r.LX+7)"" y=""$($r.LY)"" font-size=""10"" font-weight=""700"" fill=""#566573"" text-anchor=""middle"">$($r.Label)</text>")
}

# Trigger / audit akışı (kesikli, FK değil)
[void]$sb.AppendLine('<path d="M1130,720 H1180 V760 H1230" fill="none" stroke="#95A5A6" stroke-width="1.6" stroke-dasharray="6 4"/>')
[void]$sb.AppendLine('<rect x="1036" y="880" width="160" height="18" rx="3" fill="#F4F6F7"/>')
[void]$sb.AppendLine('<text x="1116" y="893" font-size="10" fill="#7F8C8D" text-anchor="middle">trigger → audit (FK değil)</text>')

# Açıklama / gösterim kartı
[void]$sb.AppendLine('<g transform="translate(860,80)" filter="url(#shadow)">')
[void]$sb.AppendLine('  <rect x="0" y="0" width="300" height="254" rx="8" fill="#FFFFFF" stroke="#D5DBDB"/>')
[void]$sb.AppendLine('  <text x="16" y="26" font-size="13" font-weight="700" fill="#1B2631">Gösterim</text>')
[void]$sb.AppendLine('  <rect x="16" y="40" width="24" height="15" rx="3" fill="#B7950B"/><text x="28" y="51" font-size="8" font-weight="700" fill="#fff" text-anchor="middle">PK</text>')
[void]$sb.AppendLine('  <text x="48" y="52" font-size="10.5" fill="#34495E">Primary Key (birincil anahtar)</text>')
[void]$sb.AppendLine('  <rect x="16" y="64" width="24" height="15" rx="3" fill="#2471A3"/><text x="28" y="75" font-size="8" font-weight="700" fill="#fff" text-anchor="middle">FK</text>')
[void]$sb.AppendLine('  <text x="48" y="76" font-size="10.5" fill="#34495E">Foreign Key (yabancı anahtar)</text>')
[void]$sb.AppendLine('  <rect x="16" y="88" width="24" height="15" rx="3" fill="#1E8449"/><text x="28" y="99" font-size="8" font-weight="700" fill="#fff" text-anchor="middle">UQ</text>')
[void]$sb.AppendLine('  <text x="48" y="100" font-size="10.5" fill="#34495E">UNIQUE (tekrarlanamaz alan)</text>')
[void]$sb.AppendLine('  <line x1="16" y1="118" x2="74" y2="118" stroke="#566573" stroke-width="1.7" marker-start="url(#one)" marker-end="url(#many)"/>')
[void]$sb.AppendLine('  <text x="88" y="122" font-size="10.5" fill="#34495E">1 : N ilişki (bir–çok)</text>')
[void]$sb.AppendLine('  <line x1="16" y1="138" x2="74" y2="138" stroke="#95A5A6" stroke-width="1.6" stroke-dasharray="6 4"/>')
[void]$sb.AppendLine('  <text x="88" y="142" font-size="10.5" fill="#34495E">Trigger / audit veri akışı</text>')
[void]$sb.AppendLine('  <line x1="16" y1="158" x2="284" y2="158" stroke="#EAECEE"/>')
[void]$sb.AppendLine('  <text x="16" y="178" font-size="10" fill="#5D6D7E">• Adisyon toplamı saklanmaz, hesaplanır (3N).</text>')
[void]$sb.AppendLine('  <text x="16" y="194" font-size="10" fill="#5D6D7E">• Siparisler.BirimFiyat = satış anı fiyat kopyası.</text>')
[void]$sb.AppendLine('  <text x="16" y="210" font-size="10" fill="#5D6D7E">• Musteriler silme = INSTEAD OF DELETE (soft).</text>')
[void]$sb.AppendLine('  <text x="16" y="226" font-size="10" fill="#5D6D7E">• Trigger logları IslemLoglari''ne yazılır.</text>')
[void]$sb.AppendLine('  <text x="16" y="242" font-size="10" fill="#5D6D7E">• Siparisler.GarsonID = siparişi alan garson.</text>')
[void]$sb.AppendLine('</g>')

# Alt bilgi
[void]$sb.AppendLine('<line x1="50" y1="1030" x2="1550" y2="1030" stroke="#D5DBDB"/>')
[void]$sb.AppendLine('<text x="50" y="1055" font-size="11" fill="#7F8C8D">10 Tablo • 16 arama index''i • 10 trigger (9 AFTER + 1 INSTEAD OF) • 13 view • 42 stored procedure</text>')
[void]$sb.AppendLine('<text x="1550" y="1055" font-size="11" fill="#7F8C8D" text-anchor="end">RestoranOtomasyon • SQL Server 2025</text>')
[void]$sb.AppendLine('</svg>')

[System.IO.File]::WriteAllText($outPath, $sb.ToString(), (New-Object System.Text.UTF8Encoding $false))
Write-Host "✔ ER_Diyagram.svg üretildi: $outPath"
