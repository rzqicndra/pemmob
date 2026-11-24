from datetime import date, datetime
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator
from .models import Tipe

KATEGORI_PENGELUARAN = ['Makan', 'Transport', 'Belajar', 'Hiburan', 'Lainnya']


class KegiatanBase(BaseModel):
    judul: str = Field(min_length=1, max_length=100, examples=['Makan siang'])
    tanggal: date = Field(examples=['2026-10-06'])
    selesai: bool = False
    tipe: Tipe = Tipe.tanpa
    nominal: int = Field(default=0, ge=0, le=2147483647, examples=[15000])
    kategori: str = '-'


class KegiatanInput(KegiatanBase):
    @field_validator('judul')
    @classmethod
    def judul_tidak_kosong(cls, v: str) -> str:
        if not v.strip():
            raise ValueError('judul wajib diisi')
        return v.strip()

    @model_validator(mode='after')
    def aturan_bisnis(self):
        if self.tipe == Tipe.tanpa:
            self.nominal, self.kategori = 0, '-'
        elif self.nominal <= 0:
            raise ValueError('nominal wajib lebih dari 0 untuk pemasukan/pengeluaran')
        elif self.tipe == Tipe.pemasukan:
            self.kategori = '-'
        elif self.kategori not in KATEGORI_PENGELUARAN:
            raise ValueError('kategori pengeluaran harus salah satu dari: ' + ', '.join(KATEGORI_PENGELUARAN))
        return self


class KegiatanPatch(BaseModel):
    judul: str | None = None
    tanggal: date | None = None
    selesai: bool | None = None
    tipe: Tipe | None = None
    nominal: int | None = None
    kategori: str | None = None


class KegiatanOut(KegiatanBase):
    model_config = ConfigDict(from_attributes=True)
    id: int
    created_at: datetime
    updated_at: datetime


class RingkasanHarian(BaseModel):
    tanggal: date
    jumlah_kegiatan: int
    selesai: int
    pemasukan: int
    pengeluaran: int
    tabungan: int


class KategoriTotal(BaseModel):
    kategori: str
    total: int


class LaporanHarian(RingkasanHarian):
    per_kategori: list[KategoriTotal]
