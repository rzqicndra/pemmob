@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "APP_ROOT=%~dp0"
if exist "%APP_ROOT%pubspec.yaml" goto :app_root_ready
if exist "%APP_ROOT%mobile\pubspec.yaml" set "APP_ROOT=%APP_ROOT%mobile\"
:app_root_ready
set "ADB=%LOCALAPPDATA%\Android\sdk\platform-tools\adb.exe"
if exist "%ADB%" goto :found
where adb.exe >nul 2>&1 || (echo Pasang Android SDK Platform-Tools dari Android Studio. & goto :fail)
set "ADB=adb.exe"
:found
powershell -NoProfile -Command "try { $h=Invoke-RestMethod 'http://127.0.0.1:18080/health' -TimeoutSec 8; if ($h.mode -ne 'website') {exit 1}; $r=Invoke-RestMethod 'http://127.0.0.1:18080/ready' -TimeoutSec 8; if (-not $r.ready) {exit 1} } catch {exit 1}"
if errorlevel 1 (echo FastAPI website belum siap. Jalankan Hubungkan-Website.sh dari folder website di WSL. & goto :fail)
"%ADB%" devices -l
"%ADB%" -d get-state >nul 2>&1 || (echo Sambungkan satu HP lewat USB, nyalakan USB debugging dan izinkan komputer ini di layar HP. & goto :fail)
"%ADB%" -d reverse tcp:18080 tcp:18080 || goto :fail
set "APK=%~dp0DonorDarah-Website-Uji.apk"
if not "%~1"=="" set "APK=%~f1"
if exist "%APK%" goto :install
echo Membangun APK dari source Flutter...
pushd "%APP_ROOT%" || goto :fail
call flutter build apk --release --dart-define=DONOR_UJI_WSL=true
if errorlevel 1 (popd & goto :fail)
set "APK=%CD%\build\app\outputs\flutter-apk\app-release.apk"
popd
:install
"%ADB%" -d install -r "%APK%" || goto :fail
"%ADB%" -d shell am start -n id.donordarah.mobile.uji/id.donordarah.mobile.MainActivity || goto :fail
echo Donor Darah Uji 1.1 dibuka. Masuk dengan akun website di HP.
pause
exit /b 0
:fail
pause
exit /b 1
