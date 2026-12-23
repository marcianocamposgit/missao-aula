[CmdletBinding()]
param(
    [string]$RootPath = "C:\OpenBoard\MissaoAula"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$wgtFile = Join-Path $RootPath "dist\MissaoAula.wgt"
$errors  = @()
$warnings = @()

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  Validate-Widget - MissaoAula" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# -- 1. Verificar se o .wgt existe --
if (-not (Test-Path -LiteralPath $wgtFile)) {
    throw "Artefato nao encontrado: $wgtFile`nExecute antes: .\scripts\Build-Widget.ps1"
}

$sizeKB = [math]::Round((Get-Item -LiteralPath $wgtFile).Length / 1024, 1)
Write-Host "[FILE] $wgtFile - $sizeKB KB" -ForegroundColor White

# -- 2. Extrair .wgt em pasta temporaria --
$extractDir = Join-Path $env:TEMP ("MissaoAula_validate_" + [guid]::NewGuid().ToString("N"))

try {
    $tempZip = "$extractDir.zip"
    Copy-Item -LiteralPath $wgtFile -Destination $tempZip -Force
    Expand-Archive -LiteralPath $tempZip -DestinationPath $extractDir -Force
    Remove-Item -LiteralPath $tempZip -Force

    # -- 3. Verificar arquivos obrigatorios --
    Write-Host ""
    Write-Host "[TEST] Arquivos obrigatorios:" -ForegroundColor Cyan

    $requiredFiles = @(
        @{ Path = "config.xml";  Desc = "Manifesto W3C Widget" },
        @{ Path = "index.html";  Desc = "Interface do HUD" },
        @{ Path = "icon.png";    Desc = "Icone na raiz - OpenBoard" }
    )

    foreach ($req in $requiredFiles) {
        $filePath = Join-Path $extractDir $req.Path
        if (Test-Path -LiteralPath $filePath) {
            $fSize = (Get-Item -LiteralPath $filePath).Length
            Write-Host "  [OK] $($req.Path) - $fSize bytes - $($req.Desc)" -ForegroundColor Green
        } else {
            $errors += "Arquivo obrigatorio ausente: $($req.Path)"
            Write-Host "  [ERRO] $($req.Path) - $($req.Desc)" -ForegroundColor Red
        }
    }

    # -- 4. Verificar arquivos opcionais --
    Write-Host ""
    Write-Host "[TEST] Arquivos opcionais:" -ForegroundColor Cyan

    $optionalFiles = @(
        @{ Path = "assets\icon.png";       Desc = "Icone em assets - organizado" },
        @{ Path = "data\aula-padrao.json"; Desc = "Configuracao da aula atual" }
    )

    foreach ($opt in $optionalFiles) {
        $filePath = Join-Path $extractDir $opt.Path
        if (Test-Path -LiteralPath $filePath) {
            Write-Host "  [OK] $($opt.Path) - $($opt.Desc)" -ForegroundColor Green
        } else {
            $warnings += "Arquivo opcional ausente: $($opt.Path)"
            Write-Host "  [--] $($opt.Path) - $($opt.Desc)" -ForegroundColor DarkGray
        }
    }

    # -- 5. Validar config.xml --
    Write-Host ""
    Write-Host "[TEST] Validacao do config.xml:" -ForegroundColor Cyan

    $configPath = Join-Path $extractDir "config.xml"
    if (Test-Path -LiteralPath $configPath) {
        try {
            [xml]$xml = Get-Content -LiteralPath $configPath -Encoding UTF8

            # Elemento raiz
            $rootName = $xml.DocumentElement.LocalName
            if ($rootName -ne "widget") {
                $errors += "config.xml: elemento raiz deve ser widget, encontrado $rootName"
                Write-Host "  [ERRO] Elemento raiz: $rootName - esperado: widget" -ForegroundColor Red
            } else {
                Write-Host "  [OK] Elemento raiz: widget" -ForegroundColor Green
            }

            # Namespace
            $ns = $xml.DocumentElement.NamespaceURI
            if ($ns -ne "http://www.w3.org/ns/widgets") {
                $warnings += "config.xml: namespace diferente do padrao W3C - $ns"
                Write-Host "  [WARN] Namespace: $ns" -ForegroundColor Yellow
            } else {
                Write-Host "  [OK] Namespace: W3C Widgets" -ForegroundColor Green
            }

            # Nome
            $name = $xml.widget.name
            if (-not $name) {
                $errors += "config.xml: elemento name ausente"
                Write-Host "  [ERRO] name ausente" -ForegroundColor Red
            } else {
                Write-Host "  [OK] name: '$name'" -ForegroundColor Green
            }

            # Content src
            $contentSrc = $xml.widget.content.src
            if (-not $contentSrc) {
                $errors += "config.xml: elemento content src ausente"
                Write-Host "  [ERRO] content src ausente" -ForegroundColor Red
            } else {
                $contentFile = Join-Path $extractDir $contentSrc
                if (Test-Path -LiteralPath $contentFile) {
                    Write-Host "  [OK] content src='$contentSrc' - arquivo encontrado" -ForegroundColor Green
                } else {
                    $errors += "config.xml: content src='$contentSrc' aponta para arquivo inexistente"
                    Write-Host "  [ERRO] content src='$contentSrc' - arquivo NAO encontrado" -ForegroundColor Red
                }
            }

            # Dimensoes
            $width  = $xml.widget.width
            $height = $xml.widget.height
            if ($width -and $height) {
                Write-Host "  [OK] Dimensoes: ${width}x${height}" -ForegroundColor Green
            } else {
                $warnings += "config.xml: width/height nao definidos"
                Write-Host "  [WARN] Dimensoes nao definidas" -ForegroundColor Yellow
            }
        }
        catch {
            $errors += "config.xml: XML malformado - $($_.Exception.Message)"
            Write-Host "  [ERRO] XML malformado: $($_.Exception.Message)" -ForegroundColor Red
        }
    }

    # -- 6. Validar index.html --
    Write-Host ""
    Write-Host "[TEST] Validacao do index.html:" -ForegroundColor Cyan

    $indexPath = Join-Path $extractDir "index.html"
    if (Test-Path -LiteralPath $indexPath) {
        $htmlContent = Get-Content -LiteralPath $indexPath -Raw -Encoding UTF8
        $htmlSize    = $htmlContent.Length

        if ($htmlContent -match '<!DOCTYPE\s+html') {
            Write-Host "  [OK] DOCTYPE presente" -ForegroundColor Green
        } else {
            $warnings += "index.html: DOCTYPE ausente"
            Write-Host "  [WARN] DOCTYPE ausente" -ForegroundColor Yellow
        }

        if ($htmlContent -match 'charset\s*=\s*["\x27]?UTF-8') {
            Write-Host "  [OK] charset UTF-8 declarado" -ForegroundColor Green
        } else {
            $warnings += "index.html: charset UTF-8 nao declarado"
            Write-Host "  [WARN] charset UTF-8 nao declarado" -ForegroundColor Yellow
        }

        if ($htmlContent -match 'sankore') {
            Write-Host "  [OK] Referencia a window.sankore encontrada" -ForegroundColor Green
        } else {
            $warnings += "index.html: sem referencia a window.sankore"
            Write-Host "  [WARN] Sem referencia a window.sankore" -ForegroundColor Yellow
        }

        Write-Host "  [OK] Tamanho: $htmlSize caracteres" -ForegroundColor Green
    }

    # -- 7. Validar aula-padrao.json --
    $jsonPath = Join-Path $extractDir "data\aula-padrao.json"
    if (Test-Path -LiteralPath $jsonPath) {
        Write-Host ""
        Write-Host "[TEST] Validacao do aula-padrao.json:" -ForegroundColor Cyan

        try {
            $jsonContent = Get-Content -LiteralPath $jsonPath -Raw -Encoding UTF8
            $aula = $jsonContent | ConvertFrom-Json

            if ($aula.timerMinutes) {
                Write-Host "  [OK] timerMinutes: $($aula.timerMinutes)" -ForegroundColor Green
            } else {
                $warnings += "aula-padrao.json: timerMinutes ausente"
                Write-Host "  [WARN] timerMinutes ausente" -ForegroundColor Yellow
            }

            if ($aula.blocks -and $aula.blocks.Count -gt 0) {
                Write-Host "  [OK] Blocos definidos: $($aula.blocks.Count)" -ForegroundColor Green
                foreach ($block in $aula.blocks) {
                    $stepCount = 0
                    if ($block.steps) { $stepCount = $block.steps.Count }
                    Write-Host "       - $($block.id): '$($block.title)' - $stepCount passos" -ForegroundColor White
                }
            } else {
                $warnings += "aula-padrao.json: nenhum bloco definido"
                Write-Host "  [WARN] Nenhum bloco definido" -ForegroundColor Yellow
            }
        }
        catch {
            $errors += "aula-padrao.json: JSON invalido - $($_.Exception.Message)"
            Write-Host "  [ERRO] JSON invalido: $($_.Exception.Message)" -ForegroundColor Red
        }
    }

}
finally {
    if (Test-Path -LiteralPath $extractDir) {
        Remove-Item -LiteralPath $extractDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# -- 8. Relatorio final --
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan

if ($errors.Count -eq 0 -and $warnings.Count -eq 0) {
    Write-Host "[OK] Widget valido - 0 erros, 0 avisos" -ForegroundColor Green
} elseif ($errors.Count -eq 0) {
    Write-Host "[OK] Widget valido - 0 erros, $($warnings.Count) aviso(s)" -ForegroundColor Yellow
    $warnings | ForEach-Object { Write-Host "     WARN: $_" -ForegroundColor Yellow }
} else {
    Write-Host "[FALHA] $($errors.Count) erro(s), $($warnings.Count) aviso(s)" -ForegroundColor Red
    $errors   | ForEach-Object { Write-Host "     ERRO: $_" -ForegroundColor Red }
    $warnings | ForEach-Object { Write-Host "     WARN: $_" -ForegroundColor Yellow }
    throw "Validacao falhou com $($errors.Count) erro(s)."
}

Write-Host "============================================" -ForegroundColor Cyan