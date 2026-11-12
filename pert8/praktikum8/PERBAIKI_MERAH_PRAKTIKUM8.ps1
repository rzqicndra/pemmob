#requires -Version 5.1
# Praktikum 8 A-F: periksa dan perbaiki environment editor Python.
# Script ini TIDAK menambah fitur Tugas 8 dan TIDAK mengubah kode Flutter.
# Cara pakai dari root praktikum8:
# powershell -NoProfile -ExecutionPolicy Bypass -File .\PERBAIKI_MERAH_PRAKTIKUM8.ps1
# Untuk menambahkan file sumber ke staging Git (hanya bila Git siap):
# powershell -NoProfile -ExecutionPolicy Bypass -File .\PERBAIKI_MERAH_PRAKTIKUM8.ps1 -StageGit

[CmdletBinding()]
param([switch]$StageGit, [switch]$LewatiPip)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not (Test-Path -LiteralPath (Join-Path $Root 'pubspec.yaml')) -or
    -not (Test-Path -LiteralPath (Join-Path $Root 'backend/app'))) {
    throw 'Letakkan script ini di root folder praktikum8, sejajar pubspec.yaml dan backend/.'
}

$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$Backup = Join-Path $Root ('.backup-praktikum8/perbaikan-python-' + $Stamp)
$Log = New-Object System.Collections.Generic.List[string]
$Log.Add('PERBAIKAN EDITOR PYTHON - PRAKTIKUM 8 A-F')
$Log.Add('Root: ' + $Root)

function Save-Code {
    param([string]$RelativePath, [AllowEmptyString()][string]$Content)
    $Dest = Join-Path $Root $RelativePath
    $Folder = Split-Path -Parent $Dest
    if (-not (Test-Path -LiteralPath $Folder)) {
        New-Item -ItemType Directory -Path $Folder -Force | Out-Null
    }
    if (Test-Path -LiteralPath $Dest -PathType Leaf) {
        $Previous = [System.IO.File]::ReadAllText($Dest)
        if ($Previous -ceq $Content) {
            Write-Host "SUDAH BENAR: $RelativePath" -ForegroundColor Green
            return
        }
        $BackupPath = Join-Path $Backup $RelativePath
        $BackupDir = Split-Path -Parent $BackupPath
        New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
        Copy-Item -LiteralPath $Dest -Destination $BackupPath -Force
        Write-Host "DIPERBAIKI (+backup): $RelativePath" -ForegroundColor Yellow
    } else {
        Write-Host "DIBUAT: $RelativePath" -ForegroundColor Cyan
    }
    [System.IO.File]::WriteAllText($Dest, $Content, $Utf8)
}

# Sesuai Modul 8 Bagian B: modul sengaja hanya memakai 2 endpoint.
Save-Code 'backend/app/__init__.py' ''
Save-Code 'backend/app/config.py' @'
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """Konfigurasi dibaca dari environment variable Docker Compose."""

    database_url: str = (
        "mysql+pymysql://tabungku:rahasia_tabungku@localhost:3307/tabungku"
    )


settings = Settings()
'@
Save-Code 'backend/app/database.py' @'
from sqlalchemy import create_engine

from .config import settings

# Membuat engine; koneksi sesungguhnya baru digunakan saat diperlukan.
engine = create_engine(settings.database_url, pool_pre_ping=True)
'@
Save-Code 'backend/app/main.py' @'
from datetime import datetime

from fastapi import FastAPI

app = FastAPI(title="TabungKu API", version="0.1.0")


@app.get("/")
def beranda():
    return {"pesan": "Selamat datang di TabungKu API. Dokumentasi: /docs"}


@app.get("/health")
def health():
    """Memeriksa apakah server API berjalan (Modul 8 Bagian B-F)."""
    return {
        "status": "ok",
        "waktu_server": datetime.now().isoformat(timespec="seconds"),
    }
'@
Save-Code 'backend/requirements.txt' @'
fastapi==0.142.2
uvicorn[standard]==0.54.0
pydantic-settings==2.15.0
SQLAlchemy==2.1.3
PyMySQL==1.2.3
cryptography==50.0.2
'@

# Jangan biarkan environment Python atau backup ikut Git.
$Ignore = Join-Path $Root '.gitignore'
$IgnoreText = if (Test-Path -LiteralPath $Ignore) {
    [System.IO.File]::ReadAllText($Ignore)
} else { '' }
foreach ($Pattern in @('.env', '.venv/', '.backup-praktikum8/')) {
    if (-not (($IgnoreText -split "`r?`n") -contains $Pattern)) {
        $IgnoreText += "`r`n$Pattern"
    }
}
if ($IgnoreText.Length -gt 0) {
    [System.IO.File]::WriteAllText($Ignore, $IgnoreText.Trim() + "`r`n", $Utf8)
}

# Hilangkan warning lint lama bila konfigurasi project masih menunjuk
# flutter_lints yang tidak di-install.
$LintFile = Join-Path $Root 'analysis_options.yaml'
if (Test-Path -LiteralPath $LintFile) {
    $LintText = [System.IO.File]::ReadAllText($LintFile)
    if ($LintText -match 'package:flutter_lints/flutter\.yaml') {
        Save-Code 'analysis_options.yaml' @'
linter:
  rules:
    - avoid_print
    - prefer_final_fields
'@
    }
}

