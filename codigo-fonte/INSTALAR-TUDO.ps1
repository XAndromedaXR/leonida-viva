# Leonida Viva 2.1, pacote completo.  Botão direito neste arquivo > Executar com o PowerShell
# 1) instala o Leonida Viva   2) mostra os outros mods, um por um, e baixa da página do autor só os que você quiser
# Outro launcher:  powershell -ExecutionPolicy Bypass -File .\INSTALAR-TUDO.ps1 -Pasta "C:\pasta\do\launcher"   (a que tem o vise.ini)
param([string]$Pasta = "", [switch]$SoLeonida)
$ErrorActionPreference = "Stop"
function Fim([int]$codigo) {
    try { # aberto com o botao direito: segura a janela para dar tempo de ler
        $pai = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID").ParentProcessId
        if ((Get-Process -Id $pai -ErrorAction Stop).ProcessName -eq "explorer") { Read-Host "Aperte Enter para fechar" | Out-Null }
    } catch {}
    exit $codigo
}
trap { "ERRO: $_"; Fim 1 }

$base = "-NoProfile", "-ExecutionPolicy", "Bypass", "-File"
$extra = @(); if ($Pasta) { $extra = @("-Pasta", $Pasta.TrimEnd("\")) }
""; "=== 1 de 2: Leonida Viva"
& powershell.exe @base (Join-Path $PSScriptRoot "1-leonida-viva\instalar.ps1") @extra
if ($LASTEXITCODE -ne 0) { ""; "O Leonida Viva não foi instalado. Veja o motivo acima."; Fim 1 }
if ($SoLeonida) { Fim 0 }
""; "=== 2 de 2: outros mods (opcionais). Responda S nos que quiser e N nos que não quiser."
& powershell.exe @base (Join-Path $PSScriptRoot "2-outros-mods\baixar_outros_mods.ps1") @extra
$parou = $LASTEXITCODE -ne 0
""; "O Leonida Viva está instalado. Abra o jogo: no celular aparecem os apps Tempo e Notícias."
if ($parou) { "A parte dos outros mods não terminou. Veja o motivo acima e rode de novo o 2-outros-mods\baixar_outros_mods.ps1."; Fim 1 }
Fim 0
