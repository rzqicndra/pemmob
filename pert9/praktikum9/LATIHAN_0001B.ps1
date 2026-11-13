# Jalankan hanya setelah migrasi 0001 berjalan sehat, dan database sudah dibackup.
# Latihan 5.3 bersifat sementara; skrip akan melakukan downgrade dan menghapus 0001b.
param([switch]$SkipPause)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$modelPath = Join-Path $PSScriptRoot 'backend\app\models.py'
$versionFolder = Join-Path $PSScriptRoot 'backend\alembic\versions'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$original = [System.IO.File]::ReadAllText($modelPath)

if ($original -match 'catatan:\s*Mapped') {
    throw 'Model sudah memiliki field catatan. Hentikan dan periksa keadaan Alembic terlebih dahulu.'
}
if (Get-ChildItem $versionFolder -Filter '0001b*' -ErrorAction SilentlyContinue) {
    throw 'Sudah ada berkas revisi 0001b. Periksa dulu sebelum menjalankan latihan.'
}

function Check-Code($CommandName, [string[]]$Arguments) {
    & $CommandName @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$CommandName gagal dengan kode $LASTEXITCODE" }
}

$aktif = $false
$revisiDibuat = $false
try {
    $updated = $original.Replace(
        'from sqlalchemy import Date, DateTime, Enum, String, func',
        'from sqlalchemy import Date, DateTime, Enum, String, Text, func'
    )
    $target = '    kategori: Mapped[str] = mapped_column(String(30), default="-")'
    if (-not $updated.Contains($target)) { throw 'Struktur models.py tidak sesuai script latihan.' }
    $updated = $updated.Replace($target, $target + "`n" + '    catatan: Mapped[str | None] = mapped_column(Text, nullable=True)')
    [System.IO.File]::WriteAllText($modelPath, $updated, $utf8)

    Check-Code 'docker' @('compose', 'exec', '-T', 'api', 'alembic', 'revision', '--autogenerate', '--rev-id', '0001b', '-m', 'tambah_catatan')
    $revisiDibuat = $true
    Check-Code 'docker' @('compose', 'exec', '-T', 'api', 'alembic', 'upgrade', 'head')
    $aktif = $true
    Check-Code 'docker' @('compose', 'exec', '-T', 'api', 'alembic', 'current')
    Write-Host 'Kolom catatan telah ditambahkan. Ambil screenshot di Adminer (tabel kegiatan).'
    if (-not $SkipPause) { [void](Read-Host 'Setelah screenshot selesai, tekan Enter untuk downgrade dan hapus revisi') }
} finally {
    if ($aktif) {
        Check-Code 'docker' @('compose', 'exec', '-T', 'api', 'alembic', 'downgrade', '-1')
    }
    [System.IO.File]::WriteAllText($modelPath, $original, $utf8)
    if ($revisiDibuat -and $aktif) {
        Get-ChildItem $versionFolder -Filter '0001b*' | Remove-Item -Force
        Check-Code 'docker' @('compose', 'exec', '-T', 'api', 'alembic', 'check')
        Write-Host 'Latihan selesai; kembali ke revisi 0001 dan model awal.'
    } else {
        Write-Warning 'Jika revisi 0001b sempat dibuat tetapi upgrade gagal, periksa folder versions secara manual.'
    }
}
