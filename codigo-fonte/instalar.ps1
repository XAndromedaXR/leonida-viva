# Leonida Viva - instala (ou atualiza) o mod no launcher do GTA VI que usa o VISE.
# Acha sozinho a versao mais nova do VIctory Suspect; se nao houver, procura o Vodka.
# Outro launcher: .\instalar.ps1 -Pasta "C:\caminho\da\pasta\do\launcher"  (a que tem o vise.ini)
# So copia os arquivos do Leonida Viva e guarda a lista do que copiou, para o desinstalar.ps1.
# Depois de atualizar o launcher, rode de novo: cada versao dele usa uma pasta nova. O que o mod ja guardou (clima, casa, conhecidos)
# e o seu ajuste do volante vem da pasta antiga sozinhos.
param([string]$Pasta = "")
$ErrorActionPreference = "Stop"
# aberto com o botao direito (Executar com o PowerShell): segura a janela para dar tempo de ler
function Fim([int]$codigo) {
    try {
        $pai = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID").ParentProcessId
        if ((Get-Process -Id $pai -ErrorAction Stop).ProcessName -eq "explorer") { Read-Host "Aperte Enter para fechar" | Out-Null }
    } catch {}
    exit $codigo
}
trap { "ERRO: $_"; Fim 1 }
$origem = Join-Path $PSScriptRoot "scripts"
if (-not (Test-Path (Join-Path $origem "leonida_viva.luau"))) { "Nao achei a pasta scripts do mod ao lado deste arquivo."; Fim 1 }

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
$destino = if ($Pasta) { $Pasta } else { Achar-Launcher }
if (-not $destino -or -not (Test-Path (Join-Path $destino "vise.ini"))) {
    "Nao achei um launcher com o VISE. Use: .\instalar.ps1 -Pasta ""C:\pasta\do\launcher"""
    Fim 1
}
$abertos = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(victory-suspect|vodka|vodka-launcher)$' }
if ($abertos) { "Feche o jogo e o launcher antes de instalar."; Fim 1 }

# pasta nova do launcher: traz da versao anterior o que o mod guardou e o ajuste do volante (so quando a nova ainda nao tem nada)
function Tem-Memoria([string]$pasta) {
    $p = Join-Path $pasta "scripts\.data\leonida_viva.json"
    if (-not (Test-Path -LiteralPath $p)) { return $false }
    $t = [IO.File]::ReadAllText($p)
    return $t.Length -gt 2 -and $t.IndexOf([char]0) -lt 0
}
$trouxe = ""
if ((Split-Path (Split-Path $destino) -Leaf) -eq "versions" -and -not (Test-Path (Join-Path $destino "scripts\.data\leonida_viva.json"))) {
    $antes = Get-ChildItem (Split-Path $destino) -Directory | Where-Object { $_.FullName -ne $destino -and (Tem-Memoria $_.FullName) } |
        Sort-Object { (Get-Item -LiteralPath (Join-Path $_.FullName "scripts\.data\leonida_viva.json")).LastWriteTime } | Select-Object -Last 1
    if ($antes) {
        $dadosAntes = Join-Path $antes.FullName "scripts\.data"
        $dadosAgora = Join-Path $destino "scripts\.data"
        New-Item -ItemType Directory -Force (Join-Path $dadosAgora "leonida_copias") | Out-Null
        foreach ($sub in "", "leonida_copias") {
            $de = Join-Path $dadosAntes $sub
            if (Test-Path -LiteralPath $de) {
                Get-ChildItem -LiteralPath $de -Filter "leonida_*.json" -File | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $dadosAgora $sub) -Force }
            }
        }
        $ini = Join-Path $antes.FullName "plugins\LeonidaMotor.ini"
        $iniNovo = Join-Path $destino "plugins\LeonidaMotor.ini"
        if ((Test-Path -LiteralPath $ini) -and -not (Test-Path -LiteralPath $iniNovo)) {
            New-Item -ItemType Directory -Force (Split-Path $iniNovo) | Out-Null
            Copy-Item -LiteralPath $ini -Destination $iniNovo
        }
        $trouxe = $antes.Name
    }
}

$itens = @()
$itens += Get-ChildItem $origem -Filter "leonida_*.luau" -File
$itens += Get-ChildItem (Join-Path $origem "lib") -Filter "leonida_*.luau" -File
$itens += Get-ChildItem (Join-Path $origem "leonida_viva") -Recurse -File
$lista = @()
$copiados = 0
foreach ($arq in $itens) {
    $rel = "scripts" + $arq.FullName.Substring($origem.Length)
    $para = Join-Path $destino $rel
    $dir = Split-Path $para
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    $igual = (Test-Path -LiteralPath $para) -and ((Get-FileHash -LiteralPath $para).Hash -eq (Get-FileHash -LiteralPath $arq.FullName).Hash)
    if (-not $igual) { Copy-Item -LiteralPath $arq.FullName -Destination $para -Force; $copiados++ }
    if ((Get-FileHash -LiteralPath $para).Hash -ne (Get-FileHash -LiteralPath $arq.FullName).Hash) { "ERRO ao copiar $rel"; Fim 1 }
    $lista += $rel
}
# a peca LeonidaMotor (carros com dono e volante) vai na pasta plugins; o ajuste do volante que ja existe fica como esta
$pecas = Join-Path $PSScriptRoot "plugins"
$plugins = Join-Path $destino "plugins"
foreach ($nome in @("LeonidaMotor.asi", "LeonidaMotor.ini", "LeonidaMotor-CREDITOS.txt")) {
    $de = Join-Path $pecas $nome
    $rel = "plugins\$nome"
    if (-not (Test-Path -LiteralPath $de)) { "ERRO: falta $rel ao lado deste arquivo."; Fim 1 }
    if (-not (Test-Path $plugins)) { New-Item -ItemType Directory -Force $plugins | Out-Null }
    $para = Join-Path $plugins $nome
    $lista += $rel
    if ($nome -like "*.ini" -and (Test-Path -LiteralPath $para)) { continue }
    $igual = (Test-Path -LiteralPath $para) -and ((Get-FileHash -LiteralPath $para).Hash -eq (Get-FileHash -LiteralPath $de).Hash)
    if (-not $igual) { Copy-Item -LiteralPath $de -Destination $para -Force; $copiados++ }
    if ((Get-FileHash -LiteralPath $para).Hash -ne (Get-FileHash -LiteralPath $de).Hash) { "ERRO ao copiar $rel"; Fim 1 }
}
# arquivos que uma versao antiga do mod deixou e esta nao usa mais
$registro = Join-Path $destino ".leonida-viva-instalacao.json"
$antigos = 0
if (Test-Path $registro) {
    $antes = (Get-Content $registro -Raw | ConvertFrom-Json).arquivos
    foreach ($rel in $antes) {
        if (($rel -like "scripts*leonida_*" -or $rel -like "plugins\LeonidaMotor*") -and $lista -notcontains $rel) {
            $p = Join-Path $destino $rel
            if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force; $antigos++ }
        }
    }
}
@{ versao = "2.1"; data = (Get-Date -Format "yyyy-MM-dd HH:mm"); arquivos = $lista } | ConvertTo-Json | Set-Content $registro -Encoding UTF8
"Leonida Viva 2.1 instalado em: $destino"
if ($trouxe) { "O que o mod ja tinha guardado veio da versao $trouxe do launcher." }
"Arquivos conferidos: $($lista.Count) | copiados agora: $copiados | antigos removidos: $antigos"
Fim 0
