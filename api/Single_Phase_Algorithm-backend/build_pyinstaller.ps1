# ==============================================================================
# build_pyinstaller.ps1 - Fast PyInstaller Bundler for NILM Engine
# Creates a standalone executable using PyInstaller in ~60 seconds
# ==============================================================================

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  Building NILM Standalone Executable with PyInstaller   " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

Set-Location -Path $PSScriptRoot

pyinstaller --noconfirm --onedir --console `
    --name "nilm_engine" `
    --add-data "models;models" `
    --add-data "prediction;prediction" `
    --hidden-import "xgboost" `
    --hidden-import "sklearn" `
    --hidden-import "paho.mqtt.client" `
    --hidden-import "scipy.special" `
    --distpath "dist_pyinstaller" `
    main.py

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n[SUCCESS] Build Complete! Executable folder ready at:" -ForegroundColor Green
    Write-Host "  $PSScriptRoot\dist_pyinstaller\nilm_engine\nilm_engine.exe`n" -ForegroundColor Yellow
} else {
    Write-Host "`n[ERROR] PyInstaller build failed." -ForegroundColor Red
}
