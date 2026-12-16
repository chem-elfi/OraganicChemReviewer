#requires -Version 5.1
<#
prepare_latest_manuscript.ps1

Selects the newest PDF/DOCX in manuscripts/input, runs the existing
scripts/ingest_manuscript.py with .venv/Scripts/python.exe, verifies the
three output files, and prints absolute paths:

MANUSCRIPT_DIR=...
DOCUMENT_MD=...
DOCUMENT_JSON=...
METADATA_JSON=...

The source manuscript is never modified.
#>

[CmdletBinding()]
param()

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
    Write-Host "DEBUG: Entering try block"
    # ������� ����������� ����� �������, ���� ���� $PSScriptRoot ����
    if (-not [string]::IsNullOrWhiteSpace($PSScriptRoot)) {
        $ProjectRoot = Split-Path -Parent $PSScriptRoot
    }
    elseif ($MyInvocation.MyCommand.Path) {
        $ProjectRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
    }
    else {
        # ���� ������ ������ ������ �� ����� ������� OpenCode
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

    $candidates = Get-ChildItem -LiteralPath $InputDir -File | Where-Object { $_.Extension -eq ".pdf" -or $_.Extension -eq ".docx" }

    if ($candidates.Count -eq 0) {
        Fail "No PDF or DOCX files found in: $InputDir"
    }

    $latest = $candidates |
        Sort-Object -Property LastWriteTimeUtc, Name -Descending |
        Select-Object -First 1

    $latestFull = [System.IO.Path]::GetFullPath($latest.FullName)
    Write-Host "Selected manuscript: $latestFull"
    Write-Host ("Last modified: " + $latest.LastWriteTime.ToString("yyyy-MM-dd HH:mm:ss"))

    $startedUtc = [DateTime]::UtcNow
    # $env:PYTHONIOENCODING = "utf-8"
    # $env:PYTHONUTF8 = "1"

    Write-Host "DEBUG: PythonExe=$PythonExe"
    Write-Host "DEBUG: IngestScript=$IngestScript"
    Write-Host "DEBUG: latestFull=$latestFull"
    Write-Host "Running ingest_manuscript.py ..."
    $ingestOutput = & $PythonExe $IngestScript $latestFull
    $exitCode = $LASTEXITCODE
    Write-Host "DEBUG: exitCode=$exitCode"
    Write-Host "DEBUG: ingestOutput (count): $($ingestOutput.Count)"
    foreach ($line in $ingestOutput) {
        Write-Host ([string]$line)
    }

    if ($exitCode -ne 0) {
        Fail ("ingest_manuscript.py exited with code $exitCode for: $latestFull")
    }

    # ingest_manuscript.py writes to: <project root>/workspace/extracted/<source stem>
    $expectedDir = [System.IO.Path]::GetFullPath(
        (Join-Path $ProjectRoot ("workspace\extracted\" + $latest.BaseName))
    )

    $resolvedDir = $null
    if (Test-Path -LiteralPath $expectedDir -PathType Container) {
        $resolvedDir = (Resolve-Path -LiteralPath $expectedDir).Path
    }

    # Fallback: read the actual directory from the final status line.
    if (-not $resolvedDir -and @($ingestOutput).Count -gt 0) {
        $lines = @($ingestOutput | ForEach-Object { [string]$_ })
        $lastLine = $lines[$lines.Count - 1].Trim()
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

    $documentMd = Join-Path $resolvedDir "document.md"
    $documentJson = Join-Path $resolvedDir "document.json"
    $metadataJson = Join-Path $resolvedDir "metadata.json"

    foreach ($required in @($documentMd, $documentJson, $metadataJson)) {
        if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
            Fail "Required output file is missing: $required"
        }
    }

    # Guard against a stale result left by an earlier run with the same stem.
    try {
        $metadata = Get-Content -LiteralPath $metadataJson -Raw -Encoding UTF8 | ConvertFrom-Json
    }
    catch {
        Fail "Cannot parse metadata.json: $metadataJson"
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

    $documentMdFull = [System.IO.Path]::GetFullPath($documentMd)
    $documentJsonFull = [System.IO.Path]::GetFullPath($documentJson)
    $metadataJsonFull = [System.IO.Path]::GetFullPath($metadataJson)

    Write-Output ""
    Write-Output ("MANUSCRIPT_DIR=" + $resolvedDir)
    Write-Output ("DOCUMENT_MD=" + $documentMdFull)
    Write-Output ("DOCUMENT_JSON=" + $documentJsonFull)
    Write-Output ("METADATA_JSON=" + $metadataJsonFull)
    exit 0
}
catch {
    Write-Host "DEBUG: Exception caught: $_"
    Fail $_.Exception.Message
}