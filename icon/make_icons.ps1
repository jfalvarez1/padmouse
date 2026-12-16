# Draws the switch2mouse icons. Run it again after changing the design:
#   powershell -NoProfile -ExecutionPolicy Bypass -File icon\make_icons.ps1
# It writes, next to this script:
#   switch2mouse.ico     the program's icon (exe and desktop shortcut): a mouse pointer over a thumbstick cap
#   tray-mouse.ico       tray, mouse mode: green cap with the pointer
#   tray-controller.ico  tray, controller mode: blue cap without the pointer (the mouse is off)
#   tray-off.ico         tray, controller not connected: grey ring
#   preview.png          all of them, at real size and enlarged, on a light and a dark taskbar
# The colours match the on-screen label: green = mouse mode, blue = controller mode, grey = not connected.
# The design is an original shape, not a picture of any real product.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$Green = [Drawing.Color]::FromArgb(255, 80, 200, 120)
$Blue = [Drawing.Color]::FromArgb(255, 90, 150, 255)
$Grey = [Drawing.Color]::FromArgb(255, 140, 140, 140)
$Ink = [Drawing.Color]::FromArgb(255, 17, 21, 26)

# Lightens (f > 0) or darkens (f < 0) a colour by the fraction f.
function Get-Shade([Drawing.Color]$c, [double]$f) {
    $t = 255.0
    if ($f -lt 0) { $t = 0.0; $f = -$f }
    [Drawing.Color]::FromArgb($c.A, [int]($c.R + ($t - $c.R) * $f), [int]($c.G + ($t - $c.G) * $f),
        [int]($c.B + ($t - $c.B) * $f))
}

# Everything is designed on a 32 x 32 grid; $u is the size of one grid unit in pixels.
function Get-Box([double]$cx, [double]$cy, [double]$r, [double]$u) {
    [Drawing.RectangleF]::new([float](($cx - $r) * $u), [float](($cy - $r) * $u), [float](2 * $r * $u), [float](2 * $r * $u))
}

function New-RoundRect([double]$x, [double]$y, [double]$w, [double]$h, [double]$r, [double]$u) {
    $p = [Drawing.Drawing2D.GraphicsPath]::new()
    $x *= $u; $y *= $u; $w *= $u; $h *= $u; $d = 2 * $r * $u
    $p.AddArc([float]$x, [float]$y, [float]$d, [float]$d, [float]180, [float]90)
    $p.AddArc([float]($x + $w - $d), [float]$y, [float]$d, [float]$d, [float]270, [float]90)
    $p.AddArc([float]($x + $w - $d), [float]($y + $h - $d), [float]$d, [float]$d, [float]0, [float]90)
    $p.AddArc([float]$x, [float]($y + $h - $d), [float]$d, [float]$d, [float]90, [float]90)
    $p.CloseFigure()
    $p
}

# Classic mouse pointer with its tip at (x, y) and height h, in grid units.
function New-Arrow([double]$x, [double]$y, [double]$h, [double]$u) {
    $shape = 0, 0, 0, 0.80, 0.19, 0.63, 0.30, 0.92, 0.43, 0.86, 0.32, 0.58, 0.56, 0.58
    $pts = New-Object 'Drawing.PointF[]' 7
    for ($i = 0; $i -lt 7; $i++) {
        $pts[$i] = [Drawing.PointF]::new([float](($x + $shape[2 * $i] * $h) * $u), [float](($y + $shape[2 * $i + 1] * $h) * $u))
    }
    $p = [Drawing.Drawing2D.GraphicsPath]::new()
    $p.AddPolygon($pts)
    $p
}

