"""Server lokal sementara. Akun dan transaksi hanya berisi data simulasi."""

import os, secrets
from datetime import date, timedelta
from pathlib import Path
from tempfile import TemporaryDirectory
from sqlalchemy import insert
from alembic import command
from alembic.config import Config
import uvicorn
from app import db as d, security as s
from app.main import make_app

PASSWORD = "DonorDemo2026!"


def seed(engine):
    d.domain.create_all(engine)
    command.upgrade(Config(str(Path(__file__).with_name("alembic.ini"))), "head")
    now = d.now()
    hashed = s.hash_pw(PASSWORD)
    with engine.begin() as c:
        for i, role in enumerate(
            ("donor", "pemohon_donor", "petugas", "super_admin"), 1
        ):
            c.execute(insert(d.roles).values(id=i, name=role, guard_name="web"))
        for i, alias in enumerate(
            ("pendonor", "pemohon", "pending", "pendonor2", "pemohon2"), 1
        ):
            donor = alias.startswith("pendonor")
            uid = c.execute(
                insert(d.users).values(
                    name=f"Pengguna Contoh {i}",
                    email=alias + "@example.test",
                    nomor_telepon="08120000000" + str(i),
                    password=hashed,
                    status="active",
                    email_verified_at=now,
                )
            ).inserted_primary_key[0]
            c.execute(
                insert(d.membership).values(
                    role_id=1 if donor else 2, model_type=s.MODEL, model_id=uid
                )
            )
            a = dict(
                pengguna_id=uid,
                alamat="Jalan Simulasi 1",
                kota="Kota Contoh",
                provinsi="Provinsi Contoh",
            )
            if donor:
                c.execute(
                    insert(d.donors).values(
                        **a,
                        kode_pendonor=f"DEMO-D{i}",
                        tanggal_lahir=date(2000, 1, 2),
                        jenis_kelamin="male",
                        golongan_darah="O",
                        rhesus="positive",
                        bersedia_dihubungi=False,
                    )
                )
            else:
                c.execute(
                    insert(d.orgs).values(
                        **a,
                        kode_rumah_sakit=f"DEMO-I{i}",
                        nama_rumah_sakit=f"Institusi Contoh {i}",
                        nomor_izin=f"DEMO-{i}",
                        nama_penanggung_jawab=f"Pengguna Contoh {i}",
                        status_verifikasi="pending"
                        if alias == "pending"
                        else "approved",
                    )
                )
        c.execute(
            insert(d.places).values(
                id=1,
                nama="Unit Donor Simulasi",
                alamat="Jalan Simulasi 1",
                kota="Kota Contoh",
                provinsi="Provinsi Contoh",
                aktif=True,
            )
        )
        for i, quota in enumerate((10, 1), 1):
            c.execute(
                insert(d.events).values(
                    id=i,
                    lokasi_donor_id=1,
                    judul=f"Donor bersama · sesi {i}",
                    kuota=quota,
                    status="published",
                    mulai_pada=now + timedelta(days=i + 2),
                    selesai_pada=now + timedelta(days=i + 2, hours=4),
                    pendaftaran_dibuka_pada=now - timedelta(days=1),
                    pendaftaran_ditutup_pada=now + timedelta(days=i + 1),
                )
            )
        for g in ("A", "O", "O", "AB"):
            c.execute(
                insert(d.bags).values(
                    golongan_darah=g,
                    rhesus="positive",
                    status="available",
                    status_mutu="passed",
                    kedaluwarsa_pada=now + timedelta(days=10),
                )
            )
        inst = c.execute(d.orgs.select().where(d.orgs.c.pengguna_id == 2)).one()
        rid = c.execute(
            insert(d.needs).values(
                nomor_permintaan="REQ-DEMO-001",
                profil_rumah_sakit_id=inst.id,
                referensi_pasien="SIM-001",
                nama_dokter="Dokter Contoh",
                golongan_darah="O",
                rhesus="positive",
                jumlah_kantong=1,
                tingkat_urgensi="normal",
                dibutuhkan_pada=now + timedelta(days=2),
                status="ready_for_pickup",
                created_at=now,
            )
        ).inserted_primary_key[0]
        c.execute(
            insert(d.delivery).values(
                nomor_distribusi="DIST-DEMO-001",
                permintaan_darah_id=rid,
                dijadwalkan_pada=now + timedelta(days=1),
                status="scheduled",
            )
        )


def main():
    with TemporaryDirectory(prefix="donor-demo-") as tmp:
        os.environ.update(
            DONOR_DATA_MODE="demo",
            DATABASE_URL="sqlite:///" + (Path(tmp) / "demo.db").as_posix(),
            JWT_SECRET=secrets.token_urlsafe(48),
            DATA_TIMEZONE="UTC",
            WEBSITE_HASH_DRIVER="bcrypt",
        )
        e = d.engine_for(os.environ["DATABASE_URL"])
        seed(e)
        print(
            "Demo lokal  http://127.0.0.1:8000  |  pendonor@example.test / pemohon@example.test  |  Sandi demo  "
            + PASSWORD,
            flush=True,
        )

        def mail(email, code, purpose):
            print("EMAIL SIMULASI", email, purpose, code, flush=True)

        try:
            uvicorn.run(
                make_app(e, mail), host="127.0.0.1", port=8000, access_log=False
            )
        finally:
            e.dispose()


if __name__ == "__main__":
    main()
