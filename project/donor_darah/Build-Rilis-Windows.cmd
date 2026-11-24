@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "APP_ROOT=%~dp0"
if exist "%APP_ROOT%pubspec.yaml" goto :app_root_ready
if exist "%APP_ROOT%mobile\pubspec.yaml" set "APP_ROOT=%APP_ROOT%mobile\"
:app_root_ready
if "%~3"=="" goto :usage
if not "%~4"=="" goto :usage
if not exist "%APP_ROOT%android\key.properties" (
    echo Siapkan key.properties dan keystore milik klien sesuai README.md.
    exit /b 1
)
pushd "%APP_ROOT%" || exit /b 1
call flutter pub get
if errorlevel 1 goto :fail
call flutter analyze
if errorlevel 1 goto :fail
call flutter test
if errorlevel 1 goto :fail
call flutter build appbundle --release "--dart-define=API_BASE_URL=%~1" "--dart-define=PRIVACY_URL=%~2" "--dart-define=ACCOUNT_REQUEST_URL=%~3"
if errorlevel 1 goto :fail
if not exist "build\app\outputs\bundle\release\app-release.aab" goto :fail
echo AAB tersedia di "%CD%\build\app\outputs\bundle\release\app-release.aab"
popd
exit /b 0
:fail
popd
exit /b 1
:usage
echo Build-Rilis-Windows.cmd "https://api.domain-klien.invalid" "https://domain-klien.invalid/privasi" "https://domain-klien.invalid/hapus-akun"
echo Ganti ketiga URL contoh dengan alamat HTTPS aktif milik pengelola.
exit /b 2