# Thumbstick cap: a lit disc with a concave top and a dark edge that shows on light and dark taskbars.
function Add-Cap($g, [double]$cx, [double]$cy, [double]$r, [Drawing.Color]$c, [double]$u, [int]$size) {
    $box = Get-Box $cx $cy $r $u
    $br = [Drawing.Drawing2D.LinearGradientBrush]::new($box, (Get-Shade $c 0.30), (Get-Shade $c -0.25), [float]45)
    $g.FillEllipse($br, $box); $br.Dispose()
    if ($size -ge 24) {
        $inner = Get-Box $cx $cy ($r * 0.62) $u
        $br = [Drawing.Drawing2D.LinearGradientBrush]::new($inner, (Get-Shade $c -0.22), (Get-Shade $c 0.18), [float]45)
        $g.FillEllipse($br, $inner); $br.Dispose()
    }
    $pen = [Drawing.Pen]::new((Get-Shade $c -0.50), [float][Math]::Max(1.0, 0.9 * $u))
    $g.DrawEllipse($pen, $box); $pen.Dispose()
}

function Add-Arrow($g, [double]$x, [double]$y, [double]$h, [double]$u, [int]$size) {
    if ($size -ge 32) {
        $shadow = New-Arrow ($x + 0.7) ($y + 1.1) $h $u
        $br = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(80, 0, 0, 0))
        $g.FillPath($br, $shadow); $br.Dispose(); $shadow.Dispose()
    }
    $p = New-Arrow $x $y $h $u
    $g.FillPath([Drawing.Brushes]::White, $p)
    $pen = [Drawing.Pen]::new($Ink, [float][Math]::Max(1.0, 1.3 * $u))
    $pen.LineJoin = [Drawing.Drawing2D.LineJoin]::Round
    $g.DrawPath($pen, $p); $pen.Dispose(); $p.Dispose()
}

function New-Icon([int]$size, [string]$kind) {
    $b = [Drawing.Bitmap]::new($size, $size, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($b)
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.CompositingQuality = [Drawing.Drawing2D.CompositingQuality]::HighQuality
    $g.Clear([Drawing.Color]::Transparent)
    $u = $size / 32.0
    switch ($kind) {
        'app' {
            $bg = New-RoundRect 1 1 30 30 7 $u
            $br = [Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.RectangleF]::new(0, 0, $size, $size),
                [Drawing.Color]::FromArgb(255, 48, 56, 68), [Drawing.Color]::FromArgb(255, 19, 23, 29), [float]90)
            $g.FillPath($br, $bg); $br.Dispose()
            $pen = [Drawing.Pen]::new([Drawing.Color]::FromArgb(255, 74, 84, 98), [float][Math]::Max(1.0, 0.6 * $u))
            $g.DrawPath($pen, $bg); $pen.Dispose(); $bg.Dispose()
            Add-Cap $g 18.5 18.5 10.5 $Green $u $size
            Add-Arrow $g 8 6 19.5 $u $size
        }
        'mouse' {
            Add-Cap $g 19 19 12.5 $Green $u $size
            Add-Arrow $g 2.5 1.5 24 $u $size
        }
        'controller' {
            Add-Cap $g 16 16 13 $Blue $u $size
        }
        'off' {
            $pen = [Drawing.Pen]::new($Grey, [float][Math]::Max(1.5, 3.4 * $u))
            $g.DrawEllipse($pen, (Get-Box 16 16 11.5 $u)); $pen.Dispose()
        }
    }
    $g.Dispose()
    $b
}

function Get-Png([Drawing.Bitmap]$b) {
    $ms = [IO.MemoryStream]::new()
    $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png)
    , $ms.ToArray()
}

