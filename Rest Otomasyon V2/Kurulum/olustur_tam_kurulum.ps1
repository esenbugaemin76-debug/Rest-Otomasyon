# =====================================================================================
#  Restoran Satış Otomasyonu — Tek dosya kurulum üretici
#  Kullanım: powershell -ExecutionPolicy Bypass -File .\Kurulum\olustur_tam_kurulum.ps1
#  Çıktı   : Kurulum/99_Tam_Kurulum.sql
# =====================================================================================
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$out  = Join-Path $PSScriptRoot '99_Tam_Kurulum.sql'

$files = @(
    'Kurulum/00_Veritabani_Olustur.sql'
    'Table/01_Tablolar.sql'
    'Table/02_Indexler.sql'
    'Table/03_Triggerlar.sql'
) + (Get-ChildItem (Join-Path $root 'View') -Filter '*.sql' | Sort-Object Name | ForEach-Object { "View/$($_.Name)" }) + @(
    'Stored Procedure/01_Musteriler.sql'
    'Stored Procedure/02_Kategoriler.sql'
    'Stored Procedure/03_Menuler.sql'
    'Stored Procedure/04_Tedarikciler.sql'
    'Stored Procedure/05_Masalar.sql'
    'Stored Procedure/06_Adisyonlar.sql'
    'Stored Procedure/07_Siparisler.sql'
    'Stored Procedure/08_TedarikciMenuler.sql'
    'Stored Procedure/09_IslemLoglari.sql'
    'Stored Procedure/10_Garsonlar.sql'
    'Stored Procedure/11_MasaHaritasi.sql'
    'Kurulum/04_Ornek_Veriler.sql'
)

$viewCount = (Get-ChildItem (Join-Path $root 'View') -Filter '*.sql').Count
$spCount   = (Get-ChildItem (Join-Path $root 'Stored Procedure') -Filter '*.sql' |
              ForEach-Object { (Select-String -Path $_.FullName -Pattern 'CREATE OR ALTER PROCEDURE').Count } |
              Measure-Object -Sum).Sum

$enc = New-Object System.Text.UTF8Encoding $false
$sb  = New-Object System.Text.StringBuilder

[void]$sb.AppendLine('/**************************************************************************************')
[void]$sb.AppendLine('  PROJE      : Restoran Satış Otomasyonu')
[void]$sb.AppendLine('  DOSYA      : Kurulum/99_Tam_Kurulum.sql  (TEK DOSYADA TAM KURULUM)')
[void]$sb.AppendLine("  İÇERİK     : Veritabanı + 10 tablo + 16 index + 10 trigger + $viewCount view +")
[void]$sb.AppendLine("               $spCount stored procedure + örnek veriler")
[void]$sb.AppendLine('  KULLANIM   : SSMS''te açıp F5 ile çalıştırın.')
[void]$sb.AppendLine('               sqlcmd -S "(localdb)\MSSQLLocalDB" -E -f 65001 -b -I -i "99_Tam_Kurulum.sql"')
[void]$sb.AppendLine('  UYARI      : Table/01_Tablolar.sql mevcut tabloları silip yeniden oluşturur.')
[void]$sb.AppendLine('               Bu dosya TEMİZ KURULUM içindir; mevcut veriler kaybolur.')
[void]$sb.AppendLine('  ÜRETİM     : Bu dosya, kaynak dosyaların sırayla birleştirilmesiyle üretilmiştir.')
[void]$sb.AppendLine('               Kaynak dosyalarda değişiklik yaparsanız bu dosyayı yeniden üretin:')
[void]$sb.AppendLine('               powershell -ExecutionPolicy Bypass -File .\Kurulum\olustur_tam_kurulum.ps1')
[void]$sb.AppendLine('**************************************************************************************/')
[void]$sb.AppendLine()

$missing = @()
foreach ($rel in $files) {
    $path = Join-Path $root $rel
    if (-not (Test-Path -LiteralPath $path)) { $missing += $rel; continue }
    $text = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8).TrimEnd()
    [void]$sb.AppendLine('/* ==================================================================================')
    [void]$sb.AppendLine("   KAYNAK: $rel")
    [void]$sb.AppendLine('   ================================================================================== */')
    [void]$sb.AppendLine($text)
    [void]$sb.AppendLine()
}

if ($missing.Count -gt 0) {
    Write-Host "EKSİK DOSYALAR:" -ForegroundColor Red
    $missing | ForEach-Object { Write-Host "  - $_" }
    throw "Kurulum üretilemedi: $($missing.Count) kaynak dosya bulunamadı."
}

[System.IO.File]::WriteAllText($out, $sb.ToString(), $enc)
$size = (Get-Item $out).Length
Write-Host "✔ 99_Tam_Kurulum.sql üretildi: $out"
Write-Host "  Kaynak dosya : $($files.Count)"
Write-Host "  View         : $viewCount"
Write-Host "  Stored Proc  : $spCount"
Write-Host "  Boyut        : $size byte"
