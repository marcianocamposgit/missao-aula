[CmdletBinding()]
param(
    [string]$RootPath = "C:\OpenBoard\MissaoAula",

    [string]$Matematica,
    [string]$Interpretacao,

    [int]$TimerMinutes = 10,

    [switch]$Interactive
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$templateDir = Join-Path $RootPath "templates"
$outputFile  = Join-Path $RootPath "src\data\aula-padrao.json"

# ── Listar templates disponíveis ──
function Show-Templates {
    Write-Host ""
    Write-Host "Templates disponiveis em: $templateDir" -ForegroundColor Cyan
    $templates = Get-ChildItem -Path $templateDir -Filter "*.json" -File
    if ($templates.Count -eq 0) {
        Write-Host "  (nenhum template encontrado)" -ForegroundColor Yellow
        return @()
    }
    foreach ($t in $templates) {
        $json = Get-Content -LiteralPath $t.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
        Write-Host "  [$($t.Name)] $($json.title) — $($json.steps.Count) passos" -ForegroundColor White
    }
    return $templates
}

# ── Carregar template por path ──
function Load-Template {
    param([string]$FilePath)
    if (-not (Test-Path -LiteralPath $FilePath)) {
        throw "Template nao encontrado: $FilePath"
    }
    $json = Get-Content -LiteralPath $FilePath -Raw -Encoding UTF8 | ConvertFrom-Json
    return $json
}

# ── Modo interativo ──
if ($Interactive) {
    Write-Host "============================================" -ForegroundColor Cyan
    Write-Host "  New-Aula — Gerador de Aula Interativo" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan

    $templates = Show-Templates
    if ($templates.Count -eq 0) { return }

    Write-Host ""
    $matFile = Read-Host "Template de Matematica (nome do arquivo, ou ENTER para pular)"
    $txtFile = Read-Host "Template de Interpretacao (nome do arquivo, ou ENTER para pular)"

    if ($matFile) { $Matematica = Join-Path $templateDir $matFile }
    if ($txtFile) { $Interpretacao = Join-Path $templateDir $txtFile }

    $timerInput = Read-Host "Timer em minutos (ENTER para $TimerMinutes)"
    if ($timerInput) { $TimerMinutes = [int]$timerInput }
}

# ── Validar que pelo menos um template foi informado ──
if (-not $Matematica -and -not $Interpretacao) {
    Write-Host ""
    Show-Templates | Out-Null
    Write-Host ""
    throw "Informe pelo menos um template:`n  -Matematica 'templates\aula-matematica.json'`n  -Interpretacao 'templates\aula-interpretacao.json'`n  -Interactive (modo guiado)"
}

# ── Montar blocos ──
$blocks = @()

if ($Matematica) {
    $matPath = if ([System.IO.Path]::IsPathRooted($Matematica)) { $Matematica } else { Join-Path $RootPath $Matematica }
    $matBlock = Load-Template $matPath
    $blocks += $matBlock
    Write-Host "[BLOCO] Matematica: '$($matBlock.title)' ($($matBlock.steps.Count) passos)" -ForegroundColor Green
}

if ($Interpretacao) {
    $txtPath = if ([System.IO.Path]::IsPathRooted($Interpretacao)) { $Interpretacao } else { Join-Path $RootPath $Interpretacao }
    $txtBlock = Load-Template $txtPath
    $blocks += $txtBlock
    Write-Host "[BLOCO] Interpretacao: '$($txtBlock.title)' ($($txtBlock.steps.Count) passos)" -ForegroundColor Green
}

# ── Montar JSON final ──
$aula = @{
    timerMinutes = $TimerMinutes
    blocks       = $blocks
}

# ── Backup do anterior ──
if (Test-Path -LiteralPath $outputFile) {
    $backupName = "aula-padrao_backup_" + (Get-Date -Format "yyyyMMdd_HHmmss") + ".json"
    $backupPath = Join-Path (Split-Path $outputFile -Parent) $backupName
    Copy-Item -LiteralPath $outputFile -Destination $backupPath -Force
    Write-Host "[BACKUP] Aula anterior salva: $backupName" -ForegroundColor DarkGray
}

# ── Salvar ──
$jsonOutput = $aula | ConvertTo-Json -Depth 10
[System.IO.File]::WriteAllText($outputFile, $jsonOutput, [System.Text.UTF8Encoding]::new($false))

Write-Host ""
Write-Host "[OK] Aula gerada: $outputFile" -ForegroundColor Green
Write-Host "[>>] Execute .\scripts\Build-Widget.ps1 para atualizar o widget." -ForegroundColor Yellow