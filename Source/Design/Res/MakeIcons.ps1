<#
.SYNOPSIS
  Draws the palette icons of the CWSHelp components and the application icon of the help editor, and
  writes CWS.Help.Palette.dcr and Tools\HelpEditor\CWSHelpEditor.ico.

.DESCRIPTION
  Every size has its own drawing on the pixel grid (16, 24, 32 and 128 pixels). The result is
    Icons\<Name>16.bmp, <Name>24.bmp, <Name>32.bmp   32 bits with alpha (not premultiplied)
    Icons\<Name>128.png
    Icons\Splash24.bmp   24 bits, transparent colour in the corner: the logo of the packages on the splash
                         screen of the IDE and in Help > About, resource CWSHELP_SPLASH
    CWS.Help.Palette.rc and CWS.Help.Palette.dcr     resource names as in the packages of Delphi:
      TCLASS16, TCLASS (24), TCLASS32 = BITMAP, TCLASS128_PNG = RCDATA
  The script writes the .dcr itself, because brcc32 does not accept bitmaps with 32 bits. The .rc has the
  same content, for the resource compiler of the Windows SDK (rc /fo CWS.Help.Palette.dcr CWS.Help.Palette.rc).

  The icon of the help editor (Tools\HelpEditor\CWSHelpEditor.ico) has 16, 20, 24, 32, 40, 48, 64 and
  256 pixels, all bitmaps with 32 bits and an AND mask (brcc32 does not accept a PNG image). 16 to 32 pixels
  have their own drawings, the bigger ones are one drawing scaled.

  The units CWS.Help.Vcl.Reg and CWS.Help.Fmx.Reg link the same .dcr. Keep it so: the class
  names are equal, and with both packages installed the IDE shows the icons of one of them for both.

  Run it after a change of a drawing: powershell -ExecutionPolicy Bypass -File MakeIcons.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# colours of the CWStudio component icons
$Border = '#808080'; $Paper = '#FFFFFF'; $Pane = '#E6E6E6'; $Text = '#404040'; $Dim = '#A6A6A6'
$Accent = '#0078D4'; $Cover = '#005A9E'

function Get-Brush([string]$color) { New-Object Drawing.SolidBrush ([Drawing.ColorTranslator]::FromHtml($color)) }
function Get-Pen([string]$color, [single]$width) {
    $pen = New-Object Drawing.Pen ([Drawing.ColorTranslator]::FromHtml($color)), $width
    $pen.LineJoin = 'Round'; $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
    $pen
}

# Rectangle, with a radius a rounded one. Integer coordinates are pixel edges.
function Add-Box([single]$x, [single]$y, [single]$w, [single]$h, [string]$color, [single]$r = 0) {
    $brush = Get-Brush $color
    if ($r -le 0) { $script:G.FillRectangle($brush, $x, $y, $w, $h); return }
    $p = New-Object Drawing.Drawing2D.GraphicsPath
    $d = 2 * $r
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    $script:G.FillPath($brush, $p)
}
function Add-Polygon([string]$color, [single[]]$xy) {
    $points = for ($i = 0; $i -lt $xy.Count; $i += 2) { New-Object Drawing.PointF $xy[$i], $xy[$i + 1] }
    $script:G.FillPolygon((Get-Brush $color), [Drawing.PointF[]]$points)
}
# Question mark: hook of the radius $r around ($cx, $cy), stem and dot
function Add-Question([single]$cx, [single]$cy, [single]$r, [single]$width, [single]$stem, [single]$dotY, [single]$dot) {
    $p = New-Object Drawing.Drawing2D.GraphicsPath
    $p.AddArc($cx - $r, $cy - $r, 2 * $r, 2 * $r, 180, 235)
    $p.AddLine($cx, ($cy + $r + $stem * 0.35), $cx, ($cy + $r + $stem))
    $script:G.DrawPath((Get-Pen $Paper $width), $p)
    $script:G.FillEllipse((Get-Brush $Paper), $cx - $dot / 2, $dotY, $dot, $dot)
}

