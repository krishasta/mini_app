# ==============================================================================
# build_exe.ps1 - Nuitka C++ Compiler Script for NILM Engine
# Compiles Python source code into native machine code (.exe) to protect IP
# ==============================================================================

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  Building NILM Protected Executable with Nuitka C++     " -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Navigate to script directory
Set-Location -Path $PSScriptRoot

# 2. Run Nuitka compilation
python -m nuitka `
    --standalone `
    --onefile `
    --assume-yes-for-downloads `
    --include-data-dir="models=models" `
    --include-data-dir="prediction=prediction" `
    --include-package=xgboost `
    --include-package=sklearn `
    --include-package=paho.mqtt `
    --include-package=scipy `
    --include-package=numpy `
    --include-package=pandas `
    --windows-console-mode=force `
    --output-dir="dist" `
    --output-filename="nilm_engine.exe" `
    main.py

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n[SUCCESS] Build Complete! Your protected executable is ready at:" -ForegroundColor Green
    Write-Host "  $PSScriptRoot\dist\nilm_engine.exe`n" -ForegroundColor Yellow
} else {
    Write-Host "`n[ERROR] Compilation failed. See terminal output above." -ForegroundColor Red
}
