@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

set "LOG_DIR=%~dp0logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
for /f %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd_HHmmss"') do set "STAMP=%%I"
if not defined STAMP set "STAMP=%DATE:/=-%_%TIME::=-%"
set "LOG_FILE=%LOG_DIR%\disk_optimizasyon_%STAMP%.log"

echo ============================================
echo    DISK BAKIM VE OPTIMIZASYON ARACI
echo ============================================
echo.

call :require_admin || goto :finish
echo [INFO] Log dosyasi: %LOG_FILE%
>> "%LOG_FILE%" echo [INFO] Disk bakimi basladi.

echo [1/5] Geri yukleme noktasi olusturuluyor...
powershell -NoProfile -Command "try { Enable-ComputerRestore -Drive 'C:\' | Out-Null; Checkpoint-Computer -Description 'Disk_Bakim_Oncesi' -RestorePointType 'MODIFY_SETTINGS' | Out-Null; exit 0 } catch { exit 1 }" >> "%LOG_FILE%" 2>&1
if errorlevel 1 (
    echo [UYARI] Geri yukleme noktasi olusturulamadi.
) else (
    echo [OK] Geri yukleme noktasi hazir.
)

echo [2/5] CHKDSK sonraki yeniden baslatma icin planlaniyor...
echo Y | chkdsk C: /f /r /x >> "%LOG_FILE%" 2>&1
if errorlevel 1 (
    echo [UYARI] CHKDSK planlama tamamlanmadi.
) else (
    echo [OK] CHKDSK planlandi.
)

echo [3/5] Disk optimizasyonu baslatiliyor...
defrag C: /O /U /V >> "%LOG_FILE%" 2>&1
if errorlevel 1 (
    echo [UYARI] Defrag/TRIM komutu hata verdi.
) else (
    echo [OK] Disk optimizasyonu tamamlandi.
)

echo [4/5] Bilesen deposu ve WinSxS temizleniyor...
dism /online /Cleanup-Image /StartComponentCleanup /ResetBase >> "%LOG_FILE%" 2>&1
if errorlevel 1 (
    echo [UYARI] DISM component cleanup hata verdi.
) else (
    echo [OK] Bilesen deposu temizlendi.
)

echo [5/5] Dosya sistemi ve saglik ozeti aliniyor...
fsutil dirty query C: >> "%LOG_FILE%" 2>&1
wmic logicaldisk get caption,freespace,size,volumename >> "%LOG_FILE%" 2>&1
echo [OK] Ozet loga yazildi.

echo.
echo Disk bakimi tamamlandi.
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
