import io, json, os, secrets, uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
import jwt, pytest
from fastapi.testclient import TestClient
from PIL import Image
from pypdf import PdfReader
from sqlalchemy import insert, inspect, select, text, update
from sqlalchemy.engine import make_url
from app import db as d
from app.main import make_app
from demo import PASSWORD, seed


@pytest.fixture
def api(tmp_path, monkeypatch):
    url = os.getenv("QA_MARIADB_URL") or "sqlite:///" + (tmp_path / "qa.db").as_posix()
    if not url.startswith("sqlite") and not (make_url(url).database or "").startswith(
        "donor_qa_"
    ):
        pytest.fail("Gunakan database kosong khusus QA dengan nama donor_qa_…")
    monkeypatch.setenv("DATABASE_URL", url)
    monkeypatch.setenv("JWT_SECRET", secrets.token_urlsafe(48))
    monkeypatch.setenv("DATA_TIMEZONE", "UTC")
    monkeypatch.setenv("WEBSITE_HASH_DRIVER", "bcrypt")
    e = d.engine_for(url)
    if inspect(e).get_table_names():
        pytest.fail("Database QA harus kosong.")
    seed(e)
    mail = {}
    try:
        with TestClient(
            make_app(
                e,
                lambda address, code, purpose: mail.update({(address, purpose): code}),
            )
        ) as c:
            yield c, e, mail
    finally:
        d.mobile.drop_all(e)
        d.domain.drop_all(e)
        with e.begin() as conn:
            conn.execute(text("DROP TABLE IF EXISTS mobile_alembic_version"))
        e.dispose()


def login(c, name="pendonor", pw=PASSWORD):
    return c.post(
        "/v1/auth/login",
        json={"email": name if "@" in name else name + "@example.test", "password": pw},
    )


def auth(c, name="pendonor"):
    r = login(c, name)
    assert r.status_code == 200, r.text
    return {"Authorization": "Bearer " + r.json()["access_token"]}


def new(h):
    return {**h, "Idempotency-Key": str(uuid.uuid4())}


answers = dict(
    sehat_hari_ini=True,
    sedang_minum_obat=False,
    operasi_terakhir=False,
    cukup_tidur=True,
    sudah_makan=True,
    persetujuan_kebenaran_data=True,
)


def need(**edits):
    return dict(
        dict(
            referensi_pasien="SIM-009",
            nama_dokter="Dokter Simulasi",
            golongan_darah="O",
            rhesus="positive",
            jumlah_kantong=2,
            tingkat_urgensi="normal",
            dibutuhkan_pada=(
                datetime.now(timezone.utc) + timedelta(days=3)
            ).isoformat(),
        ),
        **edits,
    )


def submit(c, h, p, file=None):
    return c.post("/v1/pengajuan", headers=h, data={"data": json.dumps(p)}, files=file)


def test_health_roles_and_expiry(api):
    c, _, _ = api
    assert c.get("/ready").json() == {"ready": True}
    assert c.get("/health").json()["service"] == "donor-darah-mobile"
    assert c.get("/v1/me").status_code == 401
    assert login(c, "pendonor", "salah").status_code == 401
    h = auth(c)
    assert c.get("/v1/pengajuan", headers=h).status_code == 403
    assert c.get("/v1/jadwal", headers=auth(c, "pemohon")).status_code == 403
    claims = jwt.decode(h["Authorization"][7:], options={"verify_signature": False})
    claims["exp"] = 1
    old = jwt.encode(claims, os.environ["JWT_SECRET"], algorithm="HS256")
    assert (
        c.get("/v1/me", headers={"Authorization": "Bearer " + old}).status_code == 401
    )


