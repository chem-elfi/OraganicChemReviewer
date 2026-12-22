#requires -Version 5.1
<#
prepare_latest_manuscript.ps1

Выбирает рукопись из manuscripts/input (явный -Path, или -Slug, или самую
свежую PDF/DOCX), запускает scripts/ingest_manuscript.py через
.venv\Scripts\python.exe, проверяет выходные файлы, кэширует результат по
SHA-256 исходника, пишет last_run.json и logs\ingest_<slug>.log и печатает
абсолютные пути:

MANUSCRIPT_DIR=...
DOCUMENT_MD=...
DOCUMENT_JSON=...
METADATA_JSON=...

ВАЖНО: сохранить этот файл в кодировке UTF-8 с BOM (требование PowerShell 5.1;
без BOM кириллица в файле превращается в кракозябры).

Исходная рукопись никогда не изменяется. Вызов по умолчанию полностью
совместим со старой версией:
  powershell -NoProfile -ExecutionPolicy Bypass -File "./scripts/prepare_latest_manuscript.ps1"
#>

[CmdletBinding()]
param(
    # Базовое имя рукописи (без расширения), например reactions-4744979.
    [string]$Slug,

    # Явный путь к PDF/DOCX (имеет приоритет над -Slug и над «самый свежий»).
    [string]$Path,

    # Переингестить принудительно, даже если кэш по SHA-256 совпадает.
    [switch]$Force
)

$ErrorActionPreference = "Stop"

function Fail {
    param(
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Message
    )
    if ([string]::IsNullOrWhiteSpace($Message)) {
        $Message = "Unknown error (empty exception message)."
    }
    [Console]::Error.WriteLine("ERROR: " + $Message)
    exit 1
}

