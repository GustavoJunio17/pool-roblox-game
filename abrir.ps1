# Abre o jogo no Roblox Studio. (ASCII de proposito: PowerShell 5.1)
# Chama o Studio direto porque o Windows pode nao ter programa associado a arquivos .rbxl.
$file = Join-Path $PSScriptRoot "dist\Pool.rbxl"
if (-not (Test-Path $file)) { Write-Host "Nao achei $file. Rode check.ps1 primeiro."; exit 1 }
$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions\*\RobloxStudioBeta.exe" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $studio) { Write-Host "Roblox Studio nao encontrado. Instale em https://create.roblox.com"; exit 1 }
Start-Process $studio.FullName -ArgumentList "`"$file`""
Write-Host "Abrindo o Pool Cleaning Tycoon no Roblox Studio..."
