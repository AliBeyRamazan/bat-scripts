@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

set "LOG_DIR=%~dp0logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
for /f %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%I"
if not defined STAMP set "STAMP=%DATE:/=-%_%TIME::=-%"
set "LOG_FILE=%LOG_DIR%\genel_optimizasyon_%STAMP%.log"

echo =========================================
echo    WINDOWS OPTIMIZASYON ARACI
echo =========================================
echo.

call :require_admin || goto :finish
echo [INFO] Log dosyasi: %LOG_FILE%
>> "%LOG_FILE%" echo [INFO] Genel optimizasyon basladi.

echo [1/7] Disk Temizligi baslatiliyor...
cleanmgr /sagerun:1 >> "%LOG_FILE%" 2>&1

echo [2/7] Sistem dosyalari kontrol ediliyor...
sfc /scannow >> "%LOG_FILE%" 2>&1

echo [3/7] DISM onarim ve cleanup yapiliyor...
DISM /Online /Cleanup-Image /RestoreHealth >> "%LOG_FILE%" 2>&1
DISM /Online /Cleanup-Image /StartComponentCleanup >> "%LOG_FILE%" 2>&1

echo [4/7] Gecici dosyalar temizleniyor...
call :purge_dir "%TEMP%"
call :purge_dir "C:\Windows\Temp"

echo [5/7] DNS onbellegi temizleniyor...
ipconfig /flushdns >> "%LOG_FILE%" 2>&1

echo [6/7] SysMain servisi yeniden baslatiliyor...
sc query SysMain >> "%LOG_FILE%" 2>&1
net stop SysMain >> "%LOG_FILE%" 2>&1
net start SysMain >> "%LOG_FILE%" 2>&1

echo [7/7] Acilis uygulamalari ozeti cikartiliyor...
wmic startup get caption,command >> "%LOG_FILE%" 2>&1

echo.
echo Optimizasyon tamamlandi.
echo Log: %LOG_FILE%
pause
goto :eof

:require_admin
net session >nul 2>&1
if errorlevel 1 (
    echo [HATA] Bu script yonetici olarak calistirilmalidir.
    exit /b 1
)
exit /b 0

:purge_dir
set "TARGET=%~1"
if not exist "%TARGET%" exit /b 0
del /f /q "%TARGET%\*" >> "%LOG_FILE%" 2>&1
for /d %%D in ("%TARGET%\*") do rd /s /q "%%~fD" >> "%LOG_FILE%" 2>&1
exit /b 0

:finish
pause
