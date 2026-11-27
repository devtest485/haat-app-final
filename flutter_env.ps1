# Shared helper for run.ps1 and build_apk.ps1 (dot-sourced, not run directly).
#
# More than one Flutter SDK can be installed (the FlutterFlow one on PATH is
# older than this project needs), so pick the first SDK whose Dart version
# satisfies the project, and put it first on PATH for this session.

function Get-RequiredDartVersion {
    param([string]$ProjectDir)

    # pubspec.lock records the Dart floor the resolved packages need; it is
    # stricter than pubspec.yaml, so prefer it.
    foreach ($file in @("pubspec.lock", "pubspec.yaml")) {
        $path = Join-Path $ProjectDir $file
        if (-not (Test-Path $path)) { continue }
        $text = Get-Content $path -Raw
        if ($file -eq "pubspec.lock") {
            $m = [regex]::Match($text, '(?ms)^sdks:\s*\r?\n\s+dart:\s*"?>=\s*(\d+\.\d+(?:\.\d+)?)')
        } else {
            $m = [regex]::Match($text, '(?ms)^environment:\s*\r?\n\s+sdk:\s*"?>=\s*(\d+\.\d+(?:\.\d+)?)')
        }
        if ($m.Success) { return [version]($m.Groups[1].Value) }
    }
    return [version]"0.0"
}

function Get-DartVersionOfSdk {
    param([string]$SdkRoot)

    $file = Join-Path $SdkRoot "bin\cache\dart-sdk\version"
    if (-not (Test-Path $file)) { return $null }
    $raw = (Get-Content $file -Raw).Trim() -replace "-.*$", ""
    $parsed = $null
    if ([version]::TryParse($raw, [ref]$parsed)) { return $parsed }
    return $null
}

function Use-CompatibleFlutter {
    param([string]$ProjectDir)

    $required = Get-RequiredDartVersion $ProjectDir

    $candidates = @()
    if ($env:FLUTTER_ROOT) { $candidates += $env:FLUTTER_ROOT }
    $candidates += "C:\dev\flutter-stable"
    $onPath = Get-Command flutter -ErrorAction SilentlyContinue
    if ($onPath) { $candidates += (Split-Path (Split-Path $onPath.Source -Parent) -Parent) }

    $seen = @{}
    $found = @()
    foreach ($root in $candidates) {
        if (-not $root -or $seen.ContainsKey($root.ToLower())) { continue }
        $seen[$root.ToLower()] = $true
        if (-not (Test-Path (Join-Path $root "bin\flutter.bat"))) { continue }
        $dart = Get-DartVersionOfSdk $root
        $found += [pscustomobject]@{ Root = $root; Dart = $dart }
        if ($dart -and $dart -ge $required) {
            $env:PATH = (Join-Path $root "bin") + ";" + $env:PATH
            Write-Host "Flutter SDK: $root (Dart $dart, project needs >= $required)" -ForegroundColor DarkGray
            return $true
        }
    }

    Write-Host "No installed Flutter SDK has Dart >= $required, which this project needs." -ForegroundColor Red
    foreach ($f in $found) { Write-Host "  found: $($f.Root) (Dart $($f.Dart))" -ForegroundColor Yellow }
    Write-Host "Install or upgrade Flutter (e.g. 'flutter upgrade' in C:\dev\flutter-stable) and try again." -ForegroundColor Yellow
    return $false
}
