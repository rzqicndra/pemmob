from fastapi import FastAPI
from .routers import health, kegiatan, laporan

app = FastAPI(title='TabungKu API — Tugas 9', version='0.3.0')
app.include_router(health.router)
app.include_router(kegiatan.router)
app.include_router(laporan.router)
