from datetime import date
from typing import Literal
from fastapi import APIRouter, Depends, HTTPException, Query, Response
from fastapi.exceptions import RequestValidationError
from pydantic import ValidationError
from sqlalchemy import func, select
from sqlalchemy.orm import Session
from ..database import get_db
from ..models import Kegiatan, Tipe
from ..schemas import KegiatanInput, KegiatanOut, KegiatanPatch

router = APIRouter(prefix='/kegiatan', tags=['kegiatan'])


def ambil(db, kegiatan_id):
    k = db.get(Kegiatan, kegiatan_id)
    if k is None:
        raise HTTPException(404, 'Kegiatan tidak ditemukan')
    return k


@router.get('', response_model=list[KegiatanOut])
def daftar(response: Response, tanggal: date | None = None, tipe: Tipe | None = None,
           q: str | None = None, selesai: bool | None = None,
           urut: Literal['terbaru', 'terlama'] = 'terbaru', limit: int = Query(50, ge=1, le=200),
           offset: int = Query(0, ge=0), db: Session = Depends(get_db)):
    stmt = select(Kegiatan)
    if tanggal is not None:
        stmt = stmt.where(Kegiatan.tanggal == tanggal)
    if tipe is not None:
        stmt = stmt.where(Kegiatan.tipe == tipe)
    if q:
        stmt = stmt.where(Kegiatan.judul.contains(q, autoescape=True))
    if selesai is not None:
        stmt = stmt.where(Kegiatan.selesai == selesai)
    response.headers['X-Total-Count'] = str(db.scalar(select(func.count()).select_from(stmt.subquery())))
    order = Kegiatan.id.desc() if urut == 'terbaru' else Kegiatan.id.asc()
    return db.scalars(stmt.order_by(order).limit(limit).offset(offset)).all()


@router.post('', response_model=KegiatanOut, status_code=201)
def tambah(data: KegiatanInput, db: Session = Depends(get_db)):
    k = Kegiatan(**data.model_dump())
    db.add(k)
    db.commit()
    db.refresh(k)
    return k


@router.get('/{kegiatan_id}', response_model=KegiatanOut)
def detail(kegiatan_id: int, db: Session = Depends(get_db)):
    return ambil(db, kegiatan_id)


def simpan(db, k, data):
    for key, value in data.model_dump().items():
        setattr(k, key, value)
    db.commit()
    db.refresh(k)
    return k


@router.put('/{kegiatan_id}', response_model=KegiatanOut)
def ubah(kegiatan_id: int, data: KegiatanInput, db: Session = Depends(get_db)):
    return simpan(db, ambil(db, kegiatan_id), data)


@router.patch('/{kegiatan_id}', response_model=KegiatanOut)
def ubah_sebagian(kegiatan_id: int, data: KegiatanPatch, db: Session = Depends(get_db)):
    k = ambil(db, kegiatan_id)
    gabungan = KegiatanOut.model_validate(k).model_dump()
    gabungan.update(data.model_dump(exclude_unset=True))
    try:
        valid = KegiatanInput.model_validate(gabungan)
    except ValidationError as e:
        raise RequestValidationError(e.errors(include_url=False, include_context=False)) from e
    return simpan(db, k, valid)


@router.delete('/{kegiatan_id}', status_code=204)
def hapus(kegiatan_id: int, db: Session = Depends(get_db)):
    db.delete(ambil(db, kegiatan_id))
    db.commit()
    return Response(status_code=204)
