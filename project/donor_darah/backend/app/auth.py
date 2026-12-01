import hmac, secrets
from fastapi import APIRouter, Depends, HTTPException, Request
from sqlalchemy import select, insert, update, delete
from sqlalchemy.exc import IntegrityError
from . import db as d, forms as f, security as sec

router = APIRouter(prefix="/v1")


def number(prefix):
    return f"{prefix}-{d.now():%Y%m%d}-{secrets.token_hex(5).upper()}"


def profile(c, uid, r):
    user = (
        c.execute(
            select(d.users.c.name, d.users.c.email, d.users.c.nomor_telepon).where(
                d.users.c.id == uid
            )
        )
        .mappings()
        .one()
    )
    t = d.donors if r == "donor" else d.orgs
    row = c.execute(select(t).where(t.c.pengguna_id == uid)).mappings().first() or {}
    keys = (
        (
            "kode_pendonor",
            "tanggal_lahir",
            "jenis_kelamin",
            "golongan_darah",
            "rhesus",
            "bersedia_dihubungi",
        )
        if r == "donor"
        else (
            "kode_rumah_sakit",
            "nama_rumah_sakit",
            "nomor_izin",
            "status_verifikasi",
            "alasan_penolakan",
        )
    )
    return dict(
        **user, role=r, **{k: row.get(k) for k in (*keys, "alamat", "kota", "provinsi")}
    )


def save_profile(c, uid, r, body):
    try:
        body.check_for(r)
    except ValueError as e:
        raise HTTPException(422, str(e)) from e
    t = d.donors if r == "donor" else d.orgs
    row = (
        c.execute(select(t).where(t.c.pengguna_id == uid).with_for_update())
        .mappings()
        .first()
    )
    values = {k: getattr(body, k) for k in ("alamat", "kota", "provinsi")}
    if r == "donor":
        values.update(
            {
                k: getattr(body, k)
                for k in (
                    "tanggal_lahir",
                    "jenis_kelamin",
                    "golongan_darah",
                    "rhesus",
                    "bersedia_dihubungi",
                )
            }
        )
    else:
        values.update(
            nama_rumah_sakit=body.nama_rumah_sakit,
            nomor_izin=body.nomor_izin,
            nama_penanggung_jawab=body.name,
        )
        if not row or (
            row["status_verifikasi"] != "suspended"
            and (
                row["status_verifikasi"] == "rejected"
                or any(row[k] != v for k, v in values.items())
            )
        ):
            values.update(
                status_verifikasi="pending",
                alasan_penolakan=None,
                diverifikasi_oleh=None,
                diverifikasi_pada=None,
            )
    if row:
        c.execute(
            update(t).where(t.c.id == row["id"]).values(**values, updated_at=d.now())
        )
    else:
        code = (
            {"kode_pendonor": number("DNR")}
            if r == "donor"
            else {"kode_rumah_sakit": number("PMH")}
        )
        c.execute(
            insert(t).values(
                **values,
                **code,
                pengguna_id=uid,
                created_at=d.now(),
                updated_at=d.now(),
            )
        )


@router.post("/auth/login")
def login(body: f.Login, req: Request):
    sec.throttle(req, body.email, "login", 10)
    with req.app.state.engine.begin() as c:
        user = c.execute(select(d.users).where(d.users.c.email == body.email)).first()
        if (
            not sec.matches(body.password, user.password if user else sec.dummy())
            or not user
        ):
            raise HTTPException(401, "Email atau kata sandi salah.")
        r = sec.role(c, user)
        c.execute(
            update(d.users)
            .where(d.users.c.id == user.id)
            .values(terakhir_login_pada=d.now())
        )
        return {**sec.new_session(c, user), "profile": profile(c, user.id, r)}


@router.post("/auth/refresh")
def refresh(body: f.Refresh, req: Request):
    sid, _, secret = body.refresh_token.partition(".")
    if len(sid) != 36 or not secret:
        raise sec.expired()
    with req.app.state.engine.begin() as c:
        row, _ = sec.session(c, sid, lock=True)
        if not hmac.compare_digest(row.refresh_hash, sec.digest(secret)):
            raise sec.expired()
        new = secrets.token_urlsafe(40)
        c.execute(
            update(d.sessions)
            .where(d.sessions.c.id == sid)
            .values(refresh_hash=sec.digest(new))
        )
        return sec.tokens(row.id, sid, new)


