# Leonida Viva - tira o mod do launcher, usando a lista que o instalar.ps1 guardou.
# So apaga os arquivos do Leonida Viva. O VISE e os outros mods ficam.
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
$abertos = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(victory-suspect|vodka|vodka-launcher)$' }
if ($abertos) { "Feche o jogo e o launcher antes."; Fim 1 }
$pastas = @()
if ($Pasta) { $pastas += $Pasta }
else {
    $versoes = Join-Path $env:LOCALAPPDATA "VIctorySuspect\versions"
    if (Test-Path $versoes) { $pastas += (Get-ChildItem $versoes -Directory).FullName }
    $pastas += Join-Path $env:LOCALAPPDATA "VODKA"
}
$achou = $false
foreach ($v in $pastas) {
    $registro = Join-Path $v ".leonida-viva-instalacao.json"
    if (-not (Test-Path $registro)) { continue }
    $achou = $true
    $n = 0
    foreach ($rel in (Get-Content $registro -Raw | ConvertFrom-Json).arquivos) {
        if ($rel -notlike "scripts*leonida_*" -and $rel -notlike "plugins\LeonidaMotor*") { continue }
        $p = Join-Path $v $rel
        if ($rel -like "*.ini" -and (Test-Path -LiteralPath $p)) { # ajuste do volante mudado por voce: fica guardado
            $nosso = Join-Path $PSScriptRoot $rel
            if (-not (Test-Path -LiteralPath $nosso) -or (Get-FileHash -LiteralPath $p).Hash -ne (Get-FileHash -LiteralPath $nosso).Hash) { "Ficou o seu ajuste do volante: $rel"; continue }
        }
        if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force; $n++ }
    }
    $nossa = Join-Path $v "scripts\leonida_viva"
    if (Test-Path $nossa) {
        Get-ChildItem $nossa -Recurse -Directory | Sort-Object { $_.FullName.Length } -Descending | Where-Object { -not (Get-ChildItem $_.FullName -Force) } | Remove-Item -Force
        if (-not (Get-ChildItem $nossa -Force)) { Remove-Item $nossa -Force }
    }
    Remove-Item $registro -Force
    "Removido de $v ($n arquivos)."
    "O que o mod guardou (energia, casas, conhecidos) fica em scripts\.data\leonida_*.json, com a segunda copia na pasta scripts\.data\leonida_copias; pode apagar as duas a mao."
}
if (-not $achou) { "O Leonida Viva nao esta instalado em nenhum launcher conhecido." }
Fim 0
