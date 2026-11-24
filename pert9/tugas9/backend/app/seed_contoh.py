"""Isi skenario Modul 7 secara idempoten; jangan menghapus data yang sudah ada."""
from datetime import date
from sqlalchemy import select
from .database import SessionLocal
from .models import Kegiatan, Tipe

TANGGAL = date(2026, 10, 6)
CONTOH = [
    ('Kuliah pagi dan makan siang', Tipe.pengeluaran, 15000, 'Makan', True),
    ('Pulang naik angkot', Tipe.pengeluaran, 10000, 'Transport', True),
    ('Kerja freelance desain poster', Tipe.pemasukan, 50000, '-', False),
    ('Belajar Flutter di perpustakaan', Tipe.tanpa, 0, '-', False),
]


def seed():
    with SessionLocal.begin() as db:
        rows = db.execute(select(Kegiatan.judul, Kegiatan.tipe, Kegiatan.nominal, Kegiatan.kategori, Kegiatan.selesai)
                          .where(Kegiatan.tanggal == TANGGAL)).all()
        if rows:
            if sorted(map(tuple, rows)) == sorted(CONTOH):
                print('Data contoh sudah lengkap; tidak ditambah ulang.')
                return
            raise SystemExit('Tanggal 2026-10-06 sudah berisi data berbeda. Tidak ada data yang dihapus atau ditambah. Gunakan database tugas9 yang bersih.')
        db.add_all([Kegiatan(tanggal=TANGGAL, judul=j, tipe=t, nominal=n, kategori=k, selesai=s)
                    for j, t, n, k, s in CONTOH])
    print('Empat kegiatan contoh Modul 7 berhasil ditambahkan.')


if __name__ == '__main__':
    seed()
