<#
.SYNOPSIS
  Packs the built-in help of the help editor (Help\en and Help\pl) into CWSHelpEditor.Help.res.

.DESCRIPTION
  One zip per language, made in memory, as the RCDATA resources HELP_EN and HELP_PL. The .res is
  in git: the IDE, msbuild, Install.ps1 and build.bat only link it. Unchanged input gives a
  byte-identical file: the entries are sorted, have a fixed time and LF line ends.
  Skipped: hidden files, names starting with '.', *.bak, *.tmp, __history, __recovery.

  Run it after a change of the help: powershell -ExecutionPolicy Bypass -File MakeHelp.ps1
  ("build.bat editor" does it too.)
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression

function Get-HelpFiles([string]$folder, [string]$prefix) {
    foreach ($item in Get-ChildItem -LiteralPath $folder) {
        # Get-ChildItem leaves hidden files out
        if ($item.Name.StartsWith('.')) { continue }
        if ($item.PSIsContainer) {
            if ($item.Name -ne '__history' -and $item.Name -ne '__recovery') {
                Get-HelpFiles $item.FullName "$prefix$($item.Name)/"
            }
        }
        elseif ($item.Extension -ne '.bak' -and $item.Extension -ne '.tmp') {
            [pscustomobject]@{ Name = "$prefix$($item.Name)"; Path = $item.FullName }
        }
    }
}

function Get-HelpZip([string]$folder) {
    if (-not (Test-Path -LiteralPath (Join-Path $folder 'help.json'))) { throw "No help.json in $folder" }
    $files = @{}
    foreach ($file in Get-HelpFiles $folder '') { $files[$file.Name] = $file.Path }
    $names = [string[]]@($files.Keys)
    [Array]::Sort($names, [StringComparer]::Ordinal)

    $stream = New-Object IO.MemoryStream
    $zip = New-Object IO.Compression.ZipArchive ($stream, [IO.Compression.ZipArchiveMode]::Create, $true)
    $time = New-Object DateTimeOffset (2020, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
    foreach ($name in $names) {
        $data = [IO.File]::ReadAllBytes($files[$name])
        if ($name -match '\.(md|json)$') {
            # the same bytes whatever line ends git has checked out
            $latin = [Text.Encoding]::GetEncoding(28591)
            $data = $latin.GetBytes($latin.GetString($data).Replace("`r`n", "`n"))
        }
        $entry = $zip.CreateEntry($name, [IO.Compression.CompressionLevel]::Optimal)
        $entry.LastWriteTime = $time
        $target = $entry.Open()
        $target.Write($data, 0, $data.Length)
        $target.Dispose()
    }
    $zip.Dispose()
    , $stream.ToArray()
}

# One entry of a .res file: a RCDATA resource with a name
function Add-Resource([IO.BinaryWriter]$writer, [string]$name, [byte[]]$data) {
    $nameBytes = [Text.Encoding]::Unicode.GetBytes("$name`0")
    $namePad = (4 - ($nameBytes.Length % 4)) % 4
    $writer.Write([uint32]$data.Length)
    $writer.Write([uint32](8 + 4 + $nameBytes.Length + $namePad + 16))
    $writer.Write([uint16]0xFFFF); $writer.Write([uint16]10) # RT_RCDATA
    $writer.Write($nameBytes)
    $writer.Write((New-Object byte[] $namePad))
    $writer.Write([uint32]0)      # data version
    $writer.Write([uint16]0x0030) # flags
    $writer.Write([uint16]0)      # language neutral
    $writer.Write([uint32]0); $writer.Write([uint32]0)
    $writer.Write($data)
    $writer.Write((New-Object byte[] ((4 - ($data.Length % 4)) % 4)))
}

$output = New-Object IO.MemoryStream
$writer = New-Object IO.BinaryWriter $output
# the empty entry that starts every 32 bit .res file
$writer.Write([byte[]](0, 0, 0, 0, 32, 0, 0, 0, 255, 255, 0, 0, 255, 255, 0, 0))
$writer.Write((New-Object byte[] 16))
foreach ($language in 'en', 'pl') {
    Add-Resource $writer "HELP_$($language.ToUpper())" (Get-HelpZip (Join-Path $PSScriptRoot "Help\$language"))
}
$writer.Flush()
$target = Join-Path $PSScriptRoot 'CWSHelpEditor.Help.res'
[IO.File]::WriteAllBytes($target, $output.ToArray())
Write-Host "$target ($($output.Length) bytes)"
