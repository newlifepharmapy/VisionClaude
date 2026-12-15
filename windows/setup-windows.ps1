# VisionClaude - preparacao do servidor no Windows (equivalente a parte 4 do setup.sh).
# Rode da pasta do projeto:
#   powershell -ExecutionPolicy Bypass -File .\windows\setup-windows.ps1
# Pode rodar de novo quando quiser. Nao precisa de administrador.

$ErrorActionPreference = 'Stop'

$Repo    = Split-Path -Parent $PSScriptRoot
$Channel = Join-Path $Repo 'ClaudeVision\channel'
$Session = Join-Path $Repo 'session'

function Write-Utf8NoBom([string]$Path, [string]$Text) {
    # Sem BOM: JSON com BOM pode nao ser lido.
    [System.IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

Write-Host ''
Write-Host 'VisionClaude - preparacao no Windows' -ForegroundColor Cyan
Write-Host ''

# 1. Ferramentas
Write-Host '1/3  Conferindo ferramentas'
$bun = Get-Command bun -ErrorAction SilentlyContinue
if (-not $bun) {
    Write-Host '  X Bun nao encontrado. Instale e abra um PowerShell novo:' -ForegroundColor Red
    Write-Host '      powershell -c "irm bun.sh/install.ps1 | iex"'
    exit 1
}
$BunPath = $bun.Source
Write-Host ("  OK Bun " + (& $BunPath --version))

$claude = Get-Command claude -ErrorAction SilentlyContinue
if (-not $claude) {
    Write-Host '  ! Claude Code nao encontrado. Instale, abra um PowerShell novo e rode "claude" uma vez para entrar na conta:' -ForegroundColor Yellow
    Write-Host '      irm https://claude.ai/install.ps1 | iex'
} else {
    Write-Host ("  OK Claude Code " + (& $claude.Source --version))
}

# 2. Dependencias do servidor de canal
Write-Host '2/3  Instalando dependencias do servidor'
Push-Location $Channel
try {
    & $BunPath install --frozen-lockfile
    if ($LASTEXITCODE -ne 0) { throw 'bun install falhou.' }
} finally {
    Pop-Location
}
Write-Host '  OK dependencias instaladas'

# 3. Pasta de sessao do Claude Code
Write-Host '3/3  Criando a pasta session\'
New-Item -ItemType Directory -Force -Path (Join-Path $Session '.claude') | Out-Null

$mcp = @{
    mcpServers = @{
        visionclaude = @{
            command = $BunPath
            args    = @('run', (Join-Path $Channel 'server.ts'))
            # O servidor tenta abrir o painel com o comando "open" (so existe no macOS).
            env     = @{ VISIONCLAUDE_NO_BROWSER = '1' }
        }
    }
}
Write-Utf8NoBom (Join-Path $Session '.mcp.json') ($mcp | ConvertTo-Json -Depth 6)

# So as ferramentas de resposta do VisionClaude ficam pre-aprovadas.
# Qualquer outra acao continua pedindo sua aprovacao no terminal.
$settings = @'
{
  "enabledMcpjsonServers": ["visionclaude"],
  "permissions": {
    "allow": [
      "mcp__visionclaude__reply",
      "mcp__visionclaude__edit_message",
      "Read(~/.claude/channels/visionclaude/**)"
    ]
  }
}
'@
Write-Utf8NoBom (Join-Path $Session '.claude\settings.local.json') $settings

$claudeMd = Join-Path $Session 'CLAUDE.md'
if (-not (Test-Path $claudeMd)) {
    Copy-Item (Join-Path $Repo 'ClaudeVision\session-template\CLAUDE.md') $claudeMd
}
Write-Host '  OK pasta session\ pronta'

Write-Host ''
Write-Host 'Pronto. Proximo passo:' -ForegroundColor Cyan
Write-Host '  powershell -ExecutionPolicy Bypass -File .\windows\start-windows.ps1'
Write-Host '  Depois abra http://localhost:18790 para ver o IP e o token.'
Write-Host ''
