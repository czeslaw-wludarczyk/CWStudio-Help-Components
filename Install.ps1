<#
.SYNOPSIS
  Builds and installs the CWSHelp components into RAD Studio.

.DESCRIPTION
  Works from any folder the repository is copied or cloned to; nothing is hardcoded.

  1. Finds RAD Studio in the registry and stops if the IDE (bds.exe) is running.
  2. Builds the runtime and design-time packages for Win32 and Win64 with msbuild.
     CWSHelpVclFluent and CWSHelpFmxWinUI need the packages of the CWStudio component
     libraries; each one is skipped, with a note, when its library is not installed.
  3. Backs up the affected registry keys to a timestamped .reg file.
  4. Registers the design-time packages (Known Packages and Known Packages x64).
  5. Adds the library paths (Search Path or Debug DCU Path, Browsing Path) for Win32 and
     Win64 and removes entries left by a previous install from another location.

  -Uninstall removes exactly the registry entries this script writes.
  BPL, DCP and DCU files are not deleted.

.PARAMETER Uninstall
  Remove the Known Packages entries and the library paths added by this script.
.PARAMETER SkipBuild
  Do not build; only change the registry (BPL and DCU files must already exist).
.PARAMETER Config
  Release (default) or Debug. Release DCUs go to Search Path, Debug DCUs to Debug DCU Path.
.PARAMETER BdsVersion
  RAD Studio registry version, for example 37.0. Default: 37.0 if installed, else the newest installed.
.PARAMETER RegistryProfile
  Registry profile of the IDE, the name given to "bds.exe -r". Default: BDS, the normal one.
.PARAMETER OutputDir
  Write the packages to <OutputDir>\Bpl and <OutputDir>\Dcp (Win64: in a subfolder) instead of the
  package folders set in the IDE options. The IDE does not know these folders: for tests.
.PARAMETER BackupDir
  Folder for the registry backup (default: %LOCALAPPDATA%\CWStudio\Help-Installer\Backup).
#>
[CmdletBinding()]
param(
    [switch]$Uninstall,
    [switch]$SkipBuild,
    [ValidateSet('Release', 'Debug')][string]$Config = 'Release',
    [string]$BdsVersion,
    [ValidatePattern('^[^\\/:*?"<>|]+$')][string]$RegistryProfile = 'BDS',
    [string]$OutputDir,
    [string]$BackupDir
)

$ErrorActionPreference = 'Stop'

$RepoRoot = $PSScriptRoot.TrimEnd('\')
$Platforms = @('Win32', 'Win64')
$DefaultVersion = '37.0'
# in build order; Needs = package of another library
$Packages = @(
    @{ Name = 'CWSHelpCore' },
    @{ Name = 'CWSHelpVcl' },
    @{ Name = 'CWSHelpFmx' },
    @{ Name = 'dclCWSHelpVcl'; Design = $true },
    @{ Name = 'dclCWSHelpFmx'; Design = $true },
    @{ Name = 'CWSHelpVclFluent'; Needs = 'CWStudio_ComponentsRT'; Library = 'CWStudio Components Library (VCL)' },
    @{ Name = 'CWSHelpFmxWinUI'; Needs = 'CWSFMXComponents'; Library = 'CWStudio FMX Components Library' }
)
$DesignProjects = @($Packages | Where-Object { $_.Design } | ForEach-Object { $_.Name })
$SourceFolders = @('Core', 'Vcl', 'Vcl\Fluent', 'Fmx', 'Fmx\WinUI')
$GroupProject = 'CWSHelpComponents.groupproj'
$MarkerRoot = 'Software\CWStudio\HelpComponents'
$MarkerKey = $MarkerRoot
if ($RegistryProfile -ine 'BDS') { $MarkerKey = "$MarkerRoot\$RegistryProfile" }

function Write-Step($m) { Write-Host ''; Write-Host "== $m" -ForegroundColor Cyan }
function Fail($m)       { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }

# ---------------------------------------------------------------- find RAD Studio
function Get-RegString([Microsoft.Win32.RegistryHive]$hive, [Microsoft.Win32.RegistryView]$view, [string]$sub, [string]$name) {
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, $view)
    try {
        $k = $base.OpenSubKey($sub)
        if (-not $k) { return $null }
        try { return $k.GetValue($name, $null) } finally { $k.Close() }
    } finally { $base.Close() }
}