# page with a folded corner: border of the width $b, fold of the size $f
function Add-Page([single]$x, [single]$y, [single]$w, [single]$h, [single]$b, [single]$f) {
    $r = $x + $w; $o = $y + $h
    Add-Polygon $Border @($x, $y, ($r - $f), $y, $r, ($y + $f), $r, $o, $x, $o)
    $c = $b * 0.41   # keeps the width of the border along the diagonal
    Add-Polygon $Paper @(($x + $b), ($y + $b), ($r - $f - $c), ($y + $b), ($r - $b), ($y + $f + $c), ($r - $b), ($o - $b), ($x + $b), ($o - $b))
    Add-Polygon $Border @(($r - $f - $b), $y, ($r - $f), $y, $r, ($y + $f), $r, ($y + $f + $b), ($r - $f - $b), ($y + $f + $b))
}

# ---------------------------------------------------------------- the drawings
$Drawings = [ordered]@{
    # one page of help: heading and text
    Viewer = @{
        16  = { Add-Page 2 0 12 16 1 4
                Add-Box 4 4 4 2 $Accent; Add-Box 4 8 8 1 $Text; Add-Box 4 10 8 1 $Text; Add-Box 4 12 5 1 $Text }
        24  = { Add-Page 3 1 18 22 1 6
                Add-Box 6 5 7 3 $Accent; Add-Box 6 11 12 1 $Text; Add-Box 6 14 12 1 $Text
                Add-Box 6 17 12 1 $Text; Add-Box 6 20 8 1 $Text }
        32  = { Add-Page 4 1 24 30 2 8
                Add-Box 8 7 9 4 $Accent; Add-Box 8 14 16 2 $Text; Add-Box 8 18 16 2 $Text
                Add-Box 8 22 16 2 $Text; Add-Box 8 26 10 2 $Text }
        128 = { Add-Page 18 6 92 116 5 30
                Add-Box 34 28 36 14 $Accent 3; Add-Box 34 56 60 6 $Text 3; Add-Box 34 69 60 6 $Text 3
                Add-Box 34 82 60 6 $Text 3; Add-Box 34 95 38 6 $Text 3 }
    }
    # window: contents tree with the current topic on the left, page on the right
    Container = @{
        16  = { Add-Box 0 1 16 14 $Border 1.5; Add-Box 1 4 5 10 $Pane; Add-Box 7 4 8 10 $Paper
                Add-Box 2 5 3 1 $Text; Add-Box 2 7 3 2 $Accent; Add-Box 2 10 3 1 $Text; Add-Box 2 12 3 1 $Text
                Add-Box 8 6 6 1 $Text; Add-Box 8 8 6 1 $Dim; Add-Box 8 10 6 1 $Dim; Add-Box 8 12 4 1 $Dim }
        24  = { Add-Box 0 2 24 20 $Border 2; Add-Box 1 6 8 15 $Pane; Add-Box 10 6 13 15 $Paper
                Add-Box 2 3 2 2 $Paper; Add-Box 5 3 2 2 $Paper
                Add-Box 2 8 5 1 $Text; Add-Box 3 10 6 3 $Accent; Add-Box 4 15 4 1 $Text; Add-Box 2 18 5 1 $Text
                Add-Box 12 8 6 2 $Text; Add-Box 12 12 9 1 $Dim; Add-Box 12 14 9 1 $Dim; Add-Box 12 16 9 1 $Dim; Add-Box 12 18 6 1 $Dim }
        32  = { Add-Box 0 3 32 26 $Border 2.5; Add-Box 1 8 11 20 $Pane; Add-Box 13 8 18 20 $Paper
                Add-Box 3 4 3 3 $Paper 1; Add-Box 7 4 3 3 $Paper 1
                Add-Box 3 10 6 2 $Text; Add-Box 4 14 8 4 $Accent; Add-Box 5 20 5 2 $Text; Add-Box 3 24 6 2 $Text
                Add-Box 16 11 8 3 $Text; Add-Box 16 17 12 1 $Dim; Add-Box 16 19 12 1 $Dim; Add-Box 16 21 12 1 $Dim; Add-Box 16 23 8 1 $Dim }
        128 = { Add-Box 4 14 120 100 $Border 9; Add-Box 9 34 41 75 $Pane; Add-Box 54 34 65 75 $Paper
                Add-Box 13 19 10 10 $Paper 5; Add-Box 28 19 10 10 $Paper 5
                Add-Box 16 42 24 6 $Text 3; Add-Box 20 54 30 14 $Accent; Add-Box 24 76 20 6 $Text 3; Add-Box 16 92 24 6 $Text 3
                Add-Box 63 43 30 11 $Text 3; Add-Box 63 64 47 5 $Dim 2.5; Add-Box 63 74 47 5 $Dim 2.5
                Add-Box 63 84 47 5 $Dim 2.5; Add-Box 63 94 30 5 $Dim 2.5 }
    }
    # book with a question mark: spine on the left, pages at the bottom
    Manager = @{
        16  = { Add-Box 1 0 14 16 $Cover 2; Add-Box 3 0 12 13 $Accent 1.5; Add-Box 3 0 3 13 $Accent
                Add-Box 3 13 11 2 $Paper; Add-Question 9 4 2 1.7 1.2 9.4 1.9 }
        24  = { Add-Box 2 1 20 22 $Cover 2.5; Add-Box 5 1 17 18 $Accent 2.5; Add-Box 5 1 4 18 $Accent
                Add-Box 5 19 16 3 $Paper; Add-Box 5 20 16 1 $Dim; Add-Question 13.5 7 2.8 2.1 2 13.8 2.5 }
        32  = { Add-Box 3 1 26 30 $Cover 3; Add-Box 7 1 22 25 $Accent 3; Add-Box 7 1 6 25 $Accent
                Add-Box 7 26 21 4 $Paper; Add-Box 7 28 21 1 $Dim; Add-Question 18 9 3.8 2.8 3 18.6 3.3 }
        128 = { Add-Box 14 4 100 120 $Cover 12; Add-Box 30 4 84 98 $Accent 12; Add-Box 30 4 30 98 $Accent
                Add-Box 30 102 79 17 $Paper; Add-Box 30 107 79 2 $Dim; Add-Box 30 112 79 2 $Dim
                Add-Question 72 37 16 11 12 76 13 }
    }
}

