@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

set "LOG_DIR=%~dp0logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
for /f %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%I"
if not defined STAMP set "STAMP=%DATE:/=-%_%TIME::=-%"
set "LOG_FILE=%LOG_DIR%\virus_temizlik_%STAMP%.log"

echo ============================================
echo    WINDOWS GUVENLIK TEMIZLIK ARACI
echo ============================================
echo.
echo YONETICI YETKISI GEREKLIDIR!
echo Bu script tarama, temel onarim ve cache temizligi yapar.
echo.

call :require_admin || goto :finish
echo [INFO] Log dosyasi: %LOG_FILE%
>> "%LOG_FILE%" echo [INFO] Virus temizlik akisi basladi.

echo [1/9] Defender imza guncellemesi yapiliyor...
"%ProgramFiles%\Windows Defender\MpCmdRun.exe" -SignatureUpdate >> "%LOG_FILE%" 2>&1

echo [2/9] Windows Defender hizli tarama baslatiliyor...
"%ProgramFiles%\Windows Defender\MpCmdRun.exe" -Scan -ScanType 1 >> "%LOG_FILE%" 2>&1

echo [3/9] Windows Defender tam tarama baslatiliyor...
"%ProgramFiles%\Windows Defender\MpCmdRun.exe" -Scan -ScanType 2 >> "%LOG_FILE%" 2>&1

echo [4/9] Microsoft Malicious Software Removal Tool calistiriliyor...
mrt /f /q >> "%LOG_FILE%" 2>&1

echo [5/9] WMI repository sagligi onariliyor...
winmgmt /salvagerepository >> "%LOG_FILE%" 2>&1

echo [6/9] Hosts dosyasi supheli girdiler icin denetleniyor...
call :sanitize_hosts

echo [7/9] DNS ve Winsock ayarlari sifirlaniyor...
ipconfig /flushdns >> "%LOG_FILE%" 2>&1
netsh int ip reset >> "%LOG_FILE%" 2>&1
netsh winsock reset >> "%LOG_FILE%" 2>&1

echo [8/9] Gecici dosyalar temizleniyor...
call :purge_dir "%TEMP%"
call :purge_dir "C:\Windows\Temp"
call :purge_dir "%LOCALAPPDATA%\Temp"
call :purge_dir "C:\Windows\Prefetch"

echo [9/9] Tarayici cache'leri temizleniyor...
taskkill /f /im chrome.exe >> "%LOG_FILE%" 2>&1
taskkill /f /im msedge.exe >> "%LOG_FILE%" 2>&1
taskkill /f /im firefox.exe >> "%LOG_FILE%" 2>&1
if exist "%LOCALAPPDATA%\Google\Chrome\User Data\Default\Cache" rd /s /q "%LOCALAPPDATA%\Google\Chrome\User Data\Default\Cache" >> "%LOG_FILE%" 2>&1
if exist "%LOCALAPPDATA%\Microsoft\Edge\User Data\Default\Cache" rd /s /q "%LOCALAPPDATA%\Microsoft\Edge\User Data\Default\Cache" >> "%LOG_FILE%" 2>&1
for /d %%D in ("%APPDATA%\Mozilla\Firefox\Profiles\*") do (
    if exist "%%~fD\cache2" rd /s /q "%%~fD\cache2" >> "%LOG_FILE%" 2>&1
)

echo.
echo Temizlik tamamlandi.
echo Log: %LOG_FILE%
choice /c EN /n /m "Sistemi hemen yeniden baslatmak ister misiniz? [E/N]: "
if errorlevel 2 goto :eof
shutdown /r /t 5
goto :eof

:sanitize_hosts
set "HOSTS=C:\Windows\System32\drivers\etc\hosts"
if not exist "%HOSTS%" (
    >> "%LOG_FILE%" echo [UYARI] Hosts dosyasi bulunamadi.
    exit /b 0
)
findstr /R /C:"^[ ]*0\.0\.0\.0 " /C:"^[ ]*127\.0\.0\.1 .*" "%HOSTS%" >> "%LOG_FILE%" 2>&1
copy "%HOSTS%" "%HOSTS%.backup.%STAMP%" >> "%LOG_FILE%" 2>&1
(
    echo 127.0.0.1 localhost
    echo ::1 localhost
) > "%HOSTS%"
>> "%LOG_FILE%" echo [OK] Hosts dosyasi varsayilan guvenli icerige cekildi.
exit /b 0

:purge_dir
set "TARGET=%~1"
if not exist "%TARGET%" exit /b 0
del /f /q "%TARGET%\*" >> "%LOG_FILE%" 2>&1
for /d %%D in ("%TARGET%\*") do rd /s /q "%%~fD" >> "%LOG_FILE%" 2>&1
exit /b 0

:require_admin
net session >nul 2>&1
if errorlevel 1 (
    echo [HATA] Bu script yonetici olarak calistirilmalidir.
    exit /b 1
)
exit /b 0

:finish
pause
