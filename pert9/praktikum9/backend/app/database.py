from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, sessionmaker

from .config import settings

engine = create_engine(settings.database_url, pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)


class Base(DeclarativeBase):
    """Kelas induk semua tabel."""


def get_db():
    """Satu Session per request, ditutup dalam semua kondisi."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
