import os
from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from sqlalchemy import inspect
from sqlalchemy.exc import IntegrityError, OperationalError
from . import auth, db, google_login, security, service


def make_app(engine=None, mailer=None):
    @asynccontextmanager
    async def lifespan(app):
        security.key()
        db.zone()
        if os.getenv("WEBSITE_HASH_DRIVER", "bcrypt") not in ("bcrypt", "argon2id"):
            raise RuntimeError("Periksa WEBSITE_HASH_DRIVER.")
        app.state.engine = engine or db.engine_for(os.environ["DATABASE_URL"])
        app.state.mailer = mailer or security.mail
        try:
            yield
        finally:
            if engine is None:
                app.state.engine.dispose()

    app = FastAPI(
        title="Donor Darah",
        version="1.1",
        docs_url=None,
        redoc_url=None,
        openapi_url=None,
        lifespan=lifespan,
    )

    @app.middleware("http")
    async def headers(req: Request, call_next):
        if req.method in ("POST", "PUT"):
            try:
                n = int(req.headers.get("content-length", "0"))
            except ValueError:
                return JSONResponse({"detail": "Panjang data tidak valid."}, 400)
            if n > 5 * 1024 * 1024:
                return JSONResponse({"detail": "Lampiran terlalu besar."}, 413)
            if (
                "transfer-encoding" in req.headers
                and "content-length" not in req.headers
            ):
                return JSONResponse({"detail": "Content-Length diperlukan."}, 411)
        response = await call_next(req)
        response.headers["Cache-Control"] = "no-store"
        response.headers["X-Content-Type-Options"] = "nosniff"
        return response

    @app.exception_handler(RequestValidationError)
    async def invalid(req, err):
        return JSONResponse(
            {
                "detail": "Periksa isian "
                + ", ".join(str(e["loc"][-1]) for e in err.errors()[:4])
                + "."
            },
            422,
        )

    @app.exception_handler(IntegrityError)
    async def conflict(req, err):
        return JSONResponse(
            {"detail": "Data telah berubah atau sudah digunakan. Periksa kembali."}, 409
        )

    @app.exception_handler(OperationalError)
    async def unavailable(req, err):
        return JSONResponse({"detail": "Database belum tersedia. Coba lagi."}, 503)

    @app.get("/health")
    def health():
        return {"service": "donor-darah-mobile", "api": 1, "mode": os.getenv("DONOR_DATA_MODE", "standalone")}

    @app.get("/ready")
    def ready(req: Request):
        info = inspect(req.app.state.engine)
        ok = all(
            info.has_table(t.name)
            and set(t.c.keys()) <= {col["name"] for col in info.get_columns(t.name)}
            for t in [*db.domain.tables.values(), *db.mobile.tables.values()]
        )
        return JSONResponse({"ready": ok}, 200 if ok else 503)

    app.include_router(google_login.router)
    app.include_router(auth.router)
    app.include_router(service.router)
    return app


app = make_app()