# ---------------------------------------------------------------- the icon of the help editor
# The book of the manager with a pencil across its lower right corner.
$Wood = '#F2D2A0'; $Yellow = '#FFB900'; $Shade = '#E08E00'; $Rubber = '#E8707A'; $Graphite = '#3A2A10'

# Pencil at 45 degrees with the point down left at ($x, $y). $c = edge length of the point (the width of the
# pencil is $c * 1.41), $d = way from the point to the end, $e = part of it that is the eraser, $lead = size
# of the lead, $edge = width of the outline. With whole numbers the corners stay on the pixel grid.
function Add-Pencil([single]$x, [single]$y, [single]$c, [single]$d, [single]$e, [single]$lead, [single]$edge) {
    $h = $c / 2; $b = $d - $e
    $outline = @($x, $y, $x, ($y - $c), ($x + $d), ($y - $c - $d), ($x + $c + $d), ($y - $d), ($x + $c), $y)
    $points = for ($i = 0; $i -lt $outline.Count; $i += 2) { New-Object Drawing.PointF $outline[$i], $outline[$i + 1] }
    # light rim, which separates the pencil from the book and from dark backgrounds
    $script:G.DrawPolygon((Get-Pen $Paper (3 * $edge)), [Drawing.PointF[]]$points)
    Add-Polygon $Wood @($x, $y, $x, ($y - $c), ($x + $c), $y)
    Add-Polygon $Yellow @($x, ($y - $c), ($x + $b), ($y - $c - $b), ($x + $b + $h), ($y - $b - $h), ($x + $h), ($y - $h))
    Add-Polygon $Shade @(($x + $h), ($y - $h), ($x + $b + $h), ($y - $b - $h), ($x + $b + $c), ($y - $b), ($x + $c), $y)
    Add-Polygon $Rubber @(($x + $b), ($y - $c - $b), ($x + $d), ($y - $c - $d), ($x + $c + $d), ($y - $d), ($x + $c + $b), ($y - $b))
    Add-Polygon $Graphite @($x, $y, $x, ($y - $lead), ($x + $lead), $y)
    $script:G.DrawPolygon((Get-Pen $Graphite $edge), [Drawing.PointF[]]$points)
}

