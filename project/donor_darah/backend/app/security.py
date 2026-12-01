import hashlib, hmac, os, secrets, smtplib, ssl, uuid
from datetime import timedelta, timezone
from email.message import EmailMessage
import base64, json
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from functools import lru_cache
import bcrypt, jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerificationError, InvalidHashError
from fastapi import Depends, HTTPException, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select, insert, update, delete
from sqlalchemy.dialects.mysql import insert as my_insert
from sqlalchemy.dialects.sqlite import insert as lite_insert
from . import db as d

MODEL = r"App\Models\User"
PUBLIC = ("donor", "pemohon_donor")
ISSUER = "donor-darah-api"
AUD = "donor-darah-android"
bearer = HTTPBearer(auto_error=False)


def key():
    val = os.getenv("JWT_SECRET", "")
    if len(val.encode()) < 32:
        raise RuntimeError("JWT_SECRET minimal 32 byte acak.")
    return val


def digest(v):
    return hmac.new(key().encode(), v.encode(), hashlib.sha256).hexdigest()


def expired():
    return HTTPException(401, "Sesi berakhir. Silakan masuk kembali.")


def hash_pw(pw):
    if os.getenv("WEBSITE_HASH_DRIVER", "bcrypt") == "argon2id":
        return PasswordHasher().hash(pw)
    raw = pw.encode()
    if len(raw) > 72:
        raise HTTPException(422, "Kata sandi maksimal 72 byte untuk akun ini.")
    return bcrypt.hashpw(raw, bcrypt.gensalt(12)).decode().replace("$2b$", "$2y$", 1)


@lru_cache(1)
def dummy():
    return bcrypt.hashpw(secrets.token_bytes(24), bcrypt.gensalt(12)).decode()


def matches(pw, hashed):
    try:
        if hashed.startswith("$argon2"):
            return PasswordHasher().verify(hashed, pw)
        return bcrypt.checkpw(pw.encode()[:72], hashed.encode())
    except (ValueError, VerificationError, InvalidHashError):
        return False


def roles(c, uid):
    r, m = d.roles.c, d.membership.c
    return set(
        c.scalars(
            select(r.name)
            .select_from(d.roles.join(d.membership, r.id == m.role_id))
            .where(m.model_id == uid, m.model_type == MODEL, r.guard_name == "web")
        )
    )


def role(c, u):
    if u.status != "active":
        raise HTTPException(403, "Akun sedang dibatasi oleh pengelola.")
    names = roles(c, u.id)
    if len(names) != 1 or not names.issubset(PUBLIC):
        raise HTTPException(403, "Akun ini menggunakan panel web.")
    if not u.email_verified_at:
        raise HTTPException(403, "Verifikasi email terlebih dahulu.", headers={"X-Auth-Action": "verify_email"})
    return next(iter(names))


def tokens(uid, sid, raw):
    now = d.utc().replace(tzinfo=timezone.utc)
    access = jwt.encode(
        dict(
            iss=ISSUER,
            aud=AUD,
            sub=str(uid),
            sid=sid,
            iat=now,
            exp=now + timedelta(minutes=15),
            typ="access",
        ),
        key(),
        algorithm="HS256",
    )
    return dict(
        access_token=access,
        refresh_token=f"{sid}.{raw}",
        token_type="bearer",
        expires_in=900,
    )


def new_session(c, user):
    sid, raw = str(uuid.uuid4()), secrets.token_urlsafe(40)
    c.execute(delete(d.sessions).where(d.sessions.c.expires_at <= d.utc()))
    c.execute(
        insert(d.sessions).values(
            id=sid,
            user_id=user.id,
            refresh_hash=digest(raw),
            credential_hash=digest(user.password),
            expires_at=d.utc() + timedelta(days=14),
        )
    )
    return tokens(user.id, sid, raw)


def session(c, sid, lock=False):
    m = d.sessions.c
    q = (
        select(d.users, m.credential_hash, m.refresh_hash)
        .select_from(d.sessions.join(d.users, d.users.c.id == m.user_id))
        .where(m.id == sid, m.expires_at > d.utc())
    )
    row = c.execute(q.with_for_update() if lock else q).first()
    if not row or not hmac.compare_digest(row.credential_hash, digest(row.password)):
        raise expired()
    return row, role(c, row)


def identity(req: Request, cred: HTTPAuthorizationCredentials | None = Depends(bearer)):
    if not cred:
        raise expired()
    try:
        data = jwt.decode(
            cred.credentials,
            key(),
            algorithms=["HS256"],
            audience=AUD,
            issuer=ISSUER,
            options={"require": ["exp", "iat", "sid", "sub", "typ"]},
        )
        if data["typ"] != "access":
            raise expired()
        sid = str(uuid.UUID(data["sid"]))
    except (jwt.InvalidTokenError, TypeError, ValueError):
        raise expired()
    with req.app.state.engine.connect() as c:
        u, r = session(c, sid)
        if data["sub"] != str(u.id):
            raise expired()
        return u.id, r, sid


