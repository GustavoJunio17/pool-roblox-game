# Testes + analise de tipos + gera dist/Pool.rbxl. (ASCII de proposito: PowerShell 5.1)
Set-Location $PSScriptRoot
$env:PATH += ";C:\Tools\luau;C:\Tools\luau-lsp;C:\Tools\rojo"
rojo sourcemap default.project.json -o sourcemap.json
luau tests/run.luau
if ($LASTEXITCODE -ne 0) { exit 1 }
# globalTypes.d.luau vem do repo (tools/), nao do C:\Tools: o arquivo da maquina
# estava desatualizado e faltavam tipos do Roblox (Player, Instance, task, warn...).
# Versao conferida com luau-lsp 1.70.1; ao atualizar o luau-lsp, atualize o arquivo junto.
$out = cmd /c "luau-lsp analyze --definitions=$PSScriptRoot\tools\globalTypes.d.luau --sourcemap=sourcemap.json src 2>&1" | Where-Object { $_ -notmatch "^\[(INFO|WARN)\]" }
if ($out) { $out; Write-Host "Erros de tipo encontrados"; exit 1 }
New-Item -ItemType Directory -Force dist | Out-Null
rojo build default.project.json -o dist/Pool.rbxl
if ($LASTEXITCODE -ne 0) { exit 1 }
Write-Host "OK: testes, tipos e build"
