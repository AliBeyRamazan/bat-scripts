@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

set "SCRIPT_NAME=Detayli Temizlik"
set "LOG_DIR=%~dp0logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
for /f %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%I"
if not defined STAMP set "STAMP=%DATE:/=-%_%TIME::=-%"
set "LOG_FILE=%LOG_DIR%\detayli_temizlik_%STAMP%.log"

call :banner
call :require_admin || goto :finish
echo [INFO] Log dosyasi: %LOG_FILE%
>> "%LOG_FILE%" echo [INFO] Log dosyasi: %LOG_FILE%

echo [1/7] Windows Update cache temizleniyor...
net stop wuauserv >> "%LOG_FILE%" 2>&1
net stop bits >> "%LOG_FILE%" 2>&1
call :purge_dir "C:\Windows\SoftwareDistribution\Download"
net start wuauserv >> "%LOG_FILE%" 2>&1
net start bits >> "%LOG_FILE%" 2>&1

echo [2/7] Eski Windows kurulumu kontrol ediliyor...
if exist "C:\Windows.old" (
    rd /s /q "C:\Windows.old" >> "%LOG_FILE%" 2>&1
    call :status "Windows.old kaldirildi veya temizlendi."
) else (
    call :status "Windows.old bulunamadi."
)

echo [3/7] Prefetch klasoru temizleniyor...
call :purge_dir "C:\Windows\Prefetch"

echo [4/7] Hata raporlari ve CBS loglari temizleniyor...
call :purge_dir "C:\Windows\Minidump"
call :purge_dir "C:\Windows\Logs\CBS"

echo [5/7] Gecici klasorler temizleniyor...
call :purge_dir "%TEMP%"
call :purge_dir "C:\Windows\Temp"

echo [6/7] Tarayici onbellekleri temizleniyor...
if exist "%LOCALAPPDATA%\Google\Chrome\User Data\Default\Cache" rd /s /q "%LOCALAPPDATA%\Google\Chrome\User Data\Default\Cache" >> "%LOG_FILE%" 2>&1
if exist "%LOCALAPPDATA%\Microsoft\Edge\User Data\Default\Cache" rd /s /q "%LOCALAPPDATA%\Microsoft\Edge\User Data\Default\Cache" >> "%LOG_FILE%" 2>&1
for /d %%D in ("%APPDATA%\Mozilla\Firefox\Profiles\*") do (
    if exist "%%~fD\cache2" rd /s /q "%%~fD\cache2" >> "%LOG_FILE%" 2>&1
)
call :status "Tarayici onbellek temizligi tamamlandi."

echo [7/7] Bilesen deposu temizleniyor...
dism /online /Cleanup-Image /StartComponentCleanup >> "%LOG_FILE%" 2>&1
if errorlevel 1 (
    call :warn "DISM bilesen temizligi hata verdi. Ayrinti logda."
) else (
    call :status "DISM bilesen temizligi tamamlandi."
)

echo.
echo Temizlik tamamlandi.
echo Log: %LOG_FILE%
pause
goto :eof

:banner
echo ============================================
echo    WINDOWS DETAYLI TEMIZLIK VE BAKIM
echo ============================================
echo.
exit /b 0

:require_admin
net session >nul 2>&1
if errorlevel 1 (
    echo [HATA] Bu script yonetici olarak calistirilmalidir.
    echo [HATA] Lutfen dosyaya sag tiklayip "Yonetici olarak calistir" secin.
    exit /b 1
)
exit /b 0

:purge_dir
set "TARGET=%~1"
if not exist "%TARGET%" (
    call :warn "Klasor bulunamadi: %TARGET%"
    exit /b 0
)
del /f /q "%TARGET%\*" >> "%LOG_FILE%" 2>&1
for /d %%D in ("%TARGET%\*") do rd /s /q "%%~fD" >> "%LOG_FILE%" 2>&1
call :status "Temizlendi: %TARGET%"
exit /b 0

:status
echo [OK] %~1
>> "%LOG_FILE%" echo [OK] %~1
exit /b 0

:warn
echo [UYARI] %~1
>> "%LOG_FILE%" echo [UYARI] %~1
exit /b 0

:finish
pause