# Every size is stored as a PNG inside the .ico (Windows Vista and later read these), which keeps the
# exe small.
function Write-Ico([string]$path, [string]$kind, [int[]]$sizes) {
    $imgs = foreach ($s in $sizes) { New-Icon $s $kind }
    $blobs = [Collections.Generic.List[byte[]]]::new()
    foreach ($i in $imgs) { $blobs.Add((Get-Png $i)) }
    $ms = [IO.MemoryStream]::new(); $bw = [IO.BinaryWriter]::new($ms)
    $bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    for ($k = 0; $k -lt $sizes.Count; $k++) {
        $d = if ($sizes[$k] -ge 256) { 0 } else { $sizes[$k] }
        $bw.Write([byte]$d); $bw.Write([byte]$d); $bw.Write([byte]0); $bw.Write([byte]0)
        $bw.Write([UInt16]1); $bw.Write([UInt16]32); $bw.Write([UInt32]$blobs[$k].Length); $bw.Write([UInt32]$offset)
        $offset += $blobs[$k].Length
    }
    foreach ($bl in $blobs) { $bw.Write($bl) }
    $bw.Flush()
    [IO.File]::WriteAllBytes($path, $ms.ToArray())
    foreach ($i in $imgs) { $i.Dispose() }
}

$appSizes = 16, 20, 24, 32, 40, 48, 64, 96, 128, 256
$traySizes = 16, 20, 24, 32, 40, 48, 64
Write-Ico (Join-Path $PSScriptRoot 'switch2mouse.ico') 'app' $appSizes
Write-Ico (Join-Path $PSScriptRoot 'tray-mouse.ico') 'mouse' $traySizes
Write-Ico (Join-Path $PSScriptRoot 'tray-controller.ico') 'controller' $traySizes
Write-Ico (Join-Path $PSScriptRoot 'tray-off.ico') 'off' $traySizes

# Preview: the program icon, then each tray icon enlarged from 16 px and at 16, 24 and 32 px,
# on a light and a dark taskbar.
$W = 660; $H = 520
$prev = [Drawing.Bitmap]::new($W, $H, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [Drawing.Graphics]::FromImage($prev)
$g.Clear([Drawing.Color]::White)
$g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$title = [Drawing.Font]::new('Segoe UI', 20, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
$small = [Drawing.Font]::new('Segoe UI', 13, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
$app = New-Icon 128 'app'
$g.DrawImage($app, 24, 20, 128, 128); $app.Dispose()
$g.DrawString('switch2mouse', $title, [Drawing.Brushes]::Black, 172, 52)
$g.DrawString('Program icon (exe and desktop shortcut)', $small, [Drawing.Brushes]::DimGray, 174, 86)
$modes = @(@('mouse', 'Mouse mode'), @('controller', 'Controller mode'), @('off', 'Not connected'))
$strips = @(@(170, [Drawing.Color]::FromArgb(255, 243, 243, 243), [Drawing.Brushes]::Black, 'Light taskbar'),
    @(345, [Drawing.Color]::FromArgb(255, 32, 32, 32), [Drawing.Brushes]::White, 'Dark taskbar'))
foreach ($st in $strips) {
    $y0 = $st[0]
    $bg = [Drawing.SolidBrush]::new($st[1]); $g.FillRectangle($bg, 0, $y0, $W, 160); $bg.Dispose()
    $g.DrawString($st[3], $small, $st[2], 24, $y0 + 8)
    for ($c = 0; $c -lt 3; $c++) {
        $x = 24 + $c * 210
        $i16 = New-Icon 16 $modes[$c][0]
        $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
        $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
        $g.DrawImage($i16, [Drawing.Rectangle]::new($x, $y0 + 36, 64, 64))
        $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Default
        $g.DrawImageUnscaled($i16, $x + 80, $y0 + 60); $i16.Dispose()
        $i24 = New-Icon 24 $modes[$c][0]; $g.DrawImageUnscaled($i24, $x + 104, $y0 + 56); $i24.Dispose()
        $i32 = New-Icon 32 $modes[$c][0]; $g.DrawImageUnscaled($i32, $x + 136, $y0 + 52); $i32.Dispose()
        $g.DrawString($modes[$c][1], $small, $st[2], $x, $y0 + 112)
    }
}
$g.Dispose()
$prev.Save((Join-Path $PSScriptRoot 'preview.png'), [Drawing.Imaging.ImageFormat]::Png)
$prev.Dispose()
Write-Host 'Wrote switch2mouse.ico, tray-mouse.ico, tray-controller.ico, tray-off.ico and preview.png'
