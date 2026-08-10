# Installs the Gruvvy Watermelon color theme into every VS Code-family editor
# found on the machine (VS Code, VSCodium, Insiders, Cursor), by copying the
# extension folder - no marketplace, no packaging step.
#
#   .\install-vscode-theme.ps1
#   .\install-vscode-theme.ps1 -Uninstall
param(
    [switch]$Uninstall,
    # also install the acrylic-transparency extension and write its settings
    [switch]$Vibrancy,
    # blur effect: acrylic (strong blur), mica (wallpaper tint, barely any blur),
    # tabbed, transparent (no blur at all), auto
    [ValidateSet('acrylic', 'mica', 'tabbed', 'transparent', 'under-window', 'auto')]
    [string]$VibrancyType = 'acrylic',
    # 0 = most see-through, 1 = opaque, -1 = let the effect decide
    [double]$VibrancyOpacity = 0.2
)
$ErrorActionPreference = 'Stop'

$src = Join-Path (Split-Path $PSScriptRoot -Parent) 'vscode\gruvvy-watermelon'
$pkg = Get-Content (Join-Path $src 'package.json') -Raw | ConvertFrom-Json
$name = "$($pkg.publisher).$($pkg.name)-$($pkg.version)"

# each editor keeps its extensions in its own folder
$targets = @{
    'VS Code'          = "$env:USERPROFILE\.vscode\extensions"
    'VS Code Insiders' = "$env:USERPROFILE\.vscode-insiders\extensions"
    'VSCodium'         = "$env:USERPROFILE\.vscode-oss\extensions"
    'Cursor'           = "$env:USERPROFILE\.cursor\extensions"
}

$found = $false
foreach ($t in $targets.GetEnumerator()) {
    if (-not (Test-Path $t.Value)) { continue }
    $found = $true
    $dest = Join-Path $t.Value $name

    if ($Uninstall) {
        Remove-Item $dest -Recurse -Force -ErrorAction SilentlyContinue
        Write-Output "$($t.Key): removed"
        continue
    }

    # drop older versions of the same theme so the editor doesn't load two
    Get-ChildItem $t.Value -Directory -Filter "$($pkg.publisher).$($pkg.name)-*" |
        Where-Object { $_.Name -ne $name } |
        Remove-Item -Recurse -Force

    New-Item $dest -ItemType Directory -Force | Out-Null
    Copy-Item "$src\*" $dest -Recurse -Force
    Write-Output "$($t.Key): installed -> $dest"
}

if (-not $found) { throw 'nenhum editor da família VS Code encontrado' }

if ($Vibrancy -and -not $Uninstall) {
    # Chromium paints an opaque background, so transparency needs an extension
    # that patches the app shell. This one gives the same look as the terminal:
    # blurred background, solid text.
    $clis = @{
        'VS Code'  = "$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin\code.cmd"
        'VSCodium' = "$env:LOCALAPPDATA\Programs\VSCodium\bin\codium.cmd"
        'Cursor'   = "$env:LOCALAPPDATA\Programs\cursor\resources\app\bin\cursor.cmd"
    }
    $userDirs = @{
        'VS Code'  = "$env:APPDATA\Code\User"
        'VSCodium' = "$env:APPDATA\VSCodium\User"
        'Cursor'   = "$env:APPDATA\Cursor\User"
    }
    foreach ($c in $clis.GetEnumerator()) {
        if (-not (Test-Path $c.Value)) { continue }
        & $c.Value --install-extension illixion.vscode-vibrancy-continued | Out-Null

        # merge into settings.json instead of overwriting it
        $sfile = Join-Path $userDirs[$c.Key] 'settings.json'
        $json = if (Test-Path $sfile) { Get-Content $sfile -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }
        $vals = @{
            'vscode_vibrancy.type'               = $VibrancyType
            'vscode_vibrancy.opacity'            = $VibrancyOpacity
            'vscode_vibrancy.theme'              = 'Default Dark'
            'vscode_vibrancy.backgroundOverride' = '#273030'  # tint the blur with the palette
            'window.titleBarStyle'               = 'custom'   # a native title bar stays opaque
        }
        foreach ($k in $vals.Keys) {
            $json | Add-Member -NotePropertyName $k -NotePropertyValue $vals[$k] -Force
        }

        # Enabling vibrancy writes a workbench.colorCustomizations block with
        # #1e1e1e backgrounds, which overrides the theme's own colors - the
        # editor ends up grey instead of the palette. Keep its alphas, swap the
        # base color.
        if ($json.'workbench.colorCustomizations') {
            foreach ($p in $json.'workbench.colorCustomizations'.PSObject.Properties) {
                if ($p.Value -is [string]) { $p.Value = $p.Value -replace '(?i)#1e1e1e', '#273030' }
            }
        }
        New-Item $userDirs[$c.Key] -ItemType Directory -Force | Out-Null
        $json | ConvertTo-Json -Depth 10 | Set-Content $sfile -Encoding UTF8
        Write-Output "$($c.Key): vibrancy installed + configured"
    }
    Write-Output ''
    Write-Output 'Vibrancy patches the app itself, so it needs one manual step:'
    Write-Output '  Ctrl+Shift+P -> "Enable Vibrancy"   (and again after every editor update)'
    Write-Output 'The editor will warn about a corrupt installation afterwards - that is the patch.'
}

if (-not $Uninstall) {
    Write-Output ''
    Write-Output 'Restart the editor, then: Ctrl+K Ctrl+T -> "Gruvvy Watermelon"'
}
