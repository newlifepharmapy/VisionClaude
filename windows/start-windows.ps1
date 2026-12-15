# VisionClaude - inicia o Claude Code com o canal dos oculos (equivalente ao start.sh).
# Rode da pasta do projeto:
#   powershell -ExecutionPolicy Bypass -File .\windows\start-windows.ps1
# As aprovacoes continuam ligadas: so as respostas do VisionClaude sao pre-aprovadas.

$ErrorActionPreference = 'Stop'

$Repo    = Split-Path -Parent $PSScriptRoot
$Session = Join-Path $Repo 'session'

if (-not (Test-Path (Join-Path $Session '.mcp.json'))) {
    Write-Host 'Rode primeiro: powershell -ExecutionPolicy Bypass -File .\windows\setup-windows.ps1' -ForegroundColor Red
    exit 1
}
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    Write-Host 'Claude Code nao encontrado. Instale com: irm https://claude.ai/install.ps1 | iex' -ForegroundColor Red
    exit 1
}

# Pede ao Windows para nao suspender por inatividade enquanto a sessao roda
# (equivalente ao "caffeinate" do Mac). Se falhar, a sessao roda do mesmo jeito.
$keepAwake = $false
try {
    Add-Type -Namespace VisionClaude -Name Power -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);'
    # ES_CONTINUOUS (0x80000000) + ES_SYSTEM_REQUIRED (0x00000001)
    [VisionClaude.Power]::SetThreadExecutionState([uint32]2147483649) | Out-Null
    $keepAwake = $true
} catch {
    Write-Host 'Aviso: nao consegui bloquear a suspensao. Ajuste em Configuracoes > Sistema > Energia.' -ForegroundColor Yellow
}

Write-Host ''
Write-Host 'Iniciando o Claude Code. Aceite o aviso de canal de desenvolvimento (Enter).' -ForegroundColor Cyan
Write-Host 'Se o Windows perguntar sobre o firewall, permita o bun em redes PRIVADAS.'
Write-Host 'Painel com IP e token: http://localhost:18790'
Write-Host ''

Push-Location $Session
try {
    & claude --dangerously-load-development-channels 'server:visionclaude' @args
} finally {
    Pop-Location
    if ($keepAwake) {
        # ES_CONTINUOUS sozinho devolve o comportamento normal de energia.
        [VisionClaude.Power]::SetThreadExecutionState([uint32]2147483648) | Out-Null
    }
}