def test_refresh_revocation_and_web_changes(api):
    c, e, _ = api
    tokens = login(c).json()
    h = {"Authorization": "Bearer " + tokens["access_token"]}
    ref = {"refresh_token": tokens["refresh_token"]}
    assert c.post("/v1/auth/refresh", json=ref).status_code == 200
    assert c.post("/v1/auth/refresh", json=ref).status_code == 401
    assert c.post("/v1/auth/logout", headers=h).status_code == 204
    assert c.get("/v1/me", headers=h).status_code == 401
    h = auth(c)
    with e.begin() as x:
        x.execute(update(d.users).where(d.users.c.id == 1).values(status="suspended"))
    assert c.get("/v1/me", headers=h).status_code == 403
    with e.begin() as x:
        x.execute(
            update(d.users)
            .where(d.users.c.id == 1)
            .values(status="active", password="changed-by-web")
        )
    assert c.get("/v1/me", headers=h).status_code == 401


def test_register_verify_recover(api):
    c, _, mail = api
    email = "baru@example.test"
    p = dict(
        email=email,
        password=PASSWORD,
        role="donor",
        name="Pendonor Contoh",
        nomor_telepon="08120000000",
        alamat="Jalan Contoh",
        kota="Kota Contoh",
        provinsi="Test",
        tanggal_lahir="2001-02-03",
        jenis_kelamin="female",
        golongan_darah="AB",
        rhesus="negative",
    )
    assert (
        c.post("/v1/auth/register", json={**p, "role": "super_admin"}).status_code
        == 422
    )
    assert c.post("/v1/auth/register", json=p).status_code == 201
    assert login(c, email).status_code == 403
    code = mail[email, "verify"]
    assert (
        c.post(
            "/v1/auth/verify",
            json=dict(email=email, code="999999" if code != "999999" else "888888"),
        ).status_code
        == 400
    )
    assert (
        c.post("/v1/auth/verify", json=dict(email=email, code=code)).status_code == 200
    )
    assert (
        c.post("/v1/auth/verify", json=dict(email=email, code=code)).status_code == 400
    )
    h = auth(c, email)
    assert c.post("/v1/auth/code/reset", json={"email": email}).status_code == 202
    assert (
        c.post(
            "/v1/auth/reset",
            json=dict(
                email=email, code=mail[email, "reset"], password="GantiDemo2026!"
            ),
        ).status_code
        == 200
    )
    assert c.get("/v1/me", headers=h).status_code == 401
    assert login(c, email).status_code == 401
    assert login(c, email, "GantiDemo2026!").status_code == 200


def test_booking_cancel_capacity_replay(api):
    c, _, _ = api
    h = auth(c)
    other = auth(c, "pendonor2")
    key = new(h)
    assert c.get("/v1/jadwal", headers=h).json()["items"][0]["bisa_daftar"]
    path = "/v1/jadwal/2/pendaftaran"
    assert (
        c.post(
            path, headers=key, json={**answers, "persetujuan_kebenaran_data": False}
        ).status_code
        == 422
    )
    r = c.post(path, headers=key, json=answers)
    assert r.status_code == 201, r.text
    assert c.post(path, headers=key, json=answers).json() == r.json()
    full = next(x for x in c.get("/v1/jadwal", headers=other).json()["items"] if x["id"] == 2)
    assert full["status_pendaftaran"] == "full" and not full["bisa_daftar"]
    assert all(x["id"] != 2 for x in c.get("/v1/jadwal?tersedia=true", headers=other).json()["items"])
    assert c.post(path, headers=new(other), json=answers).status_code == 409
    assert c.get("/v1/pendaftaran", headers=other).json()["items"] == []
    cancel = "/v1/pendaftaran/" + str(r.json()["id"]) + "/batal"
    reason = {"alasan": "Jadwal berhalangan"}
    assert c.post(cancel, headers=other, json=reason).status_code == 404
    assert c.post(cancel, headers=h, json=reason).status_code == 204
    assert c.post(cancel, headers=h, json=reason).status_code == 204
    assert c.post(path, headers=new(h), json=answers).status_code == 409
    assert c.post(path, headers=new(other), json=answers).status_code == 201


