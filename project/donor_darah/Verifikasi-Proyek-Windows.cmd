@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
title Verifikasi Proyek Donor Darah
cd /d "%~dp0"

echo Memeriksa struktur proyek lengkap...
if not exist "pubspec.yaml" goto :structure_fail
if not exist "android\app\build.gradle" goto :structure_fail
if not exist "lib\main.dart" goto :structure_fail
if not exist "backend\app\main.py" goto :structure_fail
if not exist "backend\requirements.txt" goto :structure_fail
if not exist "integrasi\konfigurasi.php" goto :structure_fail
if not exist "compose.mobile.yml" goto :structure_fail
if not exist "DonorDarah-Website-Uji.apk" goto :structure_fail

where flutter >nul 2>&1 || (echo Flutter belum tersedia di PATH. & goto :fail)
echo [1/3] flutter doctor...
call flutter doctor
if errorlevel 1 goto :fail
echo [2/3] flutter analyze...
call flutter analyze
if errorlevel 1 goto :fail
echo [3/3] flutter test...
call flutter test
if errorlevel 1 goto :fail

powershell -NoProfile -Command "try { $h=Invoke-RestMethod 'http://127.0.0.1:18080/health' -TimeoutSec 5; $r=Invoke-RestMethod 'http://127.0.0.1:18080/ready' -TimeoutSec 5; if ($h.mode -eq 'website' -and $r.ready) { exit 0 }; exit 1 } catch { exit 1 }"
if errorlevel 1 (
    echo [INFO] Source Flutter lulus. API website belum aktif.
    echo        Jalankan Mulai-Website-dan-HP.cmd untuk pengujian integrasi.
) else (
    echo [LULUS] Flutter dan API website siap.
)
echo.
echo Proyek lengkap berada di %CD%
pause
exit /b 0

:structure_fail
echo [GAGAL] Struktur proyek tidak lengkap di %CD%.
:fail
pause
exit /b 1
