import enum
from datetime import date, datetime
from sqlalchemy import Date, DateTime, Enum, String, func, false
from sqlalchemy.orm import Mapped, mapped_column
from .database import Base


class Tipe(str, enum.Enum):
    tanpa = 'tanpa'
    pemasukan = 'pemasukan'
    pengeluaran = 'pengeluaran'


class Kegiatan(Base):
    __tablename__ = 'kegiatan'
    id: Mapped[int] = mapped_column(primary_key=True)
    judul: Mapped[str] = mapped_column(String(100))
    tanggal: Mapped[date] = mapped_column(Date, index=True)
    selesai: Mapped[bool] = mapped_column(default=False, server_default=false())
    tipe: Mapped[Tipe] = mapped_column(Enum(Tipe, name='tipe'), default=Tipe.tanpa, server_default='tanpa')
    nominal: Mapped[int] = mapped_column(default=0, server_default='0')
    kategori: Mapped[str] = mapped_column(String(30), default='-', server_default='-')
    created_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime, server_default=func.now(), onupdate=func.now())