Write-Host ''
Write-Host 'MEMERIKSA PYTHON LOKAL...' -ForegroundColor Cyan
function Test-PythonVersion {
    param([string]$Command, [string[]]$Prefix)
    $OldAction = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $Command @Prefix -c 'import sys; assert sys.version_info >= (3, 10)' *> $null
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    } finally {
        $ErrorActionPreference = $OldAction
    }
}
$Python = $null
$PythonPrefix = @()
if (Get-Command py -ErrorAction SilentlyContinue) {
    if (Test-PythonVersion 'py' @('-3.12')) {
        $Python = 'py'; $PythonPrefix = @('-3.12')
    } elseif (Test-PythonVersion 'py' @('-3')) {
        $Python = 'py'; $PythonPrefix = @('-3')
    }
}
if (-not $Python -and (Get-Command python -ErrorAction SilentlyContinue)) {
    if (Test-PythonVersion 'python' @()) { $Python = 'python' }
}

if ($Python) {
    $VenvPath = Join-Path $Root 'backend/.venv'
    $PythonExe = Join-Path $VenvPath 'Scripts/python.exe'
    if (-not (Test-Path -LiteralPath $PythonExe)) {
        Write-Host 'Membuat virtual environment Python...' -ForegroundColor Cyan
        & $Python @PythonPrefix -m venv $VenvPath
        if ($LASTEXITCODE -ne 0) { throw 'Gagal membuat Python virtual environment.' }
    }
    Write-Host ('Interpreter: ' + $PythonExe) -ForegroundColor Green
    $Log.Add('Python interpreter: ' + $PythonExe)
    if (-not $LewatiPip) {
        Write-Host 'Memasang dependensi sesuai requirements.txt...' -ForegroundColor Cyan
        & $PythonExe -m pip install --disable-pip-version-check -r (Join-Path $Root 'backend/requirements.txt')
        if ($LASTEXITCODE -ne 0) {
            $Log.Add('Pip: GAGAL. Periksa koneksi internet dan versi Python.')
            Write-Warning 'pip install gagal. Coba jalankan perintah pip di bawah secara manual.'
        } else {
            $Log.Add('Pip: BERHASIL')
        }
    }
    & $PythonExe -m compileall -q (Join-Path $Root 'backend/app')
    if ($LASTEXITCODE -ne 0) { throw 'Sintaks Python backend tidak valid.' }
    $Log.Add('Python syntax: BERHASIL')
    $OldPythonPath = $env:PYTHONPATH
    $env:PYTHONPATH = Join-Path $Root 'backend'
    try {
        & $PythonExe -c 'from app.main import app; from app.database import engine; print("IMPORT PYTHON BERHASIL")'
        if ($LASTEXITCODE -ne 0) {
            Write-Warning 'Import lokal belum berhasil. Pastikan pip berhasil memasang dependensi.'
            $Log.Add('Import Python: GAGAL')
        } else {
            $Log.Add('Import Python: BERHASIL')
        }
    } finally {
        $env:PYTHONPATH = $OldPythonPath
    }
} else {
    Write-Warning 'Python lokal (minimal 3.10) tidak ditemukan. Backend tetap dapat berjalan melalui Docker.'
    $Log.Add('Python lokal: TIDAK DITEMUKAN. Gunakan Docker atau install Python 3.12.')
}

Write-Host ''
Write-Host 'MEMERIKSA FILE FLUTTER...' -ForegroundColor Cyan
$Need = @(
    'lib/main.dart',
    'lib/config/api_config.dart',
    'lib/services/health_service.dart',
    'lib/pages/status_server_page.dart',
    'lib/pages/pengaturan_page.dart',
    'docker-compose.yml',
    '.env.example'
)
foreach ($Relative in $Need) {
    $File = Join-Path $Root $Relative
    if ((Test-Path -LiteralPath $File -PathType Leaf) -and
        ((Get-Item -LiteralPath $File).Length -gt 0)) {
        Write-Host ('OK: ' + $Relative) -ForegroundColor Green
    } else {
        Write-Warning ('BELUM ADA/KOSONG: ' + $Relative)
        $Log.Add('BELUM ADA/KOSONG: ' + $Relative)
    }
}

if ($StageGit) {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Warning 'Git tidak ditemukan. File merah di panel Project tidak diubah.'
    } else {
        Push-Location $Root
        try {
            & git rev-parse --is-inside-work-tree *> $null
            if ($LASTEXITCODE -eq 0) {
                $Unmerged = @(& git diff --name-only --diff-filter=U)
                if ($Unmerged.Count -gt 0) {
                    Write-Warning 'Ada konflik Git. Tidak melakukan staging otomatis.'
                } else {
                    & git add -- backend lib test .gitignore .env.example docker-compose.yml pubspec.yaml analysis_options.yaml README.md
                    if ($LASTEXITCODE -eq 0) {
                        Write-Host 'File source telah ditambahkan ke Git staging (BELUM commit).' -ForegroundColor Green
                    }
                }
            } else {
                Write-Warning 'Proyek belum memiliki repository Git.'
            }
        } finally {
            Pop-Location
        }
    }
}

$Report = Join-Path $Root 'HASIL_PERBAIKAN_PYTHON.txt'
[System.IO.File]::WriteAllLines($Report, $Log.ToArray(), $Utf8)
Write-Host ''
Write-Host ('SELESAI. Laporan: ' + $Report) -ForegroundColor Cyan
Write-Host 'Pilih backend/.venv/Scripts/python.exe sebagai Python Interpreter bila menu tersebut tersedia di IDE.' -ForegroundColor Yellow
Write-Host 'Jika Android Studio tidak menyediakan Python Interpreter, buka folder backend di VS Code.' -ForegroundColor Yellow
Write-Host 'Untuk menjalankan backend: docker compose up -d --build' -ForegroundColor Yellow
