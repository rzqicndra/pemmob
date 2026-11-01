from sqlalchemy import create_engine

from .config import settings

# Membuat engine; koneksi sesungguhnya baru digunakan saat diperlukan.
engine = create_engine(settings.database_url, pool_pre_ping=True)