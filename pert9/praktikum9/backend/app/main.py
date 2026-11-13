from fastapi import FastAPI

from .routers import health, kegiatan

app = FastAPI(title="TabungKu API", version="0.2.0")
app.include_router(health.router)
app.include_router(kegiatan.router)
