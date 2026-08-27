# Installs the Gruvvy Watermelon look into Firefox.
#
# Two pieces, because Firefox release only keeps signed theme XPIs installed:
#   userChrome.css  - needs no signature, applies from the profile (default)
#   the XPI         - built here, for AMO upload or a temporary load through
#                     about:debugging; also works unsigned on Developer Edition
#                     or Nightly with xpinstall.signatures.required = false
#
#   .\install-firefox-theme.ps1
#   .\install-firefox-theme.ps1 -Uninstall
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'

$src = Join-Path (Split-Path $PSScriptRoot -Parent) 'firefox'
$ini = "$env:APPDATA\Mozilla\Firefox\profiles.ini"
if (-not (Test-Path $ini)) { throw 'Firefox não encontrado (sem profiles.ini)' }

# every real profile, so a second profile isn't silently left out
$profiles = Select-String -Path $ini -Pattern '^Path=(.+)$' | ForEach-Object {
    $rel = $_.Matches[0].Groups[1].Value
    Join-Path "$env:APPDATA\Mozilla\Firefox" ($rel -replace '/', '\')
} | Where-Object { Test-Path $_ -PathType Container -ErrorAction SilentlyContinue } |
    Where-Object { $_ -notmatch 'MozillaBackgroundTask' }

foreach ($p in $profiles) {
    $chrome = Join-Path $p 'chrome'
    if ($Uninstall) {
        Remove-Item (Join-Path $chrome 'userChrome.css'), (Join-Path $chrome 'userContent.css') -Force -ErrorAction SilentlyContinue
        Write-Output "$(Split-Path $p -Leaf): stylesheets removed"
        continue
    }

    New-Item $chrome -ItemType Directory -Force | Out-Null
    Copy-Item "$src\userChrome.css", "$src\userContent.css" $chrome -Force

    # the stylesheets are ignored unless this pref is on; user.js wins over
    # prefs.js at every startup, so set it there
    $userJs = Join-Path $p 'user.js'
    $line = 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
    $current = if (Test-Path $userJs) { Get-Content $userJs -Raw } else { '' }
    if ($current -notmatch [regex]::Escape('legacyUserProfileCustomizations')) {
        # PS 5.1's -Encoding UTF8 writes a BOM, which Firefox chokes on
        [IO.File]::AppendAllText($userJs, $line + "`r`n", (New-Object Text.UTF8Encoding $false))
    }
    Write-Output "$(Split-Path $p -Leaf): userChrome.css + pref set"
}

if (-not $Uninstall) {
    # package the WebExtension theme as well
    $xpi = Join-Path $src 'gruvvy-watermelon.xpi'
    Remove-Item $xpi -ErrorAction SilentlyContinue
    Compress-Archive -Path (Join-Path $src 'gruvvy-watermelon\*') -DestinationPath "$xpi.zip" -Force
    Move-Item "$xpi.zip" $xpi -Force
    Write-Output "xpi built -> $xpi"
    Write-Output ''
    Write-Output 'Restart Firefox for the stylesheets.'
    Write-Output 'For the XPI: about:debugging -> This Firefox -> Load Temporary Add-on'
}
