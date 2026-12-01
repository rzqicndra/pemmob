import json
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace

import jwt
import pytest
from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import NameOID
from sqlalchemy import func, select, text, update

from app import db as d, google_login
from test_portal import PASSWORD, api  # shared isolated database fixture

AUDIENCE = "qa-android.apps.googleusercontent.com"
PROFILE = dict(role="donor", name="Pendonor Contoh", nomor_telepon="081234567890",
               alamat="Jalan Contoh", kota="Jakarta", provinsi="DKI Jakarta",
               tanggal_lahir="1996-08-17", jenis_kelamin="female",
               golongan_darah="O", rhesus="positive")


@pytest.fixture
def issuer(monkeypatch):
    monkeypatch.setenv("GOOGLE_WEB_CLIENT_ID", AUDIENCE)
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "Donor test issuer")])
    now = datetime.now(timezone.utc)
    cert = (x509.CertificateBuilder().subject_name(name).issuer_name(name)
            .public_key(key.public_key()).serial_number(x509.random_serial_number())
            .not_valid_before(now - timedelta(hours=1)).not_valid_after(now + timedelta(hours=1))
            .sign(key, hashes.SHA256()))
    keys = json.dumps({"test-key": cert.public_bytes(serialization.Encoding.PEM).decode()}).encode()
    monkeypatch.setattr(google_login, "certificates_request",
                        lambda *args, **kwargs: SimpleNamespace(status=200, data=keys))

    def token(**edits):
        claims = dict(iss="https://accounts.google.com", aud=AUDIENCE, sub="google-user-1048",
                      iat=int(now.timestamp()) - 60, exp=int(now.timestamp()) + 600,
                      email="uji.donor@gmail.com", email_verified=True)
        return jwt.encode({**claims, **edits}, key, algorithm="RS256", headers={"kid": "test-key"})
    return token


def submit(c, token, **extra):
    return c.post("/v1/auth/google", json={"id_token": token, **extra})


def test_google_registration_jwt_and_second_login(api, issuer):
    c, e, mail = api
    token = issuer()
    assert c.get("/v1/auth/providers").json()["google_client_id"] == AUDIENCE
    assert submit(c, token).json()["step"] == "complete_profile"
    created = submit(c, token, registration=PROFILE).json()
    assert c.get("/v1/me", headers={"Authorization": "Bearer " + created["access_token"]}).json()["role"] == "donor"
    assert not mail
    assert submit(c, token).json()["profile"] == created["profile"]
    with e.begin() as db:
        assert db.scalar(select(func.count()).select_from(d.google_identities)) == 1
        db.execute(update(d.users).where(d.users.c.email == created["profile"]["email"]).values(status="suspended"))
    assert submit(c, token).status_code == 403


def test_google_link_preserves_existing_account(api, issuer):
    c, e, _ = api
    token = issuer(email="pendonor@example.test")
    assert submit(c, token, registration=PROFILE).json()["step"] == "confirm_password"
    assert submit(c, token, password="salah").status_code == 401
    with e.connect() as db:
        assert db.scalar(select(func.count()).select_from(d.google_identities)) == 0
    assert submit(c, token, password=PASSWORD).json()["profile"]["email"] == "pendonor@example.test"
    assert submit(c, token).json()["profile"]["role"] == "donor"


def test_external_email_and_pending_institution(api, issuer):
    c, _, mail = api
    email = "unit@uji.example"
    token = issuer(email=email)
    form = {**PROFILE, "role": "pemohon_donor", "nomor_izin": "QA-234", "nama_rumah_sakit": "Unit Donor"}
    assert submit(c, token, registration=form).json()["step"] == "verify_email"
    assert submit(c, token).headers["x-auth-action"] == "verify_email"
    assert c.post("/v1/auth/verify", json={"email": email, "code": mail[(email, "verify")]}).status_code == 200
    assert submit(c, token).json()["profile"]["status_verifikasi"] == "pending"


def test_google_rejects_invalid_tokens_and_configuration(api, issuer, monkeypatch):
    c, e, _ = api
    tokens = [issuer(aud="another-client"), issuer(iss="https://other.example"), issuer(exp=1),
              issuer(email_verified=False), issuer(sub=""), "invalid", issuer().rsplit(".", 1)[0] + ".AAAA"]
    for token in tokens:
        assert submit(c, token, registration=PROFILE).status_code == 401
    with e.connect() as db:
        assert db.scalar(select(func.count()).select_from(d.google_identities)) == 0
    monkeypatch.delenv("GOOGLE_WEB_CLIENT_ID")
    assert c.get("/v1/auth/providers").json() == {"google_client_id": None}
    assert submit(c, issuer()).status_code == 503


def test_google_admin_account_denied(api, issuer):
    c, engine, _ = api
    with engine.begin() as conn:
        uid = conn.scalar(select(d.users.c.id).where(d.users.c.email == "pendonor@example.test"))
        admin = conn.scalar(select(d.roles.c.id).where(d.roles.c.name == "super_admin"))
        conn.execute(update(d.membership).where(d.membership.c.model_id == uid).values(role_id=admin))
    assert submit(c, issuer(email="pendonor@example.test"), password=PASSWORD).status_code == 403
    assert submit(c, issuer(sub="other"), registration={**PROFILE, "role": "super_admin"}).status_code == 422


def enable_website_id(engine):
    # The same fixture covers databases from before the website added Google sign-in.
    with engine.begin() as c:
        c.execute(text("ALTER TABLE users ADD COLUMN google_id VARCHAR(255)"))
        c.execute(text("CREATE UNIQUE INDEX users_google_id_unique ON users(google_id)"))


def test_existing_website_google_account_and_mobile_registration(api, issuer):
    c, engine, _ = api
    enable_website_id(engine)
    with engine.begin() as db:
        db.execute(text("UPDATE users SET google_id=:subject WHERE email=:email"),
                   {"subject": "existing-1048", "email": "pendonor@example.test"})
    existing = issuer(email="pendonor@example.test", sub="existing-1048")
    assert submit(c, existing).json()["profile"]["email"] == "pendonor@example.test"
    assert submit(c, issuer(email="pendonor@example.test", sub="wrong-sub"), password=PASSWORD).status_code == 409
    assert submit(c, issuer(email="other@gmail.com", sub="existing-1048")).status_code == 409
    new_token = issuer(sub="mobile-1049")
    assert submit(c, new_token, registration=PROFILE).status_code == 200
    with engine.begin() as db:
        assert db.scalar(text("SELECT google_id FROM users WHERE email='uji.donor@gmail.com'")) == "mobile-1049"
        assert db.scalar(select(func.count()).select_from(d.google_identities)) == 0
        db.execute(text("UPDATE users SET google_id=NULL WHERE google_id='mobile-1049'"))
    assert submit(c, new_token).json()["step"] == "confirm_password"


def test_external_google_link_published_to_web_after_otp(api, issuer):
    c, engine, mail = api
    enable_website_id(engine)
    email = "unit@uji.example"
    token = issuer(email=email, sub="external-1049")
    assert submit(c, token, registration=PROFILE).json()["step"] == "verify_email"
    with engine.connect() as db:
        assert db.scalar(text("SELECT google_id FROM users WHERE email=:email"), {"email": email}) is None
    assert c.post("/v1/auth/verify", json={"email": email, "code": mail[email, "verify"]}).status_code == 200
    assert submit(c, token).json()["profile"]["email"] == email
    with engine.connect() as db:
        assert db.scalar(text("SELECT google_id FROM users WHERE email=:email"), {"email": email}) == "external-1049"
        assert db.scalar(select(func.count()).select_from(d.google_identities)) == 0
