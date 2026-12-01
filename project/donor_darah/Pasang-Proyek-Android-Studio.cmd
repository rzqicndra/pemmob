@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
title Pemasangan Lengkap Donor Darah

set "SOURCE_ROOT=%~dp0"
set "SOURCE_MOBILE=%SOURCE_ROOT%mobile"
set "DEFAULT_TARGET=%USERPROFILE%\pemmob\project\donor_darah"
set "TARGET=%DEFAULT_TARGET%"
if not "%~1"=="" set "TARGET=%~f1"

for %%I in ("%SOURCE_ROOT%.") do set "SOURCE_FULL=%%~fI"
for %%I in ("%TARGET%") do set "TARGET_FULL=%%~fI"

echo.
echo ============================================================
echo   PEMASANGAN LENGKAP PROYEK DONOR DARAH
echo ============================================================
echo Source : %SOURCE_FULL%
echo Target : %TARGET_FULL%
echo.

if not exist "%SOURCE_MOBILE%\pubspec.yaml" (
    echo [GAGAL] Folder mobile atau pubspec.yaml tidak ditemukan.
    echo Ekstrak ZIP secara utuh, lalu jalankan file ini dari folder DonorDarah.
    goto :failed
)

if /I "%SOURCE_FULL%"=="%TARGET_FULL%" (
    echo [GAGAL] Folder paket dan folder tujuan tidak boleh sama.
    echo Ekstrak paket di Downloads, lalu pasang ke %DEFAULT_TARGET%.
    goto :failed
)

for %%I in ("%TARGET_FULL%\..") do set "TARGET_PARENT=%%~fI"
if not exist "%TARGET_PARENT%" mkdir "%TARGET_PARENT%"
if errorlevel 1 goto :failed

if not exist "%TARGET_FULL%" goto :create_target
for /f %%I in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd-HHmmss"') do set "STAMP=%%I"
if not defined STAMP set "STAMP=backup"
set "BACKUP=%TARGET_FULL%_backup_%STAMP%"

echo [1/7] Mencadangkan proyek lama ke:
echo       %BACKUP%
:retry_backup
move "%TARGET_FULL%" "%BACKUP%" >nul 2>&1
if not errorlevel 1 goto :create_target
echo.
echo [TERKUNCI] Folder lama sedang digunakan aplikasi lain.
echo Tutup Android Studio, terminal, dan File Explorer yang membuka donor_darah.
choice /C RC /N /M "Tekan R untuk mencoba lagi atau C untuk membatalkan: "
if errorlevel 2 goto :failed
goto :retry_backup

:create_target
mkdir "%TARGET_FULL%" >nul 2>&1
if errorlevel 1 goto :failed

echo [2/7] Menyalin proyek Flutter ke root donor_darah...
robocopy "%SOURCE_MOBILE%" "%TARGET_FULL%" /E /COPY:DAT /DCOPY:T /R:2 /W:1 /XD build .dart_tool .gradle /XF local.properties key.properties /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :copy_failed

echo [3/7] Menyalin FastAPI dan integrasi website...
robocopy "%SOURCE_ROOT%backend" "%TARGET_FULL%\backend" /E /COPY:DAT /DCOPY:T /R:2 /W:1 /XD .venv __pycache__ /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :copy_failed
robocopy "%SOURCE_ROOT%integrasi" "%TARGET_FULL%\integrasi" /E /COPY:DAT /DCOPY:T /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto :copy_failed

