$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
if (Get-Command opencode -ErrorAction SilentlyContinue) {
    Write-Host "Запускаю OpenCode CLI в $Root"
    & opencode .
} else {
    Write-Host "CLI opencode не найден. Запустите OpenCode Desktop из меню Пуск и откройте папку $Root" -ForegroundColor Yellow
    Start-Process explorer.exe -ArgumentList $Root
}
