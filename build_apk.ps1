# Android APK build launcher.
# Double-click build_apk.cmd (which calls this) to build a release APK,
# copy it to the "dist" folder, and optionally install it on a connected phone.
# Paths resolve relative to this script, so no per-user edits are needed.

$ProjectDir = $PSScriptRoot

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

# App name and version come from pubspec.yaml (name: x / version: 1.0.0+1).
$pubspec = Get-Content (Join-Path $ProjectDir "pubspec.yaml")
$AppName = (($pubspec | Where-Object { $_ -match "^name:\s*" } | Select-Object -First 1) -replace "^name:\s*", "").Trim()
$Version = (($pubspec | Where-Object { $_ -match "^version:\s*" } | Select-Object -First 1) -replace "^version:\s*", "").Trim()
if (-not $AppName) { $AppName = "app" }
if (-not $Version) { $Version = "0.0.0+0" }

Write-Host "Building $AppName $Version" -ForegroundColor Cyan
Write-Host ""
Write-Host "APK type:" -ForegroundColor Cyan
Write-Host "[1] Release - one universal APK (works on every phone)"
Write-Host "[2] Release - split per ABI (smaller files, pick arm64-v8a for most phones)"
Write-Host "[3] Debug"
Write-Host ""
$choice = Read-Host "Which number (default 1)"

$buildArgs = @("build", "apk")
$modeDir = "release"
switch ($choice) {
    "2" { $buildArgs += @("--release", "--split-per-abi") }
    "3" { $buildArgs += "--debug"; $modeDir = "debug" }
    default { $buildArgs += "--release" }
}

$clean = Read-Host "Run flutter clean first? (y/N)"
if ($clean -match "^[Yy]") {
    Write-Host "Cleaning previous build artifacts..." -ForegroundColor Cyan
    flutter clean | Out-Null
}

Write-Host ""
Write-Host "Running: flutter $($buildArgs -join ' ')" -ForegroundColor Green
& flutter @buildArgs
if ($LASTEXITCODE -ne 0) {
    Write-Host "flutter build apk failed." -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

$apkDir = Join-Path $ProjectDir "build\app\outputs\flutter-apk"
$apks = @(Get-ChildItem $apkDir -Filter "app-*$modeDir.apk" -ErrorAction SilentlyContinue)
if ($apks.Count -eq 0) {
    Write-Host "Build finished but no APK was found in $apkDir" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

$distDir = Join-Path $ProjectDir "dist"
New-Item -ItemType Directory -Force -Path $distDir | Out-Null
$stamp = Get-Date -Format "yyyyMMdd-HHmm"
foreach ($apk in $apks) {
    # app-release.apk -> haat-1.0.0+1-release-20260101-1200.apk
    # app-arm64-v8a-release.apk -> haat-1.0.0+1-arm64-v8a-release-20260101-1200.apk
    $suffix = ($apk.BaseName -replace "^app-", "")
    $dest = Join-Path $distDir "$AppName-$Version-$suffix-$stamp.apk"
    Copy-Item $apk.FullName $dest -Force
    Write-Host ("APK: {0}  ({1:N1} MB)" -f $dest, ($apk.Length / 1MB)) -ForegroundColor Green
}

Write-Host ""
$install = Read-Host "Install on a connected Android phone via adb? (y/N)"
if ($install -match "^[Yy]") {
    $AdbExe = Get-AdbPath
    if (-not (Test-Path $AdbExe)) {
        Write-Host "adb.exe not found at $AdbExe" -ForegroundColor Yellow
    } else {
        # With split APKs pick the arm64 build, otherwise the single universal one.
        $toInstall = $apks | Where-Object { $_.Name -match "arm64-v8a" } | Select-Object -First 1
        if (-not $toInstall) { $toInstall = $apks | Select-Object -First 1 }
        Write-Host "Installing $($toInstall.Name)..." -ForegroundColor Cyan
        & $AdbExe install -r $toInstall.FullName
        if ($LASTEXITCODE -ne 0) {
            Write-Host "adb install failed (phone connected, USB debugging on, authorized?)." -ForegroundColor Red
        }
    }
}

Start-Process explorer.exe $distDir
Write-Host ""
Write-Host "Done." -ForegroundColor Green