echo [4/7] Menyalin APK, konfigurasi, dan perintah Windows...
copy /Y "%SOURCE_ROOT%*.cmd" "%TARGET_FULL%\" >nul
copy /Y "%SOURCE_ROOT%*.sh" "%TARGET_FULL%\" >nul
copy /Y "%SOURCE_ROOT%*.yml" "%TARGET_FULL%\" >nul
copy /Y "%SOURCE_ROOT%.gitignore" "%TARGET_FULL%\" >nul
if errorlevel 1 goto :copy_failed
copy /Y "%SOURCE_ROOT%README.md" "%TARGET_FULL%\" >nul
if exist "%SOURCE_ROOT%Tampilan-Android.png" copy /Y "%SOURCE_ROOT%Tampilan-Android.png" "%TARGET_FULL%\" >nul
if exist "%SOURCE_ROOT%UJI.md" copy /Y "%SOURCE_ROOT%UJI.md" "%TARGET_FULL%\" >nul
if exist "%SOURCE_ROOT%google-client-id.txt" copy /Y "%SOURCE_ROOT%google-client-id.txt" "%TARGET_FULL%\" >nul
if not exist "%TARGET_FULL%\google-client-id.txt" if defined BACKUP if exist "%BACKUP%\google-client-id.txt" copy /Y "%BACKUP%\google-client-id.txt" "%TARGET_FULL%\" >nul
if exist "%SOURCE_ROOT%DonorDarah-Website-Uji.apk" copy /Y "%SOURCE_ROOT%DonorDarah-Website-Uji.apk" "%TARGET_FULL%\" >nul

if not exist "%TARGET_FULL%\pubspec.yaml" goto :copy_failed
if not exist "%TARGET_FULL%\backend\app\main.py" goto :copy_failed
if not exist "%TARGET_FULL%\integrasi\konfigurasi.php" goto :copy_failed
if exist "%SOURCE_ROOT%DonorDarah-Website-Uji.apk" if not exist "%TARGET_FULL%\DonorDarah-Website-Uji.apk" goto :copy_failed

cd /d "%TARGET_FULL%"
where flutter >nul 2>&1
if errorlevel 1 (
    echo [PERLU TINDAKAN] Semua file sudah terpasang, tetapi Flutter belum ada di PATH.
    goto :summary
)

echo [5/7] Mengambil dependency Flutter...
call flutter pub get
if errorlevel 1 goto :flutter_failed
echo [6/7] Memeriksa source Flutter...
call flutter analyze
if errorlevel 1 goto :flutter_failed
echo [7/7] Menjalankan tes Flutter...
call flutter test
if errorlevel 1 goto :flutter_failed

:summary
echo.
echo [BERHASIL] Proyek lengkap tersedia di:
echo %TARGET_FULL%
echo.
echo Root Flutter : %TARGET_FULL%\pubspec.yaml
echo FastAPI      : %TARGET_FULL%\backend
echo Integrasi    : %TARGET_FULL%\integrasi
echo APK uji      : %TARGET_FULL%\DonorDarah-Website-Uji.apk

set "STUDIO_EXE="
if exist "%ProgramFiles%\Android\Android Studio\bin\studio64.exe" set "STUDIO_EXE=%ProgramFiles%\Android\Android Studio\bin\studio64.exe"
if not defined STUDIO_EXE if exist "%LOCALAPPDATA%\Programs\Android Studio\bin\studio64.exe" set "STUDIO_EXE=%LOCALAPPDATA%\Programs\Android Studio\bin\studio64.exe"
if not defined STUDIO_EXE goto :finish
echo.
choice /C YN /N /M "Buka proyek lengkap di Android Studio sekarang? [Y/N]: "
if errorlevel 2 goto :finish
start "" "%STUDIO_EXE%" "%TARGET_FULL%"

:finish
echo.
echo Jalankan Verifikasi-Proyek-Windows.cmd, lalu Mulai-Website-dan-HP.cmd.
pause
exit /b 0

:copy_failed
echo [GAGAL] Ada file proyek yang tidak berhasil disalin.
goto :failed
:flutter_failed
echo [GAGAL] Pemeriksaan Flutter belum lulus. Baca pesan di atas.
:failed
echo.
echo Pemasangan dihentikan. Folder cadangan lama tetap disimpan.
pause
exit /b 1
