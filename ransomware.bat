@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

set "LOG_DIR=%~dp0logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
for /f %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%I"
if not defined STAMP set "STAMP=%DATE:/=-%_%TIME::=-%"
set "LOG_FILE=%LOG_DIR%\ransomware_koruma_%STAMP%.log"
set "REPORT_FILE=%LOG_DIR%\shadow_copies_%STAMP%.txt"

echo ============================================
echo    RANSOMWARE KORUMA AYARLARI
echo ============================================
echo.

call :require_admin || goto :finish
echo [INFO] Log dosyasi: %LOG_FILE%
>> "%LOG_FILE%" echo [INFO] Ransomware koruma ayarlari basladi.

echo [1/6] Controlled Folder Access aktiflestiriliyor...
powershell -NoProfile -Command "Set-MpPreference -EnableControlledFolderAccess Enabled" >> "%LOG_FILE%" 2>&1

echo [2/6] Network protection aktiflestiriliyor...
powershell -NoProfile -Command "Set-MpPreference -EnableNetworkProtection Enabled" >> "%LOG_FILE%" 2>&1

echo [3/6] Golge kopya alani guvenli seviyeye cekiliyor...
vssadmin resize shadowstorage /for=C: /on=C: /maxsize=10GB >> "%LOG_FILE%" 2>&1
vssadmin list shadows > "%REPORT_FILE%" 2>&1

echo [4/6] SMBv1 devre disi birakiliyor...
dism /online /Disable-Feature /FeatureName:SMB1Protocol /norestart >> "%LOG_FILE%" 2>&1

echo [5/6] Office macro guvenligi yukseltliyor...
reg add "HKCU\Software\Microsoft\Office\16.0\Word\Security" /v VBAWarnings /t REG_DWORD /d 4 /f >> "%LOG_FILE%" 2>&1
reg add "HKCU\Software\Microsoft\Office\16.0\Excel\Security" /v VBAWarnings /t REG_DWORD /d 4 /f >> "%LOG_FILE%" 2>&1
reg add "HKCU\Software\Microsoft\Office\16.0\PowerPoint\Security" /v VBAWarnings /t REG_DWORD /d 4 /f >> "%LOG_FILE%" 2>&1

echo [6/6] PowerShell script block logging aktiflestiriliyor...
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging" /v EnableScriptBlockLogging /t REG_DWORD /d 1 /f >> "%LOG_FILE%" 2>&1
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell\Transcription" /v EnableTranscripting /t REG_DWORD /d 1 /f >> "%LOG_FILE%" 2>&1
reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\PowerShell\Transcription" /v OutputDirectory /t REG_SZ /d "%LOG_DIR%" /f >> "%LOG_FILE%" 2>&1

echo.
echo Ransomware koruma ayarlari aktif.
echo Golge kopya raporu: %REPORT_FILE%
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