@router.post("/auth/logout", status_code=204)
def logout(req: Request, who=Depends(sec.identity)):
    with req.app.state.engine.begin() as c:
        c.execute(delete(d.sessions).where(d.sessions.c.id == who[2]))


@router.get("/me")
def me(req: Request, who=Depends(sec.identity)):
    with req.app.state.engine.connect() as c:
        return profile(c, *who[:2])


@router.put("/me")
def edit(body: f.Contact, req: Request, who=Depends(sec.identity)):
    uid, r, _ = who
    with req.app.state.engine.begin() as c:
        c.execute(
            update(d.users)
            .where(d.users.c.id == uid)
            .values(
                name=body.name, nomor_telepon=body.nomor_telepon, updated_at=d.now()
            )
        )
        save_profile(c, uid, r, body)
        return profile(c, uid, r)


def create_account(c, body, email, password, verified=False):
    rid = c.scalar(
        select(d.roles.c.id).where(
            d.roles.c.name == body.role, d.roles.c.guard_name == "web"
        )
    )
    if not rid:
        raise HTTPException(503, "Peran belum dikonfigurasi pada website.")
    uid = c.execute(
        insert(d.users).values(
            name=body.name,
            email=email,
            password=sec.hash_pw(password),
            email_verified_at=d.now() if verified else None,
            nomor_telepon=body.nomor_telepon,
            status="active",
            created_at=d.now(),
            updated_at=d.now(),
        )
    ).inserted_primary_key[0]
    c.execute(
        insert(d.membership).values(
            role_id=rid, model_type=sec.MODEL, model_id=uid
        )
    )
    save_profile(c, uid, body.role, body)
    return uid


@router.post("/auth/register", status_code=201)
def register(body: f.Register, req: Request):
    sec.throttle(req, body.email, "register", 4)
    try:
        with req.app.state.engine.begin() as c:
            create_account(c, body, body.email, body.password)
            code = sec.issue(c, body.email, "verify")
    except IntegrityError as e:
        raise HTTPException(409, "Email atau nomor izin sudah terdaftar.") from e
    try:
        req.app.state.mailer(body.email, code, "verify")
    except HTTPException:
        return {
            "message": "Akun tersimpan. Gunakan Kirim kode saat layanan email tersedia."
        }
    return {"message": "Periksa email untuk kode verifikasi."}


@router.post("/auth/code/{purpose}", status_code=202)
def request_code(purpose: str, body: f.EmailForm, req: Request):
    if purpose not in ("verify", "reset"):
        raise HTTPException(404)
    sec.throttle(req, body.email, "mail", 3)
    code = None
    with req.app.state.engine.begin() as c:
        u = c.execute(
            select(d.users).where(d.users.c.email == body.email).with_for_update()
        ).first()
        if (
            u
            and u.status == "active"
            and sec.roles(c, u.id) in ({"donor"}, {"pemohon_donor"})
            and (purpose != "verify" or not u.email_verified_at)
        ):
            code = sec.issue(c, body.email, purpose)
    if code:
        try:
            req.app.state.mailer(body.email, code, purpose)
        except HTTPException:
            pass
    return {"message": "Jika akun memenuhi syarat, kode dikirim ke email Anda."}


def confirm(req, body, purpose, pw=None):
    sec.throttle(req, body.email, "confirm", 10)
    with req.app.state.engine.begin() as c:
        u = c.execute(
            select(d.users).where(d.users.c.email == body.email).with_for_update()
        ).first()
        valid = (
            u
            and u.status == "active"
            and sec.roles(c, u.id) in ({"donor"}, {"pemohon_donor"})
            and sec.consume(c, body.email, purpose, body.code)
        )
        if valid:
            vs = dict(updated_at=d.now())
            if pw:
                vs.update(password=sec.hash_pw(pw), remember_token=None)
                c.execute(delete(d.sessions).where(d.sessions.c.user_id == u.id))
            else:
                vs["email_verified_at"] = d.now()
            c.execute(update(d.users).where(d.users.c.id == u.id).values(**vs))
    if not valid:
        raise HTTPException(400, "Kode tidak valid atau sudah kedaluwarsa.")
    return {"ok": True}


@router.post("/auth/reset")
def reset(body: f.Reset, req: Request):
    return confirm(req, body, "reset", body.password)


@router.post("/auth/verify")
def verify(body: f.Code, req: Request):
    return confirm(req, body, "verify")
