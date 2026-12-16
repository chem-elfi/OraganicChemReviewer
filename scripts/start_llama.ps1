$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$cfgPath = Join-Path $Root "config\settings.json"

$cfg = Get-Content $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json

$server = [string]$cfg.llama_server
$model = [string]$cfg.model

if (-not (Test-Path $server)) {
    throw "llama-server.exe not found: $server"
}

if (-not (Test-Path $model)) {
    throw "GGUF model not found: $model"
}

$argsList = @(
    "--model", $model,
    "--host", [string]$cfg.host,
    "--port", [string]$cfg.port,
    "--ctx-size", [string]$cfg.ctx_size,
    "--n-gpu-layers", [string]$cfg.n_gpu_layers,
    "--parallel", [string]$cfg.parallel,
    "--alias", [string]$cfg.alias,
    "--no-mmproj"
)

if ($cfg.flash_attn) {
    $argsList += @("--flash-attn", "on")
}

if ($cfg.cache_type_k) {
    $argsList += @("--cache-type-k", [string]$cfg.cache_type_k)
}

if ($cfg.extra_args) {
    foreach ($a in $cfg.extra_args) {
        $argsList += [string]$a
    }
}

Write-Host "Starting llama.cpp server..." -ForegroundColor Cyan
Write-Host "Model: $model"
Write-Host "Address: http://$($cfg.host):$($cfg.port)"
Write-Host "Context: $($cfg.ctx_size)"
Write-Host "GPU layers: $($cfg.n_gpu_layers)"
Write-Host "Stop with Ctrl+C"

& $server @argsList

if ($LASTEXITCODE -ne 0) {
    Write-Host "Server exited with code $LASTEXITCODE" -ForegroundColor Red
}