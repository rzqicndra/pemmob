from datetime import datetime

from fastapi import APIRouter
from fastapi.responses import JSONResponse
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from ..database import engine

router = APIRouter(tags=["health"])


@router.get("/")
def beranda():
    return {"pesan": "TabungKu API Tugas 9. Dokumentasi: /docs"}


@router.get("/health")
def health():
    waktu = datetime.now().isoformat(timespec="seconds")

    try:
        with engine.connect() as connection:
            mysql_version = connection.execute(text("SELECT VERSION()")).scalar_one()
    except SQLAlchemyError:
        return JSONResponse(
            status_code=503,
            content={
                "status": "ok",
                "waktu_server": waktu,
                "database": "error",
                "mysql_version": None,
                "detail": "Database tidak dapat dihubungi",
            },
        )

    return {
        "status": "ok",
        "waktu_server": waktu,
        "database": "ok",
        "mysql_version": mysql_version,
    }


@router.get("/info")
def info():
    return {"nama_aplikasi": "TabungKu", "versi": "0.3.0", "zona_waktu": "Asia/Jakarta"}
