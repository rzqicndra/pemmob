"""Subset kolom website yang dibaca/ditulis. Migrasi domain tetap milik Laravel."""

import os
from datetime import datetime, timezone
from zoneinfo import ZoneInfo
from sqlalchemy import (
    MetaData,
    Table,
    Column as C,
    Integer as I,
    String as S,
    Text,
    DateTime as DT,
    Boolean as B,
    Date,
    Numeric,
    JSON,
    LargeBinary,
    UniqueConstraint,
    create_engine,
)
from sqlalchemy.dialects.mysql import MEDIUMBLOB

domain = MetaData()
mobile = MetaData()


def table(name, *cols):
    return Table(
        name,
        domain,
        C("id", I, primary_key=True),
        *cols,
        C("created_at", DT),
        C("updated_at", DT),
    )


def s(name, size=255, **kw):
    return C(name, S(size), **kw)


def fk(name, **kw):
    return C(name, I, **kw)


def dt(name):
    return C(name, DT)


def addr():
    return [C("alamat", Text), s("kota", 100), s("provinsi", 100)]


users = table(
    "users",
    s("name"),
    s("email", unique=True),
    s("password"),
    s("status", 30),
    s("nomor_telepon", 30),
    dt("email_verified_at"),
    s("remember_token", 100),
    dt("terakhir_login_pada"),
)
roles = table("roles", s("name"), s("guard_name"))
membership = Table(
    "model_has_roles",
    domain,
    C("role_id", I, primary_key=True),
    C("model_type", S(255), primary_key=True),
    C("model_id", I, primary_key=True),
)
donors = table(
    "profil_pendonor",
    fk("pengguna_id", unique=True),
    s("kode_pendonor", 30, unique=True),
    C("tanggal_lahir", Date),
    s("jenis_kelamin", 20),
    s("golongan_darah", 3),
    s("rhesus", 10),
    C("bersedia_dihubungi", B),
    *addr(),
)
orgs = table(
    "profil_rumah_sakit",
    fk("pengguna_id", unique=True),
    s("kode_rumah_sakit", 30, unique=True),
    s("nama_rumah_sakit"),
    s("nomor_izin", 100, unique=True),
    s("nama_penanggung_jawab"),
    s("status_verifikasi", 30),
    C("alasan_penolakan", Text),
    fk("diverifikasi_oleh"),
    dt("diverifikasi_pada"),
    *addr(),
)
places = table(
    "lokasi_donor",
    s("nama"),
    *addr(),
    C("aktif", B),
    C("latitude", Numeric(10, 7)),
    C("longitude", Numeric(10, 7)),
    dt("deleted_at"),
)
events = table(
    "jadwal_donor",
    fk("lokasi_donor_id"),
    s("judul"),
    C("deskripsi", Text),
    dt("mulai_pada"),
    dt("selesai_pada"),
    dt("pendaftaran_dibuka_pada"),
    dt("pendaftaran_ditutup_pada"),
    fk("kuota"),
    s("status", 30),
    dt("deleted_at"),
)
bookings = table(
    "pendaftaran_donor",
    s("nomor_pendaftaran", 40, unique=True),
    fk("jadwal_donor_id"),
    fk("pendonor_id"),
    C("jawaban_skrining", JSON),
    s("status", 30),
    C("catatan", Text),
    C("alasan_penolakan", Text),
    C("alasan_pembatalan", Text),
    dt("dibatalkan_pada"),
    dt("deleted_at"),
    UniqueConstraint("jadwal_donor_id", "pendonor_id"),
)
bags = table(
    "kantong_darah",
    s("golongan_darah", 3),
    s("rhesus", 10),
    s("status", 30),
    s("status_mutu", 30),
    dt("kedaluwarsa_pada"),
    dt("deleted_at"),
)
needs = table(
    "permintaan_darah",
    s("nomor_permintaan", 40, unique=True),
    fk("profil_rumah_sakit_id"),
    s("referensi_pasien", 150),
    s("nama_dokter"),
    s("golongan_darah", 3),
    s("rhesus", 10),
    fk("jumlah_kantong"),
    s("tingkat_urgensi", 30),
    dt("dibutuhkan_pada"),
    s("status", 30),
    C("catatan", Text),
    C("alasan_penolakan", Text),
    C("alasan_pembatalan", Text),
    dt("deleted_at"),
)
delivery = table(
    "distribusi_darah",
    s("nomor_distribusi", 40),
    fk("permintaan_darah_id"),
    dt("dijadwalkan_pada"),
    dt("diserahkan_pada"),
    s("status", 30),
    s("nama_penerima"),
)
sessions = Table(
    "mobile_sessions",
    mobile,
    C("id", S(36), primary_key=True),
    fk("user_id", nullable=False, index=True),
    s("refresh_hash", 64, nullable=False),
    s("credential_hash", 64, nullable=False),
    C("expires_at", DT, nullable=False, index=True),
)
challenges = Table(
    "mobile_challenges",
    mobile,
    C("key_id", S(64), primary_key=True),
    s("digest", 64, nullable=False),
    fk("tries"),
    C("expires_at", DT, nullable=False),
)
limits = Table(
    "mobile_limits",
    mobile,
    C("key_id", S(64), primary_key=True),
    fk("hits"),
    C("until_at", DT, nullable=False),
)
actions = Table(
    "mobile_actions",
    mobile,
    C("key_id", S(64), primary_key=True),
    s("digest", 64, nullable=False),
    fk("result_id"),
)
files = Table(
    "mobile_request_files",
    mobile,
    C("request_id", I, primary_key=True),
    s("mime", 40, nullable=False),
    C("body", LargeBinary().with_variant(MEDIUMBLOB(), "mysql"), nullable=False),
)


def utc():
    return datetime.now(timezone.utc).replace(tzinfo=None)


def zone():
    return ZoneInfo(os.getenv("DATA_TIMEZONE", "UTC"))


def now():
    return datetime.now(zone()).replace(tzinfo=None)


def iso(value):
    return value.replace(tzinfo=zone()).isoformat() if value else None


def engine_for(url):
    return create_engine(
        url,
        pool_pre_ping=True,
        **(
            {"connect_args": {"check_same_thread": False}}
            if url.startswith("sqlite")
            else {}
        ),
    )


mail_outbox = Table(
    "mobile_mail_outbox", mobile, C("key_id", S(64), primary_key=True),
    s("digest", 64, nullable=False), C("payload", LargeBinary, nullable=False),
    C("available_at", DT, nullable=False, index=True), C("expires_at", DT, nullable=False),
)


google_identities = Table(
    "mobile_google_identities", mobile,
    C("subject_hash", S(64), primary_key=True),
    fk("user_id", unique=True, nullable=False),
)
