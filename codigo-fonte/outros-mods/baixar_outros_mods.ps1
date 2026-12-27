# Leonida Viva, pacote completo: traz os outros mods direto da página oficial de cada autor, um por um, só com o seu sim.
# Nada deles vem dentro deste pacote. Cada arquivo é conferido pela soma (SHA-256) que o GitHub publica.
#   Botão direito > Executar com o PowerShell
#   .\baixar_outros_mods.ps1 -SoMostrar                      só mostra as versões, sem baixar nada
#   .\baixar_outros_mods.ps1 -Pasta "C:\pasta\do\launcher"   outro launcher (a pasta que tem o vise.ini)
param([string]$Pasta = "", [switch]$SoMostrar, [switch]$Sim, [string]$Api = "https://api.github.com/repos")
$ErrorActionPreference = "Stop"; $ProgressPreference = "SilentlyContinue"
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
Add-Type -AssemblyName System.IO.Compression.FileSystem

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
    "Não achei um launcher com o VISE. Abra o PowerShell nesta pasta e use:  .\baixar_outros_mods.ps1 -Pasta ""C:\pasta\do\launcher""  (a que tem o vise.ini)"
    Fim 1
}

$mods = @(
    @{ nome = "Native First Person"; repo = "0xAuro/NativeFirstPerson"; arq = '^NativeFirstPerson.*\.zip$'; lic = "GPL-3.0"; faz = "primeira pessoa de verdade, a pé e no carro"; de = ""; para = "plugins"; so = '\.(asi|ini)$'; test = "v0.6.1" }
    @{ nome = "Open All Interiors"; repo = "AvixWinner/open-all-interiors"; arq = '^open-all-interiors.*\.zip$'; lic = "GPL-3.0"; faz = "abre os prédios fechados; os moradores do Leonida Viva usam essas portas"; de = "scripts"; para = "scripts"; so = '.'; test = "v1" }
    @{ nome = "Hair Control"; repo = "Vausito/hair-control"; arq = '^Hair-Control.*\.zip$'; lic = "MIT"; faz = "cabelo solto ou preso de Jason e Lucia"; de = "plugins"; para = "plugins"; so = '.'; test = "v1.0.0" }
    @{ nome = "Surfnida"; repo = "xuzxultue/Surfnida"; arq = '^Surfnida.*\.zip$'; lic = "MIT"; faz = "surfe de verdade nas ondas"; autor = $true; test = "v0.81" }
    @{ nome = "Real Florida Overhaul"; repo = "ZBGC/Real-Florida-Overhaul"; arq = '^Real-Florida-Overhaul-v.*\.zip$'; lic = "MIT nos scripts"; faz = "nomes, marcas e lugares reais; o Leonida Viva passa a usar os mesmos nomes"; autor = $true; test = "v3.0.0" }
    @{ nome = "Vice Living"; repo = "pictoe/vice-living"; arq = '^ViceLiving\.zip$'; lic = "sem licença aberta"; faz = "casas, móveis, carros e negócios"; autor = $true; test = "v1.20" }
    @{ nome = "GTA 6 Custom Radio"; repo = "kunaiss/GTA-6-Custom-Radio-Station"; arq = '^GTA6-Custom-Radio\.zip$'; lic = "GPL-3.0"; faz = "a sua música numa rádio do jogo"; autor = $true; test = "v2.0.2" }
    @{ nome = "ViceHook"; repo = "0x000NULL/vicehook"; arq = '^ViceHook-.*windows-x64\.zip$'; lic = "MIT"; faz = "só para quem tem volante: o WheelBridge precisa dele"; autor = $true; test = "" }
    @{ nome = "WheelBridge"; repo = "maruyamajin/wheel-bridge"; arq = '^WheelBridge-.*\.zip$'; lic = "GPL-3.0"; faz = "só para quem tem volante, como o Logitech G29"; autor = $true; test = "0.9.3-beta" }
    @{ nome = "Sorry Officer"; repo = "keiranross/SorryOfficer"; arq = '^sorryofficer\.luau$'; lic = "GPL-3.0"; faz = "a polícia para você por velocidade e sinal vermelho"; de = ""; para = "scripts"; so = '.'; test = ""
       aviso = "a versão atual ainda não foi testada junto. Uma versão antiga deixava viaturas demais na cidade, e as equipes do Leonida Viva paravam de aparecer. As multas saem do seu dinheiro no jogo (dá para desligar: pay_tickets = false no arquivo)." }
)
if (-not $SoMostrar -and (Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(victory-suspect|vodka|vodka-launcher)$' })) { "Feche o jogo e o launcher antes."; Fim 1 }
"Launcher: $launcher"
$guarda = Join-Path $PSScriptRoot "baixados"; $copias = Join-Path $guarda ("copias-" + (Get-Date -Format "yyyyMMdd-HHmmss")); $lista = Join-Path $guarda "instalados.txt"
$feitos = @(); $abrir = @(); $falhas = @()
foreach ($m in $mods) {
    ""; "== $($m.nome): $($m.faz)"; "   https://github.com/$($m.repo) | licença: $($m.lic)"
    try {
        $r = Invoke-RestMethod -Uri "$Api/$($m.repo)/releases/latest" -Headers @{ "User-Agent" = "leonida-viva-pacote" } -UseBasicParsing
        if ($r -is [string]) { $r = $r | ConvertFrom-Json }
        $a = @($r.assets | Where-Object { $_.name -match $m.arq })[0]
        if (-not $a) { "   Não achei o arquivo na última versão. Baixe pela página."; $falhas += $m.nome; continue }
        "   versão $($r.tag_name): $($a.name), {0:N1} MB" -f ($a.size / 1MB)
        if ($m.test -and $m.test -ne $r.tag_name) { "   testado junto com o Leonida Viva na versão $($m.test); a atual ainda não" }
        if ($m.aviso) { "   ATENÇÃO: $($m.aviso)" }
        if ($SoMostrar) { continue }
        if (-not $Sim -and (Read-Host "   Baixar da página do autor? (S/N)") -notmatch '^\s*[sSyY]') { "   Pulado."; continue }
        New-Item -ItemType Directory -Force $guarda | Out-Null
        $zip = Join-Path $guarda $a.name; $soma = ([string]$a.digest) -replace '^sha256:', ''
        if (-not ($soma -and (Test-Path -LiteralPath $zip) -and (Get-FileHash -LiteralPath $zip).Hash -eq $soma)) {
            "   Baixando... (arquivo grande demora; não feche a janela)"
            $curl = Join-Path $env:SystemRoot "System32\curl.exe"
            if (Test-Path -LiteralPath $curl) { & $curl -L --fail --progress-bar -o $zip ([string]$a.browser_download_url); if ($LASTEXITCODE -ne 0) { throw "o download falhou. Confira a internet e tente de novo." } }
            else { (New-Object Net.WebClient).DownloadFile([string]$a.browser_download_url, $zip) }
        }
        if (-not $soma) { "   A página não informa a soma deste arquivo: não deu para conferir." }
        elseif ((Get-FileHash -LiteralPath $zip).Hash -ne $soma) { Remove-Item -LiteralPath $zip -Force; throw "o arquivo chegou diferente do original. Apaguei; tente de novo." }
        else { "   Conferido: igual ao da página." }
        $dir = $zip
        if ($a.name -like "*.zip") {
            $dir = Join-Path $guarda ([IO.Path]::GetFileNameWithoutExtension($a.name))
            if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
            [IO.Compression.ZipFile]::ExtractToDirectory($zip, $dir)
        }
        if ($m.autor) { "   Pronto em: $dir"; "   Este tem instalador próprio: siga o LEIA-ME do autor."; $abrir += "$($m.nome): $dir"; continue }
        $arqs = @(); $base = $guarda
        if ($dir -eq $zip) { $arqs = @(Get-Item -LiteralPath $zip) }
        else {
            $base = $dir
            if ($m.de) { $base = (Get-ChildItem -LiteralPath $dir -Recurse -Directory | Where-Object { $_.Name -eq $m.de } | Sort-Object { $_.FullName.Length } | Select-Object -First 1).FullName; if (-not $base) { throw "o pacote do autor mudou de formato. Instale pelo LEIA-ME dele." } }
            $arqs = @(Get-ChildItem -LiteralPath $base -Recurse -File | Where-Object { $_.Name -match $m.so })
        }
        if ($m.para -eq "scripts") {
            $ja = @(Get-ChildItem -LiteralPath (Join-Path $launcher "scripts") -Filter *.luau -File -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
            $novos = @($arqs | Where-Object { $_.Extension -eq ".luau" -and $_.DirectoryName -eq $base -and $ja -notcontains $_.Name }).Count
            if ($ja.Count + $novos -gt 32) { throw "o VISE aceita 32 arquivos .luau na pasta scripts, e com este passaria. Tire algum antes." }
        }
        foreach ($f in $arqs) {
            $rel = Join-Path $m.para $f.FullName.Substring($base.Length + 1); $q = Join-Path $launcher $rel
            if (Test-Path -LiteralPath $q) {
                if ($f.Extension -eq ".ini") { "   mantive o seu $rel"; continue }
                $c = Join-Path $copias $rel; New-Item -ItemType Directory -Force (Split-Path $c) | Out-Null; Copy-Item -LiteralPath $q -Destination $c -Force
            }
            New-Item -ItemType Directory -Force (Split-Path $q) | Out-Null; Copy-Item -LiteralPath $f.FullName -Destination $q -Force
            if ((Get-FileHash -LiteralPath $q).Hash -ne (Get-FileHash -LiteralPath $f.FullName).Hash) { throw "a cópia de $rel saiu diferente." }
            Add-Content -LiteralPath $lista -Value $rel -Encoding UTF8
        }
        "   Instalado."; $feitos += "$($m.nome) $($r.tag_name)"
    } catch { "   Não deu: $($_.Exception.Message)"; $falhas += $m.nome }
}
""; "Instalados: " + $(if ($feitos) { $feitos -join ", " } else { "nenhum" })
if ($abrir) { "Falta rodar o instalador do autor:"; $abrir | ForEach-Object { "  $_" }; if (-not $Sim) { Start-Process explorer.exe "`"$guarda`"" } }
if ($falhas) { "Sem sucesso: " + ($falhas -join ", ") }
if (-not $SoMostrar -and ($abrir -match "Real Florida|Surfnida")) { "Depois de instalar o Real Florida ou o Surfnida, rode o ajustes_outros_mods.ps1." }
Fim 0
