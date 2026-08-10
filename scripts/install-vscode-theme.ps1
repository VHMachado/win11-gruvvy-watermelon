# Installs the Gruvvy Watermelon color theme into every VS Code-family editor
# found on the machine (VS Code, VSCodium, Insiders, Cursor), by copying the
# extension folder - no marketplace, no packaging step.
#
#   .\install-vscode-theme.ps1
#   .\install-vscode-theme.ps1 -Uninstall
param([switch]$Uninstall)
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
if (-not $Uninstall) {
    Write-Output ''
    Write-Output 'Restart the editor, then: Ctrl+K Ctrl+T -> "Gruvvy Watermelon"'
}
