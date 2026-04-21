@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

set "LOG_DIR=%~dp0logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
for /f %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%I"
if not defined STAMP set "STAMP=%DATE:/=-%_%TIME::=-%"
set "REPORT_FILE=%LOG_DIR%\tehdit_raporu_%STAMP%.txt"

echo ============================================
echo    GELISMIS TEHDIT ANALIZ ARACI
echo ============================================
echo.

call :require_admin || goto :finish
echo [INFO] Rapor: %REPORT_FILE%

echo [1/9] Aktif ag baglantilari kontrol ediliyor...
netstat -anob > "%REPORT_FILE%" 2>&1

echo [2/9] Calisan surecler ekleniyor...
tasklist /v >> "%REPORT_FILE%" 2>&1

echo [3/9] Baslangic girdileri toplaniyor...
wmic startup get caption,command >> "%REPORT_FILE%" 2>&1
reg query HKLM\Software\Microsoft\Windows\CurrentVersion\Run >> "%REPORT_FILE%" 2>&1
reg query HKCU\Software\Microsoft\Windows\CurrentVersion\Run >> "%REPORT_FILE%" 2>&1
reg query HKLM\Software\Microsoft\Windows\CurrentVersion\RunOnce >> "%REPORT_FILE%" 2>&1
reg query HKCU\Software\Microsoft\Windows\CurrentVersion\RunOnce >> "%REPORT_FILE%" 2>&1

echo [4/9] Zamanlanmis gorevler toplaniyor...
schtasks /query /fo LIST /v >> "%REPORT_FILE%" 2>&1

echo [5/9] Servis listesi kaydediliyor...
sc query type= service state= all >> "%REPORT_FILE%" 2>&1

echo [6/9] WMI persistence kontrolu yapiliyor...
wmic /NAMESPACE:"\\root\subscription" PATH __EventConsumer GET Name,CommandLineTemplate /VALUE >> "%REPORT_FILE%" 2>&1
wmic /NAMESPACE:"\\root\subscription" PATH __EventFilter GET Name,Query /VALUE >> "%REPORT_FILE%" 2>&1
wmic /NAMESPACE:"\\root\subscription" PATH __FilterToConsumerBinding GET Consumer,Filter /VALUE >> "%REPORT_FILE%" 2>&1

echo [7/9] PowerShell guvenlik ayarlari kaydediliyor...
powershell -NoProfile -Command "Get-ExecutionPolicy -List | Format-Table -AutoSize" >> "%REPORT_FILE%" 2>&1

echo [8/9] Defender durumu ve son tehditler sorgulaniyor...
powershell -NoProfile -Command "Get-MpComputerStatus | Format-List AMServiceEnabled,AntivirusEnabled,BehaviorMonitorEnabled,IoavProtectionEnabled,NISEnabled,RealTimeProtectionEnabled" >> "%REPORT_FILE%" 2>&1
powershell -NoProfile -Command "Get-MpThreatDetection | Select-Object -First 20 | Format-Table -AutoSize" >> "%REPORT_FILE%" 2>&1

echo [9/9] Sistem butunlugu dogrulaniyor...
sfc /verifyonly >> "%REPORT_FILE%" 2>&1

echo.
echo Analiz tamamlandi.
echo Rapor: %REPORT_FILE%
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