# 16 to 32 pixels have their own drawing on the pixel grid, the bigger sizes are the 128 drawing scaled
$EditorDrawings = @{
    16  = { Add-Box 0 0 13 15 $Cover 2; Add-Box 2 0 11 12 $Accent 1.5; Add-Box 2 0 2 12 $Accent
            Add-Box 2 12 10 2 $Paper; Add-Question 7 3.6 2 1.7 1.2 8.6 1.9
            Add-Pencil 7 15.5 3 5.5 2 1.5 0.8 }
    20  = { Add-Box 1 0 16 19 $Cover 2; Add-Box 3 0 14 15 $Accent 2; Add-Box 3 0 3 15 $Accent
            Add-Box 3 15 13 3 $Paper; Add-Question 9 5 2.4 2 1.6 11 2.2
            Add-Pencil 8.5 19 4 6.5 2 2 0.9 }
    24  = { Add-Box 1 0 19 22 $Cover 2.5; Add-Box 4 0 16 18 $Accent 2.5; Add-Box 4 0 4 18 $Accent
            Add-Box 4 18 15 3 $Paper; Add-Box 4 19 15 1 $Dim; Add-Question 11.5 6 2.8 2.3 2 13 2.6
            Add-Pencil 10.5 23 5 7.5 2.5 2 1 }
    32  = { Add-Box 2 0 25 30 $Cover 3; Add-Box 6 0 21 25 $Accent 3; Add-Box 6 0 5 25 $Accent
            Add-Box 6 25 20 4 $Paper; Add-Box 6 27 20 1 $Dim; Add-Question 15.5 8 3.8 3 3 17.4 3.4
            Add-Pencil 14.5 30.5 6 10 3 3 1.2 }
    128 = { Add-Box 8 2 100 118 $Cover 12; Add-Box 24 2 84 96 $Accent 12; Add-Box 24 2 24 96 $Accent
            Add-Box 24 98 79 17 $Paper; Add-Box 24 105 79 3 $Dim
            Add-Question 58 30 15 11 12 67 13
            Add-Pencil 57 121 25 41 12 10 3.5 }
}

# image of an .ico: header with the double height, the pixels, then the AND mask
function Get-IconDib([Drawing.Bitmap]$bitmap) {
    $n = $bitmap.Width
    $maskRow = [int][math]::Ceiling($n / 32) * 4
    $s = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter $s
    $w.Write([int]40); $w.Write([int]$n); $w.Write([int](2 * $n)); $w.Write([int16]1); $w.Write([int16]32)
    $w.Write([int]0); $w.Write([int](4 * $n * $n + $maskRow * $n)); 1..4 | ForEach-Object { $w.Write([int]0) }
    $mask = New-Object byte[] ($maskRow * $n)
    for ($row = 0; $row -lt $n; $row++) {
        for ($x = 0; $x -lt $n; $x++) {
            $c = $bitmap.GetPixel($x, $n - 1 - $row)
            if ($c.A -eq 0) {
                $w.Write([int]0)
                $i = $row * $maskRow + ($x -shr 3)
                $mask[$i] = $mask[$i] -bor (0x80 -shr ($x % 8))
            } else { $w.Write([byte[]]($c.B, $c.G, $c.R, $c.A)) }
        }
    }
    $w.Write($mask)
    , $s.ToArray()
}

