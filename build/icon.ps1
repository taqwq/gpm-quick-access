# アイコンを描いて build\icon.ico に書き出す。伏せ字の入力欄（点3つとカーソル）を、画素の境目に合わせて描く
param([string]$Out = "$PSScriptRoot\icon.ico", [string]$Preview)
Add-Type -AssemblyName System.Drawing
$red = [Drawing.Color]::FromArgb(200, 64, 42)
function New-Image([int]$s) {
    $b = New-Object Drawing.Bitmap $s, $s
    $g = [Drawing.Graphics]::FromImage($b)
    $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'Half'
    $h = [int][Math]::Round($s * 0.69); if (($s - $h) % 2) { $h++ }
    $top = ($s - $h) / 2
    $g.FillRectangle((New-Object Drawing.SolidBrush $red), 0, $top, $s, $h)
    $white = [Drawing.Brushes]::White
    $d = [Math]::Max(2, [int][Math]::Round($s * 0.155)); $gap = [Math]::Max(1, [int][Math]::Round($s * 0.07))
    $bar = [Math]::Max(1, [int][Math]::Round($s * 0.075)); $barH = [int][Math]::Round($h * 0.64); if (($h - $barH) % 2) { $barH++ }
    $x = [int][Math]::Floor(($s - ($d * 3 + $gap * 2 + $gap + $bar)) / 2)
    $y = $top + [Math]::Floor(($h - $d) / 2)
    foreach ($i in 0..2) {
        if ($s -lt 24) { $g.FillRectangle($white, $x, $y, $d, $d) } else { $g.FillEllipse($white, $x, $y, $d, $d) }
        $x += $d + $gap
    }
    $g.FillRectangle($white, $x, $top + ($h - $barH) / 2, $bar, $barH)
    $g.Dispose(); $b
}
$sizes = 16, 20, 24, 32, 40, 48, 64, 128, 256
$pngs = foreach ($s in $sizes) { $m = New-Object IO.MemoryStream; (New-Image $s).Save($m, [Drawing.Imaging.ImageFormat]::Png); , $m.ToArray() }
$f = New-Object IO.MemoryStream; $w = New-Object IO.BinaryWriter $f
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$sizes.Count)
$at = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $w.Write([byte]($sizes[$i] % 256)); $w.Write([byte]($sizes[$i] % 256)); $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]32)
    $w.Write([uint32]$pngs[$i].Length); $w.Write([uint32]$at); $at += $pngs[$i].Length
}
foreach ($p in $pngs) { $w.Write($p) }
[IO.File]::WriteAllBytes($Out, $f.ToArray())
if ($Preview) {
    $b = New-Object Drawing.Bitmap 900, 330; $g = [Drawing.Graphics]::FromImage($b); $g.Clear([Drawing.Color]::FromArgb(243, 243, 243))
    $g.FillRectangle((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(32, 32, 32))), 450, 0, 450, 330); $g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
    foreach ($o in 0, 450) { $x = 15 + $o; foreach ($s in 16, 24, 32, 48) { $g.DrawImage((New-Image $s), $x, 15, $s, $s); $x += $s + 12 }; $g.DrawImage((New-Image 16), 15 + $o, 90, 192, 192); $g.DrawImage((New-Image 128), 260 + $o, 120, 128, 128) }
    $b.Save($Preview)
}