try {
    # --- 0. Корень проекта ------------------------------------------------
    if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) {
        $ProjectRoot = Split-Path -Parent $PSScriptRoot
    }
    elseif ($MyInvocation.MyCommand.Path) {
        $ProjectRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
    }
    else {
        # Фолбэк для случая, когда OpenCode запускает скрипт без $PSScriptRoot
        $ProjectRoot = (Get-Location).Path
    }

    $InputDir = Join-Path $ProjectRoot "manuscripts\input"
    if (-not (Test-Path -LiteralPath $InputDir -PathType Container)) {
        Fail "Input directory not found: $InputDir"
    }

    $PythonExe = Join-Path $ProjectRoot ".venv\Scripts\python.exe"
    if (-not (Test-Path -LiteralPath $PythonExe -PathType Leaf)) {
        Fail "Python executable not found: $PythonExe"
    }

    $IngestScript = Join-Path $ProjectRoot "scripts\ingest_manuscript.py"
    if (-not (Test-Path -LiteralPath $IngestScript -PathType Leaf)) {
        Fail "Ingest script not found: $IngestScript"
    }

    # --- 1. Выбор целевой рукописи: -Path > -Slug > самый свежий ---------
    if (-not [string]::IsNullOrWhiteSpace($Path)) {
        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
            Fail "File not found: $Path"
        }
        $latest = Get-Item -LiteralPath $Path
    }
    else {
        $candidates = @(Get-ChildItem -LiteralPath $InputDir -File |
            Where-Object { $_.Extension -eq ".pdf" -or $_.Extension -eq ".docx" })

        if ($candidates.Count -eq 0) {
            Fail "No PDF or DOCX files found in: $InputDir"
        }

        if (-not [string]::IsNullOrWhiteSpace($Slug)) {
            $latest = $candidates | Where-Object { $_.BaseName -eq $Slug } | Select-Object -First 1
            if (-not $latest) {
                $available = ($candidates | ForEach-Object { $_.BaseName }) -join ", "
                Fail "No manuscript with slug '$Slug' in $InputDir. Available: $available"
            }
        }
        else {
            $latest = $candidates |
                Sort-Object -Property LastWriteTimeUtc, Name -Descending |
                Select-Object -First 1
        }
    }

    $latestFull = [System.IO.Path]::GetFullPath($latest.FullName)
    $slug = $latest.BaseName
    Write-Host "Selected manuscript: $latestFull"
    Write-Host ("Last modified: " + $latest.LastWriteTime.ToString("yyyy-MM-dd HH:mm:ss"))

    $startedUtc = [DateTime]::UtcNow

    # --- 2. Кэш по SHA-256 исходника -------------------------------------
    $expectedDir = [System.IO.Path]::GetFullPath(
        (Join-Path $ProjectRoot ("workspace\extracted\" + $slug))
    )
    $documentMd = Join-Path $expectedDir "document.md"
    $documentJson = Join-Path $expectedDir "document.json"
    $metadataJson = Join-Path $expectedDir "metadata.json"

    $srcHash = (Get-FileHash -LiteralPath $latestFull -Algorithm SHA256).Hash.ToLowerInvariant()

    $cacheHit = $false
    $metadata = $null
    if (-not $Force) {
        $cacheHit = $true
        foreach ($f in @($documentMd, $documentJson, $metadataJson)) {
            if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { $cacheHit = $false; break }
        }
        if ($cacheHit) {
            try {
                $metadata = Get-Content -LiteralPath $metadataJson -Raw -Encoding UTF8 | ConvertFrom-Json
            }
            catch {
                $cacheHit = $false
                $metadata = $null
            }
        }
        if ($cacheHit) {
            $metaHash = [string]$metadata.source_sha256
            $metaSource = [string]$metadata.source_file
            $metaSourceFull = $null
            if (-not [string]::IsNullOrWhiteSpace($metaSource)) {
                $metaSourceFull = [System.IO.Path]::GetFullPath($metaSource)
            }
            if ($metaHash -ne $srcHash -or $metaSourceFull -ne $latestFull) {
                $cacheHit = $false
            }
        }
    }

    # --- 3. Лог-файл запуска ---------------------------------------------
    $logDir = Join-Path $ProjectRoot "logs"
    if (-not (Test-Path -LiteralPath $logDir -PathType Container)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    $logFile = Join-Path $logDir ("ingest_" + $slug + ".log")

    # --- 4. Ингест (пропускается при попадании в кэш) --------------------
    $ingestOutput = @()
    if ($cacheHit) {
        Write-Host "Cache hit: SHA-256 matches existing extraction, skipping ingest."
        Add-Content -LiteralPath $logFile -Encoding UTF8 -Value (
            "{0}  CACHE HIT  {1}  sha256={2}" -f
            $startedUtc.ToString("yyyy-MM-dd HH:mm:ss"), $latestFull, $srcHash)
    }
    else {
        Write-Host "Running ingest_manuscript.py ..."
        # Временный Continue, чтобы stderr-строки python не бросали исключение
        # при $ErrorActionPreference = Stop; код возврата проверяем отдельно.
        $prevEap = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $ingestOutput = @(& $PythonExe $IngestScript $latestFull 2>&1 |
            ForEach-Object {
                if ($_ -is [System.Management.Automation.ErrorRecord]) { $_.Exception.Message } else { [string]$_ }
            })
        $exitCode = $LASTEXITCODE
        $ErrorActionPreference = $prevEap

        $ingestOutput | ForEach-Object { Write-Host $_ }
        $ingestOutput | ForEach-Object { [string]$_ } |
            Add-Content -LiteralPath $logFile -Encoding UTF8
        Add-Content -LiteralPath $logFile -Encoding UTF8 -Value (
            "{0}  RUN  {1}  sha256={2}  exit={3}" -f
            $startedUtc.ToString("yyyy-MM-dd HH:mm:ss"), $latestFull, $srcHash, $exitCode)

        if ($exitCode -ne 0) {
            Fail ("ingest_manuscript.py exited with code $exitCode for: $latestFull (log: $logFile)")
        }
    }

    # --- 5. Определение выходного каталога -------------------------------
    $resolvedDir = $null
    if (Test-Path -LiteralPath $expectedDir -PathType Container) {
        $resolvedDir = (Resolve-Path -LiteralPath $expectedDir).Path
    }

    # Фолбэк: последняя строка вывода «Готово: <path>»
    if (-not $resolvedDir -and $ingestOutput.Count -gt 0) {
        $lastLine = ($ingestOutput[$ingestOutput.Count - 1]).Trim()
        $colon = $lastLine.IndexOf(":")
        if ($colon -ge 0) {
            $printedPath = $lastLine.Substring($colon + 1).Trim()
            if ($printedPath -and (Test-Path -LiteralPath $printedPath -PathType Container)) {
                $resolvedDir = (Resolve-Path -LiteralPath $printedPath).Path
            }
        }
    }

    if (-not $resolvedDir) {
        Fail "Could not determine the output directory. Expected: $expectedDir"
    }

    # --- 6. Проверка обязательных выходов --------------------------------
    foreach ($required in @($documentMd, $documentJson, $metadataJson)) {
        if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
            Fail "Required output file is missing: $required"
        }
    }

    # --- 7. Проверка свежести metadata.json (только после свежего RUN) ---
    if (-not $cacheHit) {
        if (-not $metadata) {
            try {
                $metadata = Get-Content -LiteralPath $metadataJson -Raw -Encoding UTF8 | ConvertFrom-Json
            }
            catch {
                Fail "Cannot parse metadata.json: $metadataJson"
            }
        }
        $metaSource = [string]$metadata.source_file
        if (-not $metaSource) {
            Fail "metadata.json has no source_file: $metadataJson"
        }
        $metaSourceFull = [System.IO.Path]::GetFullPath($metaSource)
        if ($metaSourceFull -ne $latestFull) {
            Fail "metadata.json belongs to another file: $metaSourceFull (expected $latestFull)"
        }
        $metaProcessed = [string]$metadata.processed_utc
        if (-not $metaProcessed) {
            Fail "metadata.json has no processed_utc: $metadataJson"
        }
        try {
            $processedDto = [DateTimeOffset]::Parse($metaProcessed)
            $processedUtc = $processedDto.UtcDateTime
        }
        catch {
            Fail "Cannot parse processed_utc in metadata.json: $metaProcessed"
        }
        if ($processedUtc -lt $startedUtc.AddMinutes(-2)) {
            Fail "metadata.json looks stale: processed_utc=$metaProcessed"
        }
    }

    # --- 8. Машинно-читаемый last_run.json --------------------------------
    $documentMdFull = [System.IO.Path]::GetFullPath($documentMd)
    $documentJsonFull = [System.IO.Path]::GetFullPath($documentJson)
    $metadataJsonFull = [System.IO.Path]::GetFullPath($metadataJson)

    $lastRun = [ordered]@{
        slug           = $slug
        manuscript_dir = $resolvedDir
        document_md    = $documentMdFull
        document_json  = $documentJsonFull
        metadata_json  = $metadataJsonFull
        source_file    = $latestFull
        source_sha256  = $srcHash
        run_utc        = [DateTime]::UtcNow.ToString("o")
        cached         = [bool]$cacheHit
        log_file       = $logFile
    }
    try {
        ($lastRun | ConvertTo-Json) | Set-Content -LiteralPath (Join-Path $resolvedDir "last_run.json") -Encoding UTF8
    }
    catch {
        Write-Host ("WARNING: could not write last_run.json: " + $_.Exception.Message)
    }

    # --- 9. Контракт вывода (как раньше + новые поля) --------------------
    Write-Output ""
    Write-Output ("SLUG=" + $slug)
    Write-Output ("MANUSCRIPT_DIR=" + $resolvedDir)
    Write-Output ("DOCUMENT_MD=" + $documentMdFull)
    Write-Output ("DOCUMENT_JSON=" + $documentJsonFull)
    Write-Output ("METADATA_JSON=" + $metadataJsonFull)
    Write-Output ("SOURCE_SHA256=" + $srcHash)
    Write-Output ("CACHE=" + $(if ($cacheHit) { "hit" } else { "miss" }))
    Write-Output ("LOG=" + $logFile)
    exit 0
}
catch {
    Fail $_.Exception.Message
}
