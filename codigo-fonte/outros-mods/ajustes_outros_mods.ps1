# Leonida Viva, pacote completo: ajustes para o Real Florida Overhaul e o Surfnida conversarem com o Leonida Viva.
# Rode depois de instalar um deles (ou os dois). Só mexe na cópia instalada, e o original fica ao lado, com ".antes" no nome.
#  Real Florida: o bar The Big W / The Wharf fecha com furacão chegando, esvazia com temporal, e as pessoas correm de um tornado perto;
#                nomes em português, se o seu Windows estiver em português
#  Surfnida:     não apaga os barcos vazios do jogo (nos nossos testes, apagar veículo do mundo já fechou o jogo); a plateia é só de gente comum da rua;
#                o clima do Leonida Viva espera quando você escolhe o céu no menu do surfe
param([string]$Pasta = "")
$ErrorActionPreference = "Stop"

function Fim([int]$codigo) {
    try { # aberto com o botao direito: segura a janela para dar tempo de ler
        $pai = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID").ParentProcessId
        if ((Get-Process -Id $pai -ErrorAction Stop).ProcessName -eq "explorer") { Read-Host "Aperte Enter para fechar" | Out-Null }
    } catch {}
    exit $codigo
}
trap { "ERRO: $_"; Fim 1 }
function Achar-Launcher {
    $versoes = Join-Path $env:LOCALAPPDATA "VIctorySuspect\versions"
    if (Test-Path $versoes) {
        $melhor = Get-ChildItem $versoes -Directory | Where-Object { Test-Path (Join-Path $_.FullName "vise.ini") } |
            Sort-Object { $n = $_.Name -replace '[^0-9.]', ''; try { [version]$n } catch { [version]"0.0" } } | Select-Object -Last 1
        if ($melhor) { return $melhor.FullName }
    }
    $vodka = Join-Path $env:LOCALAPPDATA "VODKA"
    if (Test-Path (Join-Path $vodka "vise.ini")) { return $vodka }
    return ""
}
$launcher = if ($Pasta) { $Pasta } else { Achar-Launcher }
if (-not $launcher -or -not (Test-Path (Join-Path $launcher "vise.ini"))) {
    "Não achei um launcher com o VISE. Abra o PowerShell nesta pasta e use:  .\ajustes_outros_mods.ps1 -Pasta ""C:\pasta\do\launcher""  (a que tem o vise.ini)"
    Fim 1
}

$utf8 = New-Object Text.UTF8Encoding($false); $lib = Join-Path $launcher "scripts\lib"; $achei = 0
function Ajustar([string]$arquivo, [string]$nome, $trocas) {
    if (-not (Test-Path -LiteralPath $arquivo)) { return }
    $x = [IO.File]::ReadAllText($arquivo)
    if ($x.Contains("[Leonida Viva]") -or $x.Contains("(Leonida Viva")) { "${nome}: já estava ajustado."; return }
    $y = $x.Replace("`r`n", "`n")
    foreach ($q in $trocas) {
        if (($y.Split([string[]]@($q[0]), [StringSplitOptions]::None).Count - 1) -ne 1) { "${nome}: esta versão é diferente da que eu conheço. Ficou como o autor fez."; return }
        $y = $y.Replace($q[0], $q[1])
    }
    Copy-Item -LiteralPath $arquivo -Destination "$arquivo.antes" -Force
    if ($x.Contains("`r`n")) { $y = $y.Replace("`n", "`r`n") }
    [IO.File]::WriteAllText($arquivo, $y, $utf8); "${nome}: ajustado."
}
if (Test-Path -LiteralPath (Join-Path $lib "real_south_florida_places.luau")) {
    $achei++
    if ((Get-UICulture).Name -like "pt*") {
        foreach ($c in "real_south_florida_places.luau", "real_apps_vi_config.luau") {
            $p = Join-Path $lib $c; if (-not (Test-Path -LiteralPath $p)) { continue }
            $x = [IO.File]::ReadAllText($p); $y = [regex]::Replace($x, '(?m)^(Config\.language\s*=\s*)"auto"', '$1"pt"')
            if ($x -ne $y) { [IO.File]::WriteAllText($p, $y, $utf8) }
            "Real Florida, $c em português: " + $(if ($y -match 'Config\.language\s*=\s*"pt"') { "sim" } else { "não" })
        }
    }
    $bloco = [IO.File]::ReadAllText((Join-Path $PSScriptRoot "big_w_clima.txt")).Replace("`r`n", "`n")
    Ajustar (Join-Path $launcher "scripts\the_big_w.luau") "Real Florida, bar conforme o clima" @(
        , @("local function open_people()`n    if not opt.guests or not ok_npc or crew then", ($bloco + "local function open_people()`n    if not opt.guests or not ok_npc or crew or LV.perigo() then"))
        , @('if opt.open and me.dist < (Config.build_distance or 120.0) then', 'if opt.open and LV.perigo() ~= "furacao" and me.dist < (Config.build_distance or 120.0) then')
        , @('if not opt.open or me.dist > math.max(', 'if not opt.open or (LV.perigo() == "furacao" and me.dist > 60.0) or me.dist > math.max(')
        , @("    if state == `"ground`" then`n        if state_s > 0.4 then", "    if state == `"open`" then LV.gente(open_people) end`n    if state == `"ground`" then`n        if state_s > 0.4 then")
    )
}
if (Test-Path -LiteralPath (Join-Path $launcher "scripts\surf_beach.luau")) {
    $achei++
    Ajustar (Join-Path $lib "surf_waves.luau") "Surfnida, barcos do jogo ficam" @(
        , @("`tif q.t > 0 or not g.on or not (g.lin or b and b.x) then return end", "`tif q.t > 0 or q.on ~= true or not g.on or not (g.lin or b and b.x) then return end -- (Leonida Viva: the boats stay; deleting world boats can close the game)")
    )
    Ajustar (Join-Path $launcher "scripts\surf_beach.luau") "Surfnida, plateia de gente comum" @(
        , @("`tif hum ~= true then return false end", "`tif hum ~= true then return false end`n`tlocal _, kind = nc(`"ENTITY::GET_ENTITY_POPULATION_TYPE`", `"h->i32`", h)`n`tif kind ~= 6 then return false end -- (Leonida Viva: only the game's own passers-by)")
    )
    Ajustar (Join-Path $lib "surf_menu.luau") "Surfnida, céu escolhido no menu do surfe" @(
        , @('pcall(vise.events.emit, "surf.state", {', 'pcall(vise.events.emit, "surf.state", { --[[(Leonida Viva: its weather waits while a surf session holds the sky)]] held = LIVE.days.held == true,')
    )
}
if (-not $achei) { "Nem o Real Florida nem o Surfnida estão instalados em: $launcher"; Fim 1 }
Fim 0