def test_stock_and_closed_window(api):
    c, e, _ = api
    h = auth(c)
    now = d.now()
    with e.begin() as x:
        for vals in (
            {"status": "reserved"},
            {"status_mutu": "pending"},
            {"kedaluwarsa_pada": now - timedelta(seconds=1)},
            {"deleted_at": now},
        ):
            x.execute(
                insert(d.bags).values(
                    **dict(
                        dict(
                            golongan_darah="O",
                            rhesus="positive",
                            status_mutu="passed",
                            status="available",
                            kedaluwarsa_pada=now + timedelta(days=5),
                        ),
                        **vals,
                    )
                )
            )
        x.execute(
            update(d.events)
            .where(d.events.c.id == 2)
            .values(pendaftaran_ditutup_pada=now - timedelta(days=1))
        )
    data = c.get("/v1/stok", headers=h).json()["items"]
    assert len(data) == 8
    assert (
        next(
            x["jumlah"]
            for x in data
            if x["golongan_darah"] == "O" and x["rhesus"] == "positive"
        )
        == 2
    )
    assert (
        c.post("/v1/jadwal/2/pendaftaran", headers=new(h), json=answers).status_code
        == 409
    )


def test_private_request_file_pdf(api):
    c, e, _ = api
    h = auth(c, "pemohon")
    other = auth(c, "pemohon2")
    key = new(h)
    body = need()
    assert submit(c, new(auth(c, "pending")), body).status_code == 403
    assert submit(c, key, need(jumlah_kantong=0)).status_code == 422
    assert (
        submit(c, key, need(dibutuhkan_pada="2000-01-01T00:00:00Z")).status_code == 422
    )
    assert (
        submit(
            c, key, body, {"lampiran": ("uji.pdf", b"invalid", "application/pdf")}
        ).status_code
        == 422
    )
    buf = io.BytesIO()
    Image.new("RGB", (3, 3), "red").save(buf, "PNG")
    file = {"lampiran": ("uji.png", buf.getvalue(), "image/png")}
    r = submit(c, key, body, file)
    assert r.status_code == 201, r.text
    pk = r.json()["id"]
    assert submit(c, key, body, file).json() == r.json()
    assert submit(c, key, {**body, "jumlah_kantong": 3}, file).status_code == 409
    with e.connect() as x:
        assert (
            x.scalar(select(d.files.c.mime).where(d.files.c.request_id == pk))
            == "image/png"
        )
    assert c.get("/v1/pengajuan", headers=other).json()["items"] == []
    assert c.get("/v1/distribusi", headers=other).json()["items"] == []
    for typ, i in (("pengajuan", pk), ("distribusi", 1)):
        path = f"/v1/bukti/{typ}/{i}"
        assert c.get(path, headers=other).status_code == 404
        r = c.get(path, headers=h)
        assert r.headers["content-type"] == "application/pdf"
        assert (
            "Institusi Contoh 2"
            in PdfReader(io.BytesIO(r.content)).pages[0].extract_text()
        )


def test_institution_edit_rechecks_approval(api):
    c, _, _ = api
    h = auth(c, "pemohon")
    p = c.get("/v1/me", headers=h).json()
    keys = (
        "name",
        "nomor_telepon",
        "alamat",
        "kota",
        "provinsi",
        "nama_rumah_sakit",
        "nomor_izin",
    )
    edit = {k: p[k] for k in keys}
    edit["alamat"] = "Alamat baru simulasi"
    r = c.put("/v1/me", headers=h, json=edit)
    assert r.status_code == 200 and r.json()["status_verifikasi"] == "pending"
    assert submit(c, new(h), need()).status_code == 403


def test_last_slot_concurrent(api):
    c, e, _ = api
    if e.dialect.name != "mysql":
        pytest.skip("Row locks InnoDB diuji pada MariaDB.")
    headers = [new(auth(c, n)) for n in ("pendonor", "pendonor2")]
    with ThreadPoolExecutor(max_workers=2) as pool:
        result = sorted(
            pool.map(
                lambda h: (
                    c.post(
                        "/v1/jadwal/2/pendaftaran", headers=h, json=answers
                    ).status_code
                ),
                headers,
            )
        )
    assert result == [201, 409]
