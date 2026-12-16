# Draws the switch2mouse icons. Run it again after changing the design:
#   powershell -NoProfile -ExecutionPolicy Bypass -File icon\make_icons.ps1
# It writes, next to this script:
#   switch2mouse.ico     the program's icon (exe and desktop shortcut): the mouse-mode controller
#   tray-mouse.ico       tray, mouse mode: green controller with a big mouse pointer in front of it
#   tray-controller.ico  tray, controller mode: blue controller, no pointer (the mouse is off)
#   tray-off.ico         tray, controller not connected: grey outline of the controller
#   preview.png          all of them, at real size and enlarged, on a light and a dark taskbar
# The colours match the on-screen label: green = mouse mode, blue = controller mode, grey = not connected.
# The controller is a generic gamepad shape, not a picture of any real product.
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

# Everything is designed on a 32 x 32 grid; $u is the size of one grid unit in pixels. Edges that
# should be sharp at 16 px sit on even grid lines (one pixel = two units there).
function Get-Box([double]$cx, [double]$cy, [double]$r, [double]$u) {
    [Drawing.RectangleF]::new([float](($cx - $r) * $u), [float](($cy - $r) * $u), [float](2 * $r * $u), [float](2 * $r * $u))
}

# Outline of the gamepad: its right half as a chain of Bezier curves (start point, then two control
# points and an end point per curve), clockwise from the top centre. The left half is its mirror image.
$PadRight = @(
    16, 6,
    18, 6, 20, 6, 22, 6,                    # top edge
    26.5, 6, 28.6, 7.4, 29.4, 10.5,         # shoulder
    30.4, 14.5, 31.3, 19.5, 30.7, 22.6,     # outer side of the grip
    30.1, 25.6, 26.6, 26.4, 24.7, 24,       # bottom of the grip
    23.4, 22.3, 22.4, 19.6, 20.2, 19.6,     # inner side of the grip
    18.7, 19.6, 17.5, 19.6, 16, 19.6        # bottom edge between the grips
)

function New-PadPath([double]$u) {
    $n = $PadRight.Count / 2
    $pts = New-Object 'Drawing.PointF[]' (2 * $n - 1)
    for ($i = 0; $i -lt $n; $i++) {
        $pts[$i] = [Drawing.PointF]::new([float]($PadRight[2 * $i] * $u), [float]($PadRight[2 * $i + 1] * $u))
    }
    for ($i = 1; $i -lt $n; $i++) {
        $j = $n - 1 - $i
        $pts[$n - 1 + $i] = [Drawing.PointF]::new([float]((32 - $PadRight[2 * $j]) * $u), [float]($PadRight[2 * $j + 1] * $u))
    }
    $p = [Drawing.Drawing2D.GraphicsPath]::new()
    $p.AddBeziers($pts)
    $p.CloseFigure()
    $p
}

# D-pad on the left, face buttons on the right, and thumbsticks between them at larger sizes.
function Add-PadParts($g, [Drawing.Color]$c, [double]$u, [int]$size, [bool]$sticks) {
    $br = [Drawing.SolidBrush]::new($c)
    if ($size -lt 32) { $t = 2.0; $l = 3.0 } else { $t = 2.5; $l = 3.5 }   # one-pixel arms at 16 px
    $g.FillRectangle($br, [float]((9 - $t / 2) * $u), [float]((13 - $l) * $u), [float]($t * $u), [float](2 * $l * $u))
    $g.FillRectangle($br, [float]((9 - $l) * $u), [float]((13 - $t / 2) * $u), [float](2 * $l * $u), [float]($t * $u))
    if ($size -lt 24) {
        $g.FillEllipse($br, (Get-Box 21 15 1.25 $u)); $g.FillEllipse($br, (Get-Box 25 11 1.25 $u))
    } else {
        foreach ($d in @(@(0, -2.8), @(2.8, 0), @(0, 2.8), @(-2.8, 0))) {
            $g.FillEllipse($br, (Get-Box (23 + $d[0]) (13 + $d[1]) 1.35 $u))
        }
    }
    if ($sticks) { foreach ($x in 12.8, 19.2) { $g.FillEllipse($br, (Get-Box $x 16.6 1.8 $u)) } }
    $br.Dispose()
}