function Save-EditorIcon([string]$file) {
    $sizes = 16, 20, 24, 32, 40, 48, 64, 256
    $images = foreach ($size in $sizes) {
        $bitmap = New-Object Drawing.Bitmap $size, $size, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $script:G = [Drawing.Graphics]::FromImage($bitmap)
        $script:G.SmoothingMode = 'AntiAlias'
        $script:G.PixelOffsetMode = 'Half'
        if ($EditorDrawings.ContainsKey($size)) { & $EditorDrawings[$size] }
        else { $script:G.ScaleTransform($size / 128, $size / 128); & $EditorDrawings[128] }
        $script:G.Dispose()
        , (Get-IconDib $bitmap)
        $bitmap.Dispose()
    }
    $s = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter $s
    $w.Write([int16]0); $w.Write([int16]1); $w.Write([int16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    for ($i = 0; $i -lt $sizes.Count; $i++) {
        $side = [byte]($sizes[$i] % 256)   # 0 stands for 256
        $w.Write($side); $w.Write($side); $w.Write([byte]0); $w.Write([byte]0)
        $w.Write([int16]1); $w.Write([int16]32)
        $w.Write([int]$images[$i].Length); $w.Write([int]$offset)
        $offset += $images[$i].Length
    }
    foreach ($image in $images) { $w.Write([byte[]]$image) }
    [IO.File]::WriteAllBytes($file, $s.ToArray())
}

# ---------------------------------------------------------------- the logo of the packages
# Book with a question mark, with the full height of the 24 pixels.
$SplashDrawing = {
    Add-Box 1 0 22 24 $Cover 3; Add-Box 5 0 18 19 $Accent 3; Add-Box 5 0 4 19 $Accent
    Add-Box 5 19 17 4 $Paper; Add-Box 5 21 17 1 $Dim; Add-Question 14 6.5 3.3 2.5 2.2 13.8 2.9
}
# The IDE takes the colour of the lower left pixel as transparent, the same one as in the logos of the
# CWStudio libraries. There is no alpha: a pixel belongs to the logo or it does not.
$SplashKey = [Drawing.Color]::FromArgb(163, 73, 162)

function Save-SplashBmp([string]$file) {
    $n = 24
    $bitmap = New-Object Drawing.Bitmap $n, $n, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $script:G = [Drawing.Graphics]::FromImage($bitmap)
    $script:G.SmoothingMode = 'AntiAlias'
    $script:G.PixelOffsetMode = 'Half'
    & $SplashDrawing
    $script:G.Dispose()
    $s = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter $s
    # a row has 72 bytes, so it needs no padding
    $w.Write([byte[]](0x42, 0x4D)); $w.Write([int](54 + 3 * $n * $n)); $w.Write([int]0); $w.Write([int]54)
    $w.Write([int]40); $w.Write([int]$n); $w.Write([int]$n); $w.Write([int16]1); $w.Write([int16]24)
    $w.Write([int]0); $w.Write([int](3 * $n * $n)); 1..4 | ForEach-Object { $w.Write([int]0) }
    for ($y = $n - 1; $y -ge 0; $y--) {
        for ($x = 0; $x -lt $n; $x++) {
            $c = $bitmap.GetPixel($x, $y)
            if ($c.A -lt 128) { $c = $SplashKey }
            $w.Write([byte[]]($c.B, $c.G, $c.R))
        }
    }
    $bitmap.Dispose()
    [IO.File]::WriteAllBytes($file, $s.ToArray())
}

# ---------------------------------------------------------------- output
function Save-Bmp32([Drawing.Bitmap]$bitmap, [string]$file) {
    $n = $bitmap.Width
    $s = New-Object IO.MemoryStream
    $w = New-Object IO.BinaryWriter $s
    $w.Write([byte[]](0x42, 0x4D)); $w.Write([int](54 + 4 * $n * $n)); $w.Write([int]0); $w.Write([int]54)
    $w.Write([int]40); $w.Write([int]$n); $w.Write([int]$n); $w.Write([int16]1); $w.Write([int16]32)
    $w.Write([int]0); $w.Write([int](4 * $n * $n)); 1..4 | ForEach-Object { $w.Write([int]0) }
    for ($y = $n - 1; $y -ge 0; $y--) {
        for ($x = 0; $x -lt $n; $x++) {
            $c = $bitmap.GetPixel($x, $y)
            if ($c.A -eq 0) { $w.Write([int]0) } else { $w.Write([byte[]]($c.B, $c.G, $c.R, $c.A)) }
        }
    }
    [IO.File]::WriteAllBytes($file, $s.ToArray())
}

# One entry of a .res file: data size, header size, type, name, flags; header and data end on 4 bytes.
function Add-Resource([IO.BinaryWriter]$w, [int]$type, [string]$name, [byte[]]$data) {
    $nameBytes = [Text.Encoding]::Unicode.GetBytes("$name`0")
    $pad = (4 - $nameBytes.Length % 4) % 4
    $w.Write([int]$data.Length); $w.Write([int](8 + 4 + $nameBytes.Length + $pad + 16))
    $w.Write([uint16]0xFFFF); $w.Write([uint16]$type)
    $w.Write($nameBytes); $w.Write((New-Object byte[] $pad))
    $w.Write([int]0); $w.Write([uint16]0x30); $w.Write([uint16]0); $w.Write([int]0); $w.Write([int]0)
    $w.Write($data); $w.Write((New-Object byte[] ((4 - $data.Length % 4) % 4)))
}

$iconDir = Join-Path $PSScriptRoot 'Icons'
New-Item -ItemType Directory -Force -Path $iconDir | Out-Null
$rc = @('/* Palette icons of the CWSHelp components, written by MakeIcons.ps1 */')
$res = New-Object IO.MemoryStream
$resWriter = New-Object IO.BinaryWriter $res
# the empty first entry marks a 32-bit .res file
$resWriter.Write([byte[]](0, 0, 0, 0, 0x20, 0, 0, 0, 0xFF, 0xFF, 0, 0, 0xFF, 0xFF, 0, 0)); $resWriter.Write((New-Object byte[] 16))
foreach ($name in $Drawings.Keys) {
    foreach ($size in 16, 24, 32, 128) {
        $bitmap = New-Object Drawing.Bitmap $size, $size, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $G = [Drawing.Graphics]::FromImage($bitmap)
        $G.SmoothingMode = 'AntiAlias'
        $G.PixelOffsetMode = 'Half'
        & $Drawings[$name][$size]
        $G.Dispose()
        $class = 'TCWSHELP' + $name.ToUpperInvariant()
        if ($size -eq 128) {
            $bitmap.Save("$iconDir\${name}128.png", [Drawing.Imaging.ImageFormat]::Png)
            Add-Resource $resWriter 10 "${class}128_PNG" ([IO.File]::ReadAllBytes("$iconDir\${name}128.png"))
            $rc += "${class}128_PNG RCDATA `"Icons\\${name}128.png`""
        } else {
            Save-Bmp32 $bitmap "$iconDir\$name$size.bmp"
            $suffix = if ($size -eq 24) { '' } else { "$size" }
            # RT_BITMAP: the file without its header of 14 bytes
            Add-Resource $resWriter 2 "$class$suffix" ([byte[]]([IO.File]::ReadAllBytes("$iconDir\$name$size.bmp") | Select-Object -Skip 14))
            $rc += "$class$suffix BITMAP `"Icons\\$name$size.bmp`""
        }
        $bitmap.Dispose()
    }
}
Save-SplashBmp "$iconDir\Splash24.bmp"
Add-Resource $resWriter 2 'CWSHELP_SPLASH' ([byte[]]([IO.File]::ReadAllBytes("$iconDir\Splash24.bmp") | Select-Object -Skip 14))
$rc += 'CWSHELP_SPLASH BITMAP "Icons\\Splash24.bmp"'
[IO.File]::WriteAllText("$PSScriptRoot\CWS.Help.Palette.rc", ($rc -join "`r`n") + "`r`n")
[IO.File]::WriteAllBytes("$PSScriptRoot\CWS.Help.Palette.dcr", $res.ToArray())

Save-EditorIcon ([IO.Path]::GetFullPath("$PSScriptRoot\..\..\..\Tools\HelpEditor\CWSHelpEditor.ico"))
