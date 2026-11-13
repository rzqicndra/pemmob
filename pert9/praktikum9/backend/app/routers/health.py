from datetime import datetime

from fastapi import APIRouter

router = APIRouter(tags=["health"])


@router.get("/")
def beranda():
    return {"pesan": "Selamat datang di TabungKu API. Dokumentasi: /docs"}


@router.get("/health")
def health():
    # Sesuai checkpoint praktikum: API hidup; belum memeriksa database.
    return {
        "status": "ok",
        "waktu_server": datetime.now().isoformat(timespec="seconds"),
    }
