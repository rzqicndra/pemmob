import hashlib
import os
import re
import secrets
import threading
from functools import lru_cache

import requests
from cachecontrol import CacheControl
from fastapi import APIRouter, HTTPException, Request
from google.auth import exceptions
from google.auth.transport.requests import Request as GoogleRequest
from google.oauth2 import id_token
from sqlalchemy import column, delete, insert, inspect, select, table, update
from sqlalchemy.exc import IntegrityError

from . import auth, db as d, forms, security as sec

router = APIRouter(prefix="/v1/auth")
_transport = threading.local()
web_users = table("users", column("id"), column("google_id"))


@lru_cache(maxsize=8)
def website_has_google(engine):
    return any(field["name"] == "google_id" for field in inspect(engine).get_columns("users"))


def identity_conflict():
    return HTTPException(409, "Identitas Google berbeda dari akun yang tersimpan. Hubungi pengelola.")


def audience():
    value = os.environ.get("GOOGLE_WEB_CLIENT_ID", "").strip()
    return value if re.fullmatch(r"[A-Za-z0-9_-]+\.apps\.googleusercontent\.com", value) else None


def certificates_request(*args, **kwargs):
    if not hasattr(_transport, "request"):
        _transport.request = GoogleRequest(session=CacheControl(requests.Session()))
    kwargs["timeout"] = 6
    return _transport.request(*args, **kwargs)


def identity(token, client_id):
    try:
        info = id_token.verify_oauth2_token(token, certificates_request, audience=client_id)
    except (exceptions.TransportError, requests.RequestException) as exc:
        raise HTTPException(503, "Google belum dapat dihubungi. Coba kembali.") from exc
    except (ValueError, exceptions.GoogleAuthError) as exc:
        raise HTTPException(401, "Sesi Google tidak valid. Pilih akun kembali.") from exc
    subject, email = info.get("sub"), info.get("email")
    if (not isinstance(subject, str) or not 1 <= len(subject) <= 255 or
            not isinstance(email, str) or len(email) > 254 or
            not re.fullmatch(r"[^\s@]+@[^\s@]+\.[^\s@]+", email) or
            info.get("email_verified") is not True):
        raise HTTPException(401, "Gunakan akun Google dengan email terverifikasi.")
    email = email.lower()
    authoritative = email.endswith("@gmail.com") or bool(info.get("hd"))
    return subject, email, authoritative


@router.get("/providers")
def providers():
    return {"google_client_id": audience()}


@router.post("/google")
def google(body: forms.GoogleLogin, req: Request):
    client_id = audience()
    if not client_id:
        raise HTTPException(503, "Masuk dengan Google belum tersedia.")
    sec.throttle(req, req.client.host if req.client else "unknown", "google-identity", 60)
    subject, email, authoritative = identity(body.id_token, client_id)
    sec.throttle(req, email, "google", 12)
    fingerprint = hashlib.sha256(subject.encode()).hexdigest()
    web_enabled = website_has_google(req.app.state.engine)
    code = None
    try:
        with req.app.state.engine.begin() as c:
            local_id = c.scalar(select(d.google_identities.c.user_id).where(
                d.google_identities.c.subject_hash == fingerprint
            ).with_for_update())
            web_link = None
            if web_enabled:
                web_link = c.execute(select(web_users).where(
                    web_users.c.google_id == subject
                ).with_for_update()).first()
                if web_link and (web_link.google_id != subject or local_id not in (None, web_link.id)):
                    raise identity_conflict()
            linked = web_link.id if web_link else local_id
            users = select(d.users)
            user = c.execute(users.where(
                d.users.c.id == linked if linked is not None else d.users.c.email == email
            ).with_for_update()).first()
            if linked is not None and (user is None or user.email.strip().lower() != email):
                raise identity_conflict()
            if user is not None and web_enabled and not web_link:
                previous = c.scalar(select(web_users.c.google_id).where(web_users.c.id == user.id))
                if previous not in (None, ""):
                    raise identity_conflict()
            if user is None:
                if body.registration is None:
                    return {"step": "complete_profile", "email": email}
                uid = auth.create_account(c, body.registration, email, secrets.token_urlsafe(36), authoritative)
                user = c.execute(users.where(d.users.c.id == uid)).one()
                if not authoritative:
                    code = sec.issue(c, email, "verify")
            elif linked is None:
                if user.status != "active" or sec.roles(c, user.id) not in ({"donor"}, {"pemohon_donor"}):
                    raise HTTPException(403, "Akun ini tidak memiliki akses aplikasi.")
                if not body.password:
                    return {"step": "confirm_password", "email": email}
                if not sec.matches(body.password, user.password):
                    raise HTTPException(401, "Kata sandi akun belum sesuai.")
                sec.role(c, user)
            if linked is None:
                previous_hash = c.scalar(select(d.google_identities.c.subject_hash).where(
                    d.google_identities.c.user_id == user.id
                ).with_for_update())
                if previous_hash is not None and previous_hash != fingerprint:
                    raise identity_conflict()
                if (code is not None or not web_enabled) and previous_hash is None:
                    c.execute(insert(d.google_identities).values(subject_hash=fingerprint, user_id=user.id))
            if code is None:
                role = sec.role(c, user)
                if web_enabled and not web_link:
                    c.execute(update(web_users).where(web_users.c.id == user.id).values(google_id=subject))
                if web_enabled and local_id is not None:
                    c.execute(delete(d.google_identities).where(d.google_identities.c.subject_hash == fingerprint))
                c.execute(update(d.users).where(d.users.c.id == user.id).values(terakhir_login_pada=d.now()))
                return {**sec.new_session(c, user), "profile": auth.profile(c, user.id, role)}
    except IntegrityError as exc:
        raise HTTPException(409, "Akun atau nomor izin sudah digunakan. Muat ulang dan coba kembali.") from exc
    try:
        req.app.state.mailer(email, code, "verify")
    except HTTPException:
        pass
    return {"step": "verify_email", "email": email}
