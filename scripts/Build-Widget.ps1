[CmdletBinding()]
param(
    [string]$RootPath = "C:\OpenBoard\MissaoAula"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# ── Paths ──
$srcPath  = Join-Path $RootPath "src"
$distPath = Join-Path $RootPath "dist"
$wgtFile  = Join-Path $distPath "MissaoAula.wgt"

# ── Validação de arquivos obrigatórios ──
$requiredFiles = @(
    (Join-Path $srcPath "config.xml"),
    (Join-Path $srcPath "index.html"),
    (Join-Path $srcPath "assets\icon.png")
)

$missing = @()
foreach ($file in $requiredFiles) {
    if (-not (Test-Path -LiteralPath $file)) {
        $missing += $file
    }
}

if ($missing.Count -gt 0) {
    throw "Arquivos obrigatorios nao encontrados:`n$($missing -join "`n")"
}

# ── Validação do config.xml ──
[xml]$configXml = Get-Content -LiteralPath (Join-Path $srcPath "config.xml") -Encoding UTF8

if ($configXml.DocumentElement.LocalName -ne "widget") {
    throw "config.xml invalido: elemento raiz deve ser <widget>, encontrado <$($configXml.DocumentElement.LocalName)>."
}

$widgetName = $configXml.widget.name
if (-not $widgetName) {
    throw "config.xml invalido: elemento <name> nao encontrado."
}
Write-Host "[CHECK] config.xml valido: '$widgetName'" -ForegroundColor Green

# ── Garantir pasta dist ──
if (-not (Test-Path -LiteralPath $distPath)) {
    New-Item -ItemType Directory -Path $distPath -Force | Out-Null
}

# ── Coletar arquivos (exclui .gitkeep) ──
$filesToPack = Get-ChildItem -Path $srcPath -Recurse -File |
    Where-Object { $_.Name -ne '.gitkeep' }

Write-Host "[BUILD] Arquivos incluidos:" -ForegroundColor Cyan
foreach ($f in $filesToPack) {
    $relative = $f.FullName.Substring($srcPath.Length + 1)
    Write-Host "         $relative" -ForegroundColor White
}

# ── Empacotar preservando estrutura relativa ──
$stageDir = Join-Path $env:TEMP ("MissaoAula_stage_" + [guid]::NewGuid().ToString("N"))
$tempZip  = Join-Path $env:TEMP ("MissaoAula_build_" + [guid]::NewGuid().ToString("N") + ".zip")

try {
    New-Item -ItemType Directory -Path $stageDir -Force | Out-Null

    # Copiar arquivos mantendo hierarquia de pastas
    foreach ($f in $filesToPack) {
        $relative = $f.FullName.Substring($srcPath.Length + 1)
        $destFile = Join-Path $stageDir $relative
        $destParent = Split-Path -Path $destFile -Parent
        if (-not (Test-Path -LiteralPath $destParent)) {
            New-Item -ItemType Directory -Path $destParent -Force | Out-Null
        }
        Copy-Item -LiteralPath $f.FullName -Destination $destFile -Force
    }

    # Garantir icon.png na raiz do pacote (OpenBoard espera ali)
    $iconSrc  = Join-Path $stageDir "assets\icon.png"
    $iconRoot = Join-Path $stageDir "icon.png"
    if ((Test-Path -LiteralPath $iconSrc) -and -not (Test-Path -LiteralPath $iconRoot)) {
        Copy-Item -LiteralPath $iconSrc -Destination $iconRoot -Force
        Write-Host "[ICON]  Copiado assets\icon.png -> raiz do pacote" -ForegroundColor Cyan
    }

    # Compactar staging → zip temporário
    Compress-Archive -Path (Join-Path $stageDir "*") -DestinationPath $tempZip -CompressionLevel Optimal -Force

    # Limpar build anterior e mover o novo
    if (Test-Path -LiteralPath $wgtFile) {
        Remove-Item -LiteralPath $wgtFile -Force
        Write-Host "[CLEAN] Removido build anterior" -ForegroundColor DarkGray
    }
    Move-Item -LiteralPath $tempZip -Destination $wgtFile -Force
}
finally {
    # Limpeza de temporários (mesmo em caso de erro)
    if (Test-Path -LiteralPath $stageDir) {
        Remove-Item -LiteralPath $stageDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path -LiteralPath $tempZip) {
        Remove-Item -LiteralPath $tempZip -Force -ErrorAction SilentlyContinue
    }
}

# ── Verificação final ──
if (Test-Path -LiteralPath $wgtFile) {
    $size   = (Get-Item -LiteralPath $wgtFile).Length
    $sizeKB = [math]::Round($size / 1024, 1)
    Write-Host ""
    Write-Host "[OK] Build concluido: $wgtFile ($sizeKB KB)" -ForegroundColor Green
    Write-Host "[>>] Proximo passo: .\scripts\Deploy-OpenBoard.ps1" -ForegroundColor Yellow
} else {
    throw "Falha no build: $wgtFile nao foi gerado."
}