def require(who, r):
    if who[1] != r:
        raise HTTPException(403, "Akun tidak memiliki akses ke tindakan ini.")


def throttle(req, email, scope, limit):
    now = d.utc()
    t = d.limits
    for suffix, val, maximum in [
        ("ip", req.client.host if req.client else "unknown", max(30, 5 * limit)),
        ("email", email, limit),
    ]:
        k = digest(f"{scope}:{suffix}:{val}")
        with req.app.state.engine.begin() as c:
            vs = dict(key_id=k, hits=0, until_at=now + timedelta(minutes=5))
            if c.dialect.name == "mysql":
                c.execute(my_insert(t).values(**vs).on_duplicate_key_update(key_id=k))
            else:
                c.execute(
                    lite_insert(t)
                    .values(**vs)
                    .on_conflict_do_nothing(index_elements=["key_id"])
                )
            row = c.execute(select(t).where(t.c.key_id == k).with_for_update()).one()
            n, until = (
                (1, now + timedelta(minutes=5))
                if now >= row.until_at
                else (row.hits + 1, row.until_at)
            )
            if n > maximum:
                raise HTTPException(
                    429,
                    "Terlalu banyak percobaan. Coba kembali nanti.",
                    headers={
                        "Retry-After": str(max(1, int((until - now).total_seconds())))
                    },
                )
            c.execute(update(t).where(t.c.key_id == k).values(hits=n, until_at=until))
            if secrets.randbelow(128) == 0:
                c.execute(delete(t).where(t.c.until_at < now - timedelta(days=1)))


def issue(c, email, purpose):
    k = digest(purpose + ":" + email)
    code = f"{secrets.randbelow(1_000_000):06d}"
    t = d.challenges
    c.execute(delete(t).where(t.c.key_id == k))
    c.execute(
        insert(t).values(
            key_id=k,
            digest=digest(k + code),
            tries=0,
            expires_at=d.utc() + timedelta(minutes=10),
        )
    )
    if os.getenv("MOBILE_MAIL_MODE") == "laravel":
        nonce = secrets.token_bytes(12)
        cipher = AESGCM(base64.b64decode(os.environ["MOBILE_MAIL_KEY"], validate=True))
        body = nonce + cipher.encrypt(nonce, json.dumps([email, purpose, code]).encode(), k.encode())
        c.execute(delete(d.mail_outbox).where(d.mail_outbox.c.key_id == k))
        c.execute(insert(d.mail_outbox).values(
            key_id=k, digest=digest(k + code), payload=body, available_at=d.utc(),
            expires_at=d.utc() + timedelta(minutes=10),
        ))
    return code


def consume(c, email, purpose, code):
    k = digest(purpose + ":" + email)
    t = d.challenges
    row = c.execute(select(t).where(t.c.key_id == k).with_for_update()).first()
    if not row or row.tries >= 5 or row.expires_at <= d.utc():
        return False
    if not hmac.compare_digest(row.digest, digest(k + code)):
        c.execute(update(t).where(t.c.key_id == k).values(tries=row.tries + 1))
        return False
    c.execute(delete(t).where(t.c.key_id == k))
    return True


def mail(address, code, purpose):
    if os.getenv("MOBILE_MAIL_MODE") == "laravel":
        return  # The encrypted message is committed with the challenge.
    host = os.getenv("SMTP_HOST")
    sender = os.getenv("MAIL_FROM")
    if not host or not sender:
        raise HTTPException(503, "Pengiriman email belum dikonfigurasi.")
    msg = EmailMessage()
    msg["From"] = sender
    msg["To"] = address
    msg["Subject"] = "Donor Darah · " + (
        "Verifikasi akun" if purpose == "verify" else "Pemulihan akun"
    )
    msg.set_content(
        f"Kode Anda: {code}\nBerlaku selama 10 menit. Jangan bagikan kode ini."
    )
    mode = os.getenv("SMTP_MODE", "starttls")
    try:
        if mode not in ("ssl", "starttls"):
            raise ValueError()
        port = int(os.getenv("SMTP_PORT", "465" if mode == "ssl" else "587"))
        ctx = ssl.create_default_context()
        with (
            smtplib.SMTP_SSL(host, port, timeout=8, context=ctx)
            if mode == "ssl"
            else smtplib.SMTP(host, port, timeout=8)
        ) as smtp:
            if mode == "starttls":
                smtp.starttls(context=ctx)
            if os.getenv("SMTP_USER"):
                smtp.login(os.environ["SMTP_USER"], os.getenv("SMTP_PASSWORD", ""))
            smtp.send_message(msg)
    except (smtplib.SMTPException, OSError, ValueError) as exc:
        raise HTTPException(
            503, "Email belum terkirim. Gunakan kirim ulang kode."
        ) from exc
