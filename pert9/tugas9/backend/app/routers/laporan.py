from datetime import date, timedelta
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import case, func, select
from sqlalchemy.orm import Session
from ..database import get_db
from ..models import Kegiatan, Tipe
from ..schemas import KategoriTotal, LaporanHarian, RingkasanHarian

router = APIRouter(prefix='/laporan', tags=['laporan'])


def agregat():
    """Ekspresi SQL: database menghitung seluruh jumlah, bukan Python."""
    return (
        func.count(Kegiatan.id).label('jumlah_kegiatan'),
        func.coalesce(func.sum(case((Kegiatan.selesai.is_(True), 1), else_=0)), 0).label('selesai'),
        func.coalesce(func.sum(case((Kegiatan.tipe == Tipe.pemasukan, Kegiatan.nominal), else_=0)), 0).label('pemasukan'),
        func.coalesce(func.sum(case((Kegiatan.tipe == Tipe.pengeluaran, Kegiatan.nominal), else_=0)), 0).label('pengeluaran'),
    )


def ringkasan(tanggal, row=None):
    angka = {k: int(row[k]) if row is not None else 0 for k in ('jumlah_kegiatan', 'selesai', 'pemasukan', 'pengeluaran')}
    return RingkasanHarian(tanggal=tanggal, **angka, tabungan=angka['pemasukan'] - angka['pengeluaran'])


@router.get('/harian', response_model=LaporanHarian)
def harian(tanggal: date = Query(examples=['2026-10-06']), db: Session = Depends(get_db)):
    row = db.execute(select(*agregat()).where(Kegiatan.tanggal == tanggal)).mappings().one()
    total = func.sum(Kegiatan.nominal).label('total')
    kategori = db.execute(select(Kegiatan.kategori, total)
                          .where(Kegiatan.tanggal == tanggal, Kegiatan.tipe == Tipe.pengeluaran)
                          .group_by(Kegiatan.kategori).order_by(total.desc(), Kegiatan.kategori.asc())).all()
    return LaporanHarian(**ringkasan(tanggal, row).model_dump(),
                         per_kategori=[KategoriTotal(kategori=k, total=int(t)) for k, t in kategori])


@router.get('/rentang', response_model=list[RingkasanHarian])
def rentang(mulai: date = Query(examples=['2026-10-05']), sampai: date = Query(examples=['2026-10-07']),
            db: Session = Depends(get_db)):
    jumlah_hari = (sampai - mulai).days + 1
    if not 1 <= jumlah_hari <= 31:
        raise HTTPException(400, 'Rentang harus berurutan dan maksimal 31 hari (inklusif)')
    # Tepat satu query agregat GROUP BY tanggal, termasuk filter rentang.
    rows = db.execute(select(Kegiatan.tanggal, *agregat())
                      .where(Kegiatan.tanggal.between(mulai, sampai))
                      .group_by(Kegiatan.tanggal).order_by(Kegiatan.tanggal)).mappings()
    per_hari = {row['tanggal']: row for row in rows}
    # Loop hanya mengisi tanggal kosong, maksimal 31; tidak memuat baris kegiatan.
    return [ringkasan(hari, per_hari.get(hari)) for hari in
            (mulai + timedelta(days=i) for i in range(jumlah_hari))]
