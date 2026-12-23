[CmdletBinding()]
param(
    [string]$RootPath = "C:\OpenBoard\MissaoAula",

    [ValidateSet("auto", "user", "system")]
    [string]$Target = "auto"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ── Path do .wgt ──
$wgtFile = Join-Path $RootPath "dist\MissaoAula.wgt"

if (-not (Test-Path -LiteralPath $wgtFile)) {
    throw "Artefato nao encontrado: $wgtFile`nExecute antes: .\scripts\Build-Widget.ps1"
}

# ── Detectar caminhos de deploy do OpenBoard ──
$deployPaths = @{
    user   = $null
    system = $null
}

if ($env:OS -match "Windows") {
    $deployPaths.user   = Join-Path $env:LOCALAPPDATA "OpenBoard\interactive content"
    $deployPaths.system = "C:\Program Files\OpenBoard\library\interactivities"
} elseif ($IsMacOS) {
    $deployPaths.user   = Join-Path $HOME ".local/share/OpenBoard/interactive content"
    $deployPaths.system = "/Applications/OpenBoard.app/Contents/Resources/library/interactivities"
} else {
    # Linux
    $deployPaths.user   = Join-Path $HOME ".local/share/OpenBoard/interactive content"
    $deployPaths.system = "/usr/share/openboard/library/interactivities"
}

# ── Escolher destino ──
$destPath = $null

if ($Target -eq "auto") {
    # Tenta user primeiro, depois system
    if (Test-Path -LiteralPath $deployPaths.user) {
        $destPath = $deployPaths.user
        $Target = "user"
    } elseif (Test-Path -LiteralPath $deployPaths.system) {
        $destPath = $deployPaths.system
        $Target = "system"
    } else {
        # Nenhum encontrado — cria na pasta do usuário
        $destPath = $deployPaths.user
        $Target = "user"
        Write-Host "[INFO] Pasta de interatividades nao encontrada. Criando em: $destPath" -ForegroundColor Yellow
        New-Item -ItemType Directory -Path $destPath -Force | Out-Null
    }
} else {
    $destPath = $deployPaths[$Target]
    if (-not (Test-Path -LiteralPath $destPath)) {
        throw "Pasta de deploy ($Target) nao encontrada: $destPath"
    }
}

Write-Host "[DEST] Alvo: $Target -> $destPath" -ForegroundColor Cyan

# ── Verificar permissão de escrita (system pode precisar de admin) ──
if ($Target -eq "system") {
    $isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )
    if (-not $isAdmin) {
        throw "Deploy em 'system' requer executar o PowerShell como Administrador."
    }
}

# ── Copiar .wgt ──
$destFile = Join-Path $destPath "MissaoAula.wgt"

if (Test-Path -LiteralPath $destFile) {
    $existing = (Get-Item -LiteralPath $destFile).Length
    $new      = (Get-Item -LiteralPath $wgtFile).Length
    Write-Host "[UPDATE] Substituindo versao anterior ($existing bytes -> $new bytes)" -ForegroundColor DarkGray
}

Copy-Item -LiteralPath $wgtFile -Destination $destFile -Force

# ── Verificação final ──
if (Test-Path -LiteralPath $destFile) {
    $sizeKB = [math]::Round((Get-Item -LiteralPath $destFile).Length / 1024, 1)
    Write-Host ""
    Write-Host "[OK] Deploy concluido: $destFile ($sizeKB KB)" -ForegroundColor Green
    Write-Host "[>>] Reinicie o OpenBoard e procure 'Missao de Aula' na aba Interatividades." -ForegroundColor Yellow
} else {
    throw "Falha no deploy: arquivo nao copiado para $destFile"
}