<#
.SYNOPSIS
  Draws the palette icons of the CWSHelp components and writes CWS.Help.Palette.dcr.

.DESCRIPTION
  Every size has its own drawing on the pixel grid (16, 24, 32 and 128 pixels). The result is
    Icons\<Name>16.bmp, <Name>24.bmp, <Name>32.bmp   32 bits with alpha (not premultiplied)
    Icons\<Name>128.png
    CWS.Help.Palette.rc and CWS.Help.Palette.dcr     resource names as in the packages of Delphi:
      TCLASS16, TCLASS (24), TCLASS32 = BITMAP, TCLASS128_PNG = RCDATA
  The script writes the .dcr itself, because brcc32 does not accept bitmaps with 32 bits. The .rc has the
  same content, for the resource compiler of the Windows SDK (rc /fo CWS.Help.Palette.dcr CWS.Help.Palette.rc).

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
[IO.File]::WriteAllText("$PSScriptRoot\CWS.Help.Palette.rc", ($rc -join "`r`n") + "`r`n")
[IO.File]::WriteAllBytes("$PSScriptRoot\CWS.Help.Palette.dcr", $res.ToArray())