function Get-BdsRoot([string]$ver) {
    $cands = @(
        (Get-RegString 'CurrentUser' 'Default' "Software\Embarcadero\$RegistryProfile\$ver" 'RootDir'),
        (Get-RegString 'LocalMachine' 'Registry32' "SOFTWARE\Embarcadero\BDS\$ver" 'RootDir'),
        (Get-RegString 'LocalMachine' 'Registry64' "SOFTWARE\Embarcadero\BDS\$ver" 'RootDir')
    )
    foreach ($c in $cands) {
        if ($c) {
            $c = ([string]$c).TrimEnd('\')
            if (Test-Path -LiteralPath (Join-Path $c 'bin\rsvars.bat')) { return $c }
        }
    }
    return $null
}

function Get-InstalledVersions {
    $names = @()
    $hk = [Microsoft.Win32.RegistryKey]::OpenBaseKey('CurrentUser', 'Default')
    $k = $hk.OpenSubKey("Software\Embarcadero\$RegistryProfile"); if ($k) { $names += $k.GetSubKeyNames(); $k.Close() }
    $hk.Close()
    foreach ($view in 'Registry32', 'Registry64') {
        $hm = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', $view)
        $k = $hm.OpenSubKey('SOFTWARE\Embarcadero\BDS'); if ($k) { $names += $k.GetSubKeyNames(); $k.Close() }
        $hm.Close()
    }
    $names | Where-Object { $_ -match '^\d+\.\d+$' } | Select-Object -Unique | Sort-Object { [version]$_ } -Descending
}

if ($BdsVersion) {
    $BdsRoot = Get-BdsRoot $BdsVersion
    if (-not $BdsRoot) { Fail "RAD Studio $BdsVersion was not found in the registry (no RootDir with bin\rsvars.bat)." }
} else {
    $BdsVersion = $DefaultVersion
    $BdsRoot = Get-BdsRoot $BdsVersion
    if (-not $BdsRoot) {
        foreach ($v in @(Get-InstalledVersions)) {
            $r = Get-BdsRoot $v
            if ($r) { $BdsVersion = $v; $BdsRoot = $r; break }
        }
        if (-not $BdsRoot) { Fail 'No RAD Studio installation found in the registry. Install RAD Studio first.' }
        Write-Host "RAD Studio $DefaultVersion not found; using the newest installed version $BdsVersion." -ForegroundColor Yellow
    }
}
Write-Host "RAD Studio $BdsVersion : $BdsRoot"
$BdsKey = "Software\Embarcadero\$RegistryProfile\$BdsVersion"
if ($RegistryProfile -ine 'BDS') { Write-Host "Registry profile: HKCU\$BdsKey" }

# ---------------------------------------------------------------- 1. IDE check
Write-Step 'Checking that the IDE is closed'
$ide = @(Get-Process -Name bds -ErrorAction SilentlyContinue)
if ($ide.Count -gt 0) {
    Fail ("RAD Studio (bds.exe, PID {0}) is running. Close it and run the installer again. " -f ($ide.Id -join ', ') +
          'Otherwise the BPL files are locked and the IDE would overwrite the registry settings on exit.')
}
Write-Host 'bds.exe is not running.'

# ---------------------------------------------------------------- RAD Studio environment (rsvars.bat)
function Import-RsVars {
    $rsvars = Join-Path $BdsRoot 'bin\rsvars.bat'
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $env:ComSpec
    $psi.Arguments = '/d /s /c ""' + $rsvars + '" >nul && set"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
    $p = [Diagnostics.Process]::Start($psi)
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    foreach ($line in ($out -split "`r?`n")) {
        if ($line -match '^([^=\s][^=]*)=(.*)$') {
            if ([Environment]::GetEnvironmentVariable($Matches[1], 'Process') -ne $Matches[2]) {
                [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process')
            }
        }
    }
}
Import-RsVars
# msbuild reads the library path of the IDE from %APPDATA%\Embarcadero\<profile>\<version>
if ($RegistryProfile -ine 'BDS') { $env:BDSAPPDATABASEDIR = $RegistryProfile }

# ---------------------------------------------------------------- folders from the IDE settings
$commonDir = $env:BDSCOMMONDIR
if (-not $commonDir) { $commonDir = Join-Path $env:PUBLIC "Documents\Embarcadero\Studio\$BdsVersion" }
$commonDir = $commonDir.TrimEnd('\')

$ideVars = @{}
$envKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$BdsKey\Environment Variables")
if ($envKey) {
    foreach ($n in $envKey.GetValueNames()) { $ideVars[$n] = [string]$envKey.GetValue($n) }
    $envKey.Close()
}
$catalogRoot = $ideVars['BDSCatalogRepository']
if (-not $catalogRoot) {
    $catalogRoot = Join-Path ([Environment]::GetFolderPath('MyDocuments')) "Embarcadero\Studio\$BdsVersion\CatalogRepository"
}
$catalogRoot = ([string]$catalogRoot).TrimEnd('\')

# Replaces the $(Name) macros of a library path entry; unknown ones stay as they are.
function Expand-IdePath([string]$path, [string]$pl) {
    for ($pass = 0; $pass -lt 3 -and $path -match '\$\('; $pass++) {
        $path = [regex]::Replace($path, '\$\(([^)]+)\)', {
            param($m)
            $n = $m.Groups[1].Value
            if ($n -ieq 'Platform') { return $pl }
            if ($n -ieq 'BDSCatalogRepository') { return $catalogRoot }
            if ($n -ieq 'BDSCOMMONDIR') { return $commonDir }
            if ($n -ieq 'BDSLIB') { return "$BdsRoot\lib" }
            $v = $ideVars[$n]
            if (-not $v) { $v = [Environment]::GetEnvironmentVariable($n, 'Process') }
            if ($v) { return $v.TrimEnd('\') } else { return $m.Value }
        })
    }
    $path
}

function Get-LibraryValue([string]$pl, [string]$name) {
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$BdsKey\Library\$pl")
    if (-not $k) { return '' }
    try { [string]$k.GetValue($name, '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) } finally { $k.Close() }
}

# $kind: Bpl or Dcp
function Get-PackageDir([string]$pl, [string]$kind) {
    $base = $commonDir
    if ($OutputDir) {
        $base = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDir).TrimEnd('\')
    } else {
        $value = if ($kind -eq 'Bpl') { 'Package DPL Output' } else { 'Package DCP Output' }
        $dir = Expand-IdePath (Get-LibraryValue $pl $value) $pl
        if ($dir -and $dir -notmatch '\$\(') { return $dir.TrimEnd('\') }
    }
    if ($pl -eq 'Win32') { return "$base\$kind" }
    return "$base\$kind\$pl"
}

# Folder with <package>.dcp: the package folder of the IDE, else an entry of its Search Path.
function Find-DcpDir([string]$package, [string]$pl) {
    $dirs = @((Get-PackageDir $pl 'Dcp'))
    $dirs += (Get-LibraryValue $pl 'Search Path') -split ';' | Where-Object { $_.Trim() } |
        ForEach-Object { (Expand-IdePath $_.Trim() $pl).TrimEnd('\') }
    foreach ($d in $dirs) {
        if ($d -notmatch '[$"<>|*?]' -and [IO.File]::Exists("$d\$package.dcp")) { return $d }
    }
    return $null
}

# ---------------------------------------------------------------- package metadata from the .dpk files
function Get-DpkDescription([string]$name) {
    $file = Join-Path $RepoRoot "Packages\$name.dpk"
    if (-not (Test-Path -LiteralPath $file)) { Fail "Missing $file" }
    $text = Get-Content -LiteralPath $file -Raw -Encoding UTF8
    if ($text -match "(?i)\{\`$DESCRIPTION\s+'([^']*)'\s*\}") { return $Matches[1] }
    return $name
}

# The packages have {$LIBSUFFIX AUTO}: the file name comes from the build output, not from a hardcoded suffix.
function Find-Bpl([string]$name, [string]$dir, [datetime]$notOlderThan) {
    if (-not (Test-Path -LiteralPath $dir)) { return $null }
    $f = Get-ChildItem -LiteralPath $dir -Filter ($name + '*.bpl') -File |
         Where-Object { $_.Name -match ('^' + [regex]::Escape($name) + '\d+\.bpl$') -and $_.LastWriteTime -ge $notOlderThan } |
         Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($f) { return $f.FullName } else { return $null }
}

# ---------------------------------------------------------------- library paths
# Paths we own for a given repo root: the macro form when the root is under the catalog repository.
function Get-LibPaths([string]$root) {
    $base = $root.TrimEnd('\')
    if ($base.StartsWith($catalogRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
        $base = '$(BDSCatalogRepository)' + $base.Substring($catalogRoot.Length)
    }
    @{
        'Search Path'    = @($base + '\Lib\$(Platform)\Release')
        'Debug DCU Path' = @($base + '\Lib\$(Platform)\Debug')
        'Browsing Path'  = @($SourceFolders | ForEach-Object { "$base\Source\$_" })
    }
}
function Get-Norm([string]$entry, [string]$pl) { (Expand-IdePath $entry.Trim() $pl).TrimEnd('\').ToLowerInvariant() }

# Is the entry a folder of another copy of this repository that still exists? (A copy that was
# moved, renamed or deleted is known by the location which the last install recorded.)
$ownFolder = @{
    'Search Path'    = '(?i)^(.+)\\Lib\\(Win32|Win64)\\Release$'
    'Debug DCU Path' = '(?i)^(.+)\\Lib\\(Win32|Win64)\\Debug$'
    'Browsing Path'  = '(?i)^(.+?)\\Source\\(' + (($SourceFolders | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')$'
}
function Test-OtherCopy([string]$norm, [string]$name) {
    if ($norm -notmatch $ownFolder[$name]) { return $false }
    $root = $Matches[1]
    if ($root -match '[$"<>|*?]') { return $false }
    return [IO.File]::Exists("$root\$GroupProject")
}

$current = Get-LibPaths $RepoRoot
$previousRoot = $null
$mk = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$MarkerKey\$BdsVersion")
if ($mk) { $previousRoot = $mk.GetValue('RepoRoot', $null); $mk.Close() }
$previous = $null
if ($previousRoot) { $previous = Get-LibPaths ([string]$previousRoot) }

# ---------------------------------------------------------------- 2. build
function Invoke-Build([hashtable]$package, [string]$platform, [string]$needsDir) {
    $proj = $package.Name
    $name = "$proj $platform $Config"
    $log  = Join-Path $env:TEMP ("cwshelp-build-{0}-{1}-{2}.log" -f $proj, $platform, $Config)
    $dcp  = Get-PackageDir $platform 'Dcp'
    $search = $dcp
    if ($needsDir -and $needsDir -ine $dcp) { $search += "%3B$needsDir" }   # an escaped ';'
    # Only the folders of Delphi instead of the whole library path of the IDE: CWStudio_ComponentsRT has
    # {$IMPLICITBUILD ON}, the compiler would build it again and replace its installed files when its
    # source folder is on the library path.
    $lib = "$BdsRoot\lib\$platform"
    $sw = [Diagnostics.Stopwatch]::StartNew()
    Push-Location (Join-Path $RepoRoot 'Packages')
    $ErrorActionPreference = 'Continue'
    try {
        & msbuild.exe "$proj.dproj" /t:Build "/p:Config=$Config" "/p:Platform=$platform" `
            "/p:DCC_BplOutput=$(Get-PackageDir $platform 'Bpl')" "/p:DCC_DcpOutput=$dcp" `
            "/p:DCC_UnitSearchPath=$search" "/p:DelphiLibraryPath=$lib\release" `
            "/p:DelphiDebugDCUPath=$lib\debug" /v:minimal /nologo 2>&1 |
            Out-File -FilePath $log -Encoding utf8
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = 'Stop'; Pop-Location }
    $sw.Stop()
    $lines = @(Get-Content -LiteralPath $log -Encoding UTF8)
    $warn = @($lines | Where-Object { $_ -match ': (warning|hint warning) ' }).Count
    $err  = @($lines | Where-Object { $_ -match ': (fatal )?error ' }).Count
    $state = if ($code -eq 0) { 'OK' } else { 'FAILED' }
    $color = if ($code -eq 0) { 'Green' } else { 'Red' }
    Write-Host ("[{0}] {1}: {2} warning(s), {3} error(s), {4:N1}s  (log: {5})" -f $state, $name, $warn, $err, $sw.Elapsed.TotalSeconds, $log) -ForegroundColor $color
    if ($code -ne 0) {
        $lines | Where-Object { $_ -match 'error' } | Select-Object -First 15 | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
        if (-not $package.Needs) { Fail "Build failed: $name" }
    }
    return ($code -eq 0)
}

$notBuilt = @()
$buildStart = Get-Date
if (-not $Uninstall -and -not $SkipBuild) {
    Write-Step "Building ($Config)"
    if (-not (Get-Command msbuild.exe -ErrorAction SilentlyContinue)) { Fail 'msbuild.exe not found after rsvars.bat.' }
    foreach ($pl in $Platforms) {
        foreach ($kind in 'Bpl', 'Dcp') { New-Item -ItemType Directory -Force -Path (Get-PackageDir $pl $kind) | Out-Null }
    }
    foreach ($package in $Packages) {
        foreach ($pl in $Platforms) {
            $needsDir = $null
            if ($package.Needs) {
                $needsDir = Find-DcpDir $package.Needs $pl
                if (-not $needsDir) {
                    $notBuilt += "$($package.Name) $pl : needs $($package.Needs).dcp ($pl) of the $($package.Library), which is not installed for this platform"
                    Write-Host "[SKIPPED] $($package.Name) $pl $Config : $($package.Needs).dcp not found" -ForegroundColor Yellow
                    continue
                }
            }
            if (-not (Invoke-Build $package $pl $needsDir)) {
                $notBuilt += "$($package.Name) $pl : the build FAILED with the installed $($package.Library) (see the log above)"
            }
        }
    }
}

# design-time BPL per platform and package
$designBpl = @{ 'Win32' = @{}; 'Win64' = @{} }
if (-not $Uninstall) {
    Write-Step 'Checking build output'
    $since = if ($SkipBuild) { [datetime]::MinValue } else { $buildStart.AddMinutes(-1) }
    foreach ($pl in $Platforms) {
        $dir = Get-PackageDir $pl 'Bpl'
        foreach ($design in $DesignProjects) {
            $f = Find-Bpl $design $dir $since
            if (-not $f) { Fail "Design-time package $design*.bpl not found in $dir (build first, or run without -SkipBuild)." }
            $designBpl[$pl][$design] = $f
            Write-Host "  $pl : $f"
        }
        $dcuDir = Join-Path $RepoRoot "Lib\$pl\$Config"
        foreach ($unit in 'CWS.Help.Core.Types', 'CWS.Help.Vcl.Container', 'CWS.Help.Fmx.Container') {
            if (-not (Test-Path -LiteralPath "$dcuDir\$unit.dcu")) { Fail "$unit.dcu not found in $dcuDir" }
        }
    }
}

# ---------------------------------------------------------------- registry helpers
function Test-Key([string]$sub) {
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$BdsKey\$sub")
    if ($k) { $k.Close(); return $true }
    return $false
}
function Open-Key([string]$sub) {
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$BdsKey\$sub", $true)
    if (-not $k) { Fail "Registry key HKCU\$BdsKey\$sub not found (start the IDE once)." }
    $k
}
$knownMap = [ordered]@{ 'Win32' = 'Known Packages'; 'Win64' = 'Known Packages x64' }
if (-not (Test-Key $knownMap['Win64'])) {
    Write-Host 'No key "Known Packages x64": the 64-bit IDE is not installed, its registration is left out.' -ForegroundColor Yellow
    $knownMap.Remove('Win64')
}

# ---------------------------------------------------------------- 3. registry backup
Write-Step 'Backing up registry'
if (-not $BackupDir) { $BackupDir = Join-Path $env:LOCALAPPDATA 'CWStudio\Help-Installer\Backup' }
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
$stamp  = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = Join-Path $BackupDir "$RegistryProfile-$BdsVersion-registry-$stamp.reg"
$merged = @()
foreach ($sub in @('Library') + @($knownMap.Values)) {
    $tmp = Join-Path $env:TEMP "cwshelp-reg-$stamp-$PID.reg"
    & reg.exe export "HKCU\$BdsKey\$sub" $tmp /y | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "reg export failed for HKCU\$BdsKey\$sub (start the IDE once so that the key exists)." }
    $lines = @(Get-Content -LiteralPath $tmp -Encoding Unicode)
    if ($merged.Count -gt 0) { $lines = @($lines | Select-Object -Skip 1) }   # one header is enough
    $merged += $lines
    Remove-Item -LiteralPath $tmp -Force
}
Set-Content -LiteralPath $backup -Value $merged -Encoding Unicode
Write-Host "Backup: $backup"

# Edit one ';' separated path list: append the missing ones of $add, remove the entries equal to one
# of $remove and, with $otherCopies, those of other copies of the repository. All other entries stay
# as they are, also empty ones, and so does the type of the value.
function Edit-PathList([string]$pl, [string]$name, [string[]]$add, [string[]]$remove, [bool]$otherCopies) {
    $sub = "Library\$pl"
    $key = Open-Key $sub
    try {
        $kind = [Microsoft.Win32.RegistryValueKind]::String
        $cur = ''
        if ($key.GetValueNames() -contains $name) {
            $kind = $key.GetValueKind($name)
            $cur = [string]$key.GetValue($name, '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        }
        $addNorm = @($add    | Where-Object { $_ } | ForEach-Object { Get-Norm $_ $pl })
        $remNorm = @($remove | Where-Object { $_ } | ForEach-Object { Get-Norm $_ $pl })
        $keep = New-Object Collections.Generic.List[string]
        $present = @(); $changed = $false
        if ($cur -ne '') {
            foreach ($entry in $cur.Split(';')) {
                $n = Get-Norm $entry $pl
                if ($n -and $addNorm -contains $n) { $present += $n }
                elseif ($n -and (($remNorm -contains $n) -or ($otherCopies -and (Test-OtherCopy $n $name)))) {
                    Write-Host "  [-] $sub\$name : $entry" -ForegroundColor Yellow
                    $changed = $true
                    continue
                }
                $keep.Add($entry)
            }
        }
        $at = $keep.Count
        if ($at -gt 0 -and $keep[$at - 1] -eq '') { $at-- }   # the list ends with ';', and so it stays
        foreach ($entry in $add) {
            if (-not $entry) { continue }
            if ($present -contains (Get-Norm $entry $pl)) { Write-Host "  [=] $sub\$name : already present ($entry)"; continue }
            $keep.Insert($at, $entry); $at++
            $changed = $true
            Write-Host "  [+] $sub\$name : $entry" -ForegroundColor Green
        }
        if ($changed) { $key.SetValue($name, ($keep -join ';'), $kind) }
    } finally { $key.Close() }
}

function Get-DesignPattern([string]$design) { '(?i)\\' + [regex]::Escape($design) + '\d*\.bpl$' }

# ---------------------------------------------------------------- Uninstall
if ($Uninstall) {
    Write-Step 'Removing Known Packages entries'
    foreach ($sub in $knownMap.Values) {
        $key = Open-Key $sub
        try {
            $found = $false
            foreach ($n in $key.GetValueNames()) {
                if (@($DesignProjects | Where-Object { $n -match (Get-DesignPattern $_) }).Count -gt 0) {
                    $key.DeleteValue($n); $found = $true; Write-Host "  [-] $sub : $n" -ForegroundColor Yellow
                }
            }
            if (-not $found) { Write-Host "  [=] $sub : not registered" }
        } finally { $key.Close() }
    }
    Write-Step 'Removing library paths'
    foreach ($pl in $Platforms) {
        foreach ($name in 'Search Path', 'Debug DCU Path', 'Browsing Path') {
            $rem = @($current[$name]); if ($previous) { $rem += $previous[$name] }
            Edit-PathList $pl $name @() $rem $false
        }
    }
    # our marker, and its parent keys when nothing else is left in them
    $hkcu = [Microsoft.Win32.Registry]::CurrentUser
    $hkcu.DeleteSubKeyTree("$MarkerKey\$BdsVersion", $false)
    foreach ($parent in $MarkerKey, $MarkerRoot, (Split-Path $MarkerRoot)) {
        $k = $hkcu.OpenSubKey($parent)
        if ($k) {
            $empty = ($k.SubKeyCount -eq 0) -and ($k.ValueCount -eq 0)
            $k.Close()
            if ($empty) { $hkcu.DeleteSubKey($parent, $false) }
        }
    }
    Write-Host ''
    Write-Host 'Uninstalled. BPL, DCP and DCU files were left in place.' -ForegroundColor Green
    Write-Host "Registry backup: $backup"
    exit 0
}

# ---------------------------------------------------------------- 4. Known Packages
Write-Step 'Registering design-time packages'
foreach ($pl in $knownMap.Keys) {
    $sub = $knownMap[$pl]
    $key = Open-Key $sub
    try {
        foreach ($design in $DesignProjects) {
            $bpl = $designBpl[$pl][$design]
            $desc = Get-DpkDescription $design
            # drop entries of this package that point to another file (e.g. another BPL folder)
            foreach ($n in $key.GetValueNames()) {
                if (($n -match (Get-DesignPattern $design)) -and ($n -ine $bpl)) {
                    $key.DeleteValue($n); Write-Host "  [-] $sub : $n" -ForegroundColor Yellow
                }
            }
            $existing = $key.GetValue($bpl, $null)
            if ([string]$existing -cne $desc) {
                $key.SetValue($bpl, $desc, [Microsoft.Win32.RegistryValueKind]::String)
                Write-Host "  [+] $sub : $bpl = $desc" -ForegroundColor Green
            } else {
                Write-Host "  [=] $sub : already registered ($bpl)"
            }
        }
    } finally { $key.Close() }
}

# ---------------------------------------------------------------- 5. library paths
Write-Step 'Updating library paths'
# the list of the other configuration is left alone
$dcuList = if ($Config -eq 'Release') { 'Search Path' } else { 'Debug DCU Path' }
foreach ($pl in $Platforms) {
    foreach ($name in $dcuList, 'Browsing Path') {
        $rem = @(); if ($previous) { $rem = $previous[$name] }
        Edit-PathList $pl $name $current[$name] $rem $true
    }
}

# remember where the paths point to, so that a later install from another folder can clean up
$mk = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey("$MarkerKey\$BdsVersion")
$mk.SetValue('RepoRoot', $RepoRoot, [Microsoft.Win32.RegistryValueKind]::String)
$mk.Close()

if ($notBuilt.Count -gt 0) {
    Write-Host ''
    Write-Host 'Optional packages that were not built:' -ForegroundColor Yellow
    $notBuilt | ForEach-Object { Write-Host "  $_" -ForegroundColor Yellow }
    Write-Host '  Everything else works without them. Install the library for the platform and run the installer again to add them.' -ForegroundColor Yellow
}
Write-Host ''
Write-Host 'Installed. Start RAD Studio (32-bit and 64-bit IDE); the components are on the palette page "CWS Help".' -ForegroundColor Green
Write-Host "Registry backup: $backup"
exit 0