# The gamepad in colour $c: filled with a dark edge (shows on light and dark taskbars), or as a hollow outline.
function Add-Pad($g, [Drawing.Color]$c, [double]$u, [int]$size, [bool]$filled) {
    $p = New-PadPath $u
    if ($filled) {
        $br = [Drawing.Drawing2D.LinearGradientBrush]::new([Drawing.RectangleF]::new(0, [float](4 * $u), [float](32 * $u), [float](24 * $u)),
            (Get-Shade $c 0.28), (Get-Shade $c -0.20), [float]90)
        $g.FillPath($br, $p); $br.Dispose()
        $pen = [Drawing.Pen]::new((Get-Shade $c -0.55), [float][Math]::Max(1.0, 1.0 * $u))
        $pen.LineJoin = [Drawing.Drawing2D.LineJoin]::Round
        $g.DrawPath($pen, $p); $pen.Dispose()
        Add-PadParts $g (Get-Shade $c -0.62) $u $size ($size -ge 40)
    } else {
        $pen = [Drawing.Pen]::new($c, [float][Math]::Max(1.0, 1.8 * $u))
        $pen.LineJoin = [Drawing.Drawing2D.LineJoin]::Round
        $g.DrawPath($pen, $p); $pen.Dispose()
        Add-PadParts $g $c $u $size $false
    }
    $p.Dispose()
}

# Mouse pointer with its tip at (x, y) and height h, in grid units. Wider and with a thicker tail than
# the usual pointer, so it still reads at 16 px.
function New-Arrow([double]$x, [double]$y, [double]$h, [double]$u) {
    $shape = 0, 0, 0, 0.76, 0.20, 0.60, 0.33, 0.90, 0.49, 0.83, 0.37, 0.55, 0.63, 0.55
    $pts = New-Object 'Drawing.PointF[]' 7
    for ($i = 0; $i -lt 7; $i++) {
        $pts[$i] = [Drawing.PointF]::new([float](($x + $shape[2 * $i] * $h) * $u), [float](($y + $shape[2 * $i + 1] * $h) * $u))
    }
    $p = [Drawing.Drawing2D.GraphicsPath]::new()
    $p.AddPolygon($pts)
    $p
}

function Add-Arrow($g, [double]$x, [double]$y, [double]$h, [double]$u, [int]$size) {
    if ($size -ge 32) {
        $shadow = New-Arrow ($x + 0.6) ($y + 0.9) $h $u
        $br = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(90, 0, 0, 0))
        $g.FillPath($br, $shadow); $br.Dispose(); $shadow.Dispose()
    }
    $p = New-Arrow $x $y $h $u
    if ($size -lt 24) {
        # Below 24 px, smoothing turns the pointer's one-pixel outline grey; drawn without it, it stays a
        # sharp black edge round a white pointer, like the real one.
        $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::None
        $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::None
    }
    $g.FillPath([Drawing.Brushes]::White, $p)
    $pen = [Drawing.Pen]::new($Ink, [float][Math]::Max(1.0, 1.2 * $u))
    $pen.LineJoin = if ($size -lt 24) { [Drawing.Drawing2D.LineJoin]::Miter } else { [Drawing.Drawing2D.LineJoin]::Round }
    $g.DrawPath($pen, $p); $pen.Dispose(); $p.Dispose()
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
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
        'mouse' {
            # The same pad as controller mode with a big pointer in front of its right half: the pointer
            # is what tells mouse mode apart at 16 px, the colour only confirms it. The d-pad stays clear.
            Add-Pad $g $Green $u $size $true
            Add-Arrow $g 14 8 23 $u $size
        }
        'controller' { Add-Pad $g $Blue $u $size $true }
        'off' { Add-Pad $g $Grey $u $size $false }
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
Write-Ico (Join-Path $PSScriptRoot 'switch2mouse.ico') 'mouse' $appSizes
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
$app = New-Icon 128 'mouse'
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
