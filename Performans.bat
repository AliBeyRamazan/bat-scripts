@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

set "LOG_DIR=%~dp0logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
for /f %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%I"
if not defined STAMP set "STAMP=%DATE:/=-%_%TIME::=-%"
set "LOG_FILE=%LOG_DIR%\performans_%STAMP%.log"

echo ============================================
echo    PERFORMANS OPTIMIZASYONU
echo ============================================
echo.

call :require_admin || goto :finish
echo [INFO] Log dosyasi: %LOG_FILE%
>> "%LOG_FILE%" echo [INFO] Performans ayarlari basladi.

echo [1/6] Yuksek performans guc plani aktiflestiriliyor...
powercfg /setactive SCHEME_MIN >> "%LOG_FILE%" 2>&1

echo [2/6] Gorsel efektler performansa gore ayarlaniyor...
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" /v VisualFXSetting /t REG_DWORD /d 2 /f >> "%LOG_FILE%" 2>&1

echo [3/6] Hizli baslangic ve hazirda bekletme aciliyor...
powercfg /hibernate on >> "%LOG_FILE%" 2>&1

echo [4/6] SSD TRIM bildirimi aktif hale getiriliyor...
fsutil behavior set DisableDeleteNotify 0 >> "%LOG_FILE%" 2>&1

echo [5/6] Oyun modu etkinlestiriliyor...
reg add "HKCU\Software\Microsoft\GameBar" /v AllowAutoGameMode /t REG_DWORD /d 1 /f >> "%LOG_FILE%" 2>&1
reg add "HKCU\Software\Microsoft\GameBar" /v AutoGameModeEnabled /t REG_DWORD /d 1 /f >> "%LOG_FILE%" 2>&1

echo [6/6] Ag gecikmesi icin DNS ve Winsock yenileniyor...
ipconfig /flushdns >> "%LOG_FILE%" 2>&1
netsh winsock reset >> "%LOG_FILE%" 2>&1

echo.
echo Performans ayarlari uygulandi.
echo Yeniden baslatma tavsiye edilir.
echo Log: %LOG_FILE%
pause
goto :eof

:require_admin
net session >nul 2>&1
if errorlevel 1 (
    echo [HATA] Bu script yonetici yetkisi ister.
    exit /b 1
)
exit /b 0

:finish
pause
