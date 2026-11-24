@echo off
setlocal EnableExtensions DisableDelayedExpansion
where wsl.exe >nul 2>&1 || (echo WSL belum tersedia. & goto :fail)
set "SCRIPT="
for /f "delims=" %%P in ('wsl.exe --exec wslpath -u "%~dp0Hubungkan-Website.sh"') do set "SCRIPT=%%P"
if not defined SCRIPT (echo WSL gagal membaca lokasi paket ini. & goto :fail)
set "WEBSITE=--cari"
if not "%~1"=="" set "WEBSITE=%~1"
wsl.exe --exec bash "%SCRIPT%" "%WEBSITE%"
if errorlevel 1 goto :fail
call "%~dp0Coba-HP-Windows.cmd"
exit /b %errorlevel%
:fail
echo Periksa pesan di atas. Cara manual tersedia di README.md.
pause
exit /b 1
