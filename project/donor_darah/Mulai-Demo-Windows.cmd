@echo off
setlocal
cd /d "%~dp0backend" || exit /b 1
if not exist ".venv\Scripts\python.exe" (
    py -3.12 -m venv .venv
    if errorlevel 1 goto :python_error
)
".venv\Scripts\python.exe" -m pip install --disable-pip-version-check -r requirements.txt
if errorlevel 1 goto :failed
".venv\Scripts\python.exe" demo.py
if errorlevel 1 goto :failed
exit /b 0
:python_error
echo Pasang Python 3.12 dengan Python Launcher untuk Windows, lalu buka kembali berkas ini.
:failed
pause
exit /b 1

