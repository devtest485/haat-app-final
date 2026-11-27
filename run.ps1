# Flutter run launcher.
# Double-click run.cmd (which calls this) instead of typing flutter/adb commands by hand.
# Paths resolve relative to this script and to whichever adb is on PATH, in
# android\local.properties (sdk.dir), or in the default SDK location.

$ProjectDir = $PSScriptRoot

function Get-AdbPath {
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $props = Join-Path $ProjectDir "android\local.properties"
    if (Test-Path $props) {
        $line = Get-Content $props | Where-Object { $_ -match "^sdk\.dir=" } | Select-Object -First 1
        if ($line) {
            $sdk = ($line -replace "^sdk\.dir=", "") -replace "\\\\", "\" -replace "\\:", ":"
            $candidate = Join-Path $sdk "platform-tools\adb.exe"
            if (Test-Path $candidate) { return $candidate }
        }
    }
    return (Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe")
}

$AdbExe = Get-AdbPath

if (-not (Test-Path $ProjectDir)) {
    Write-Host "Project folder not found at $ProjectDir" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

Set-Location $ProjectDir

. (Join-Path $ProjectDir "flutter_env.ps1")
if (-not (Use-CompatibleFlutter $ProjectDir)) {
    Read-Host "Press Enter to exit"
    exit 1
}

function Select-FromList {
    param([array]$Items, [scriptblock]$Label, [string]$Prompt = "Which number")

    if ($Items.Count -eq 0) {
        Write-Host "Nothing to choose from." -ForegroundColor Red
        return $null
    }
    for ($i = 0; $i -lt $Items.Count; $i++) {
        Write-Host ("[{0}] {1}" -f ($i + 1), (& $Label $Items[$i]))
    }
    Write-Host ""
    $choice = Read-Host $Prompt
    $parsed = 0
    if (-not [int]::TryParse($choice, [ref]$parsed)) {
        Write-Host "Invalid selection." -ForegroundColor Red
        return $null
    }
    $index = $parsed - 1
    if ($index -lt 0 -or $index -ge $Items.Count) {
        Write-Host "Invalid selection." -ForegroundColor Red
        return $null
    }
    return $Items[$index]
}

function Get-AdbDevices {
    if (-not (Test-Path $AdbExe)) {
        Write-Host "adb.exe not found at $AdbExe" -ForegroundColor Yellow
        return @()
    }
    $lines = & $AdbExe devices | Select-Object -Skip 1
    $devices = @()
    foreach ($line in $lines) {
        if ($line.Trim() -eq "") { continue }
        $cols = $line -split "\s+"
        if ($cols.Count -ge 2 -and $cols[1] -eq "device") {
            $devices += $cols[0]
        } elseif ($cols.Count -ge 2 -and $cols[1] -eq "unauthorized") {
            Write-Host "Device $($cols[0]) is unauthorized - accept the USB debugging prompt on the phone." -ForegroundColor Yellow
        }
    }
    return $devices
}

function Get-FlutterTargets {
    $raw = flutter devices 2>$null
    $targets = @()
    foreach ($line in $raw) {
        if ($line -match [char]0x2022) {
            $parts = $line -split [char]0x2022 | ForEach-Object { $_.Trim() }
            if ($parts.Count -ge 2 -and $parts[1] -ne "") {
                $targets += [pscustomobject]@{ Name = $parts[0]; Id = $parts[1] }
            }
        }
    }
    return $targets
}

$target = $null
$answer = Read-Host "Run on a connected Android device? (Y/N)"

if ($answer -match "^[Yy]") {
    Write-Host ""
    Write-Host "Checking connected Android devices (adb)..." -ForegroundColor Cyan
    $devices = @(Get-AdbDevices)

    if ($devices.Count -eq 0) {
        Write-Host "No authorized Android devices found via adb." -ForegroundColor Yellow
        Write-Host "Falling back to full target list (Windows/Chrome/Edge/etc.)..." -ForegroundColor Yellow
        $picked = Select-FromList -Items @(Get-FlutterTargets) -Label { param($t) "$($t.Name) ($($t.Id))" } -Prompt "Which number to run on"
        if ($picked) { $target = $picked.Id }
    } elseif ($devices.Count -eq 1) {
        $target = $devices[0]
        Write-Host "Using device $target" -ForegroundColor Green
    } else {
        $picked = Select-FromList -Items $devices -Label { param($d) $d } -Prompt "Which number to run on"
        if ($picked) { $target = $picked }
    }
} else {
    Write-Host ""
    Write-Host "Available Flutter run targets:" -ForegroundColor Cyan
    $picked = Select-FromList -Items @(Get-FlutterTargets) -Label { param($t) "$($t.Name) ($($t.Id))" } -Prompt "Which number to run on"
    if ($picked) { $target = $picked.Id }
}

if (-not $target) {
    Write-Host "No target selected. Exiting." -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host ""
Write-Host "Mode:" -ForegroundColor Cyan
$modes = @(
    [pscustomobject]@{ Name = "Debug (hot reload)"; Flag = "" },
    [pscustomobject]@{ Name = "Profile"; Flag = "--profile" },
    [pscustomobject]@{ Name = "Release"; Flag = "--release" }
)
$mode = Select-FromList -Items $modes -Label { param($m) $m.Name } -Prompt "Which mode (Enter number)"
if (-not $mode) { $mode = $modes[0] }

$runArgs = @("run", "-d", $target)
if ($mode.Flag) { $runArgs += $mode.Flag }

Write-Host ""
Write-Host "Running: flutter $($runArgs -join ' ')" -ForegroundColor Green
& flutter @runArgs
