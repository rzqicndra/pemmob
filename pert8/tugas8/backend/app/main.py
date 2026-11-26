from fastapi import FastAPI
from .routers import health

app = FastAPI(title="TabungKu API - Tugas 8", version="0.2.0")
app.include_router(health.router)
