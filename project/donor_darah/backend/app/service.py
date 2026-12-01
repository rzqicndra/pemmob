import hashlib, io, uuid
from datetime import datetime
from typing import Annotated
from fastapi import (
    APIRouter,
    Depends,
    File,
    Form,
    Header,
    HTTPException,
    Query,
    Request,
    Response,
    UploadFile,
)
from PIL import Image, UnidentifiedImageError
from pypdf import PdfReader
from pydantic import ValidationError
from sqlalchemy import exists, func, insert, or_, select, update
from sqlalchemy.dialects.mysql import insert as mysql_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import simpleSplit
from reportlab.pdfgen import canvas
from . import db as d, forms as f, security as s
from .auth import number

router = APIRouter(prefix="/v1")
USED = ("pending", "approved", "attended", "eligible", "ineligible", "completed")
PageSize = Annotated[int, Query(ge=1, le=50)]
Before = Annotated[int | None, Query(ge=1)]
Key = Annotated[uuid.UUID, Header(alias="Idempotency-Key")]


def once(c, uid, kind, key, payload, write):
    k = s.digest(f"{uid}:{kind}:{key}")
    dig = hashlib.sha256(payload).hexdigest()
    actions = d.actions
    pending = dict(key_id=k, digest=dig, result_id=0)
    if c.dialect.name in ("mysql", "mariadb"):
        c.execute(mysql_insert(actions).values(**pending).on_duplicate_key_update(key_id=k))
    else:
        c.execute(sqlite_insert(actions).values(**pending).on_conflict_do_nothing(index_elements=["key_id"]))
    row = c.execute(select(actions).where(actions.c.key_id == k).with_for_update()).one()
    if row.digest != dig:
        raise HTTPException(409, "Isi pengajuan berubah. Muat ulang formulir.")
    if row.result_id:
        return row.result_id
    pk = write()
    c.execute(update(actions).where(actions.c.key_id == k).values(result_id=pk))
    return pk


def rowdata(row):
    return {k: (d.iso(v) if isinstance(v, datetime) else v) for k, v in row.items()}


def listing(c, q, col, before, limit=50):
    if before:
        q = q.where(col < before)
    data = c.execute(q.order_by(col.desc()).limit(limit + 1)).mappings().all()
    return {
        "items": [rowdata(r) for r in data[:limit]],
        "next": data[limit - 1]["id"] if len(data) > limit else None,
    }


def org(c, uid, lock=False):
    q = select(d.orgs).where(d.orgs.c.pengguna_id == uid)
    r = c.execute(q.with_for_update() if lock else q).first()
    if not r:
        raise HTTPException(403, "Lengkapi profil institusi terlebih dahulu.")
    return r


@router.get("/lokasi")
def places(req: Request, who=Depends(s.identity), before: Before = None):
    s.require(who, "donor")
    l = d.places.c
    with req.app.state.engine.connect() as c:
        return listing(
            c,
            select(
                l.id, l.nama, l.alamat, l.kota, l.provinsi, l.latitude, l.longitude
            ).where(l.aktif.is_(True), l.deleted_at.is_(None)),
            l.id,
            before,
        )


@router.get("/stok")
def stock(req: Request, who=Depends(s.identity)):
    b = d.bags.c
    with req.app.state.engine.connect() as c:
        rows = c.execute(
            select(b.golongan_darah, b.rhesus, func.count())
            .where(
                b.status == "available",
                b.status_mutu == "passed",
                b.deleted_at.is_(None),
                b.kedaluwarsa_pada > d.now(),
            )
            .group_by(b.golongan_darah, b.rhesus)
        )
        totals = {(g, r): n for g, r, n in rows}
    return {
        "items": [
            dict(golongan_darah=g, rhesus=r, jumlah=totals.get((g, r), 0))
            for g in ("A", "B", "AB", "O")
            for r in ("positive", "negative")
        ],
        "diperbarui_pada": d.iso(d.now()),
    }


@router.get("/jadwal")
def schedules(
    req: Request, who=Depends(s.identity), offset: Annotated[int, Query(ge=0)] = 0,
    q: Annotated[str, Query(max_length=100)] = "", tersedia: bool = False, limit: PageSize = 50,
):
    s.require(who, "donor")
    j, l, b = d.events.c, d.places.c, d.bookings.c
    now = d.now()
    used = (
        select(func.count())
        .select_from(d.bookings)
        .where(b.jadwal_donor_id == j.id, b.deleted_at.is_(None), b.status.in_(USED))
        .correlate(d.events)
        .scalar_subquery()
    )
    own = exists(select(1).where(b.jadwal_donor_id == j.id, b.pendonor_id == who[0]))
    statement = (
        select(
            j.id,
            j.judul,
            j.deskripsi,
            j.mulai_pada,
            j.selesai_pada,
            j.pendaftaran_dibuka_pada,
            j.pendaftaran_ditutup_pada,
            j.kuota,
            l.nama.label("lokasi"),
            l.alamat,
            l.kota,
            used.label("terisi"),
            own.label("pernah_daftar"),
        )
        .select_from(d.events.join(d.places, j.lokasi_donor_id == l.id))
        .where(
            j.deleted_at.is_(None),
            l.deleted_at.is_(None),
            l.aktif.is_(True),
            j.status == "published",
            j.selesai_pada >= now,
        )
    )
    if term := q.strip():
        statement = statement.where(or_(*[
            column.contains(term, autoescape=True) for column in (j.judul, l.nama, l.kota)
        ]))
    if tersedia:
        statement = statement.where(
            ~own, used < j.kuota, j.pendaftaran_dibuka_pada <= now, j.pendaftaran_ditutup_pada >= now,
        )
    with req.app.state.engine.connect() as c:
        rows = (
            c.execute(statement.order_by(j.mulai_pada, j.id).limit(limit+1).offset(offset))
            .mappings()
            .all()
        )
    items = []
    for row in rows[:limit]:
        avail = max(0, row["kuota"] - row["terisi"])
        if row["pernah_daftar"]:
            state = "registered"
        elif avail == 0:
            state = "full"
        elif now < row["pendaftaran_dibuka_pada"]:
            state = "upcoming"
        elif now > row["pendaftaran_ditutup_pada"]:
            state = "closed"
        else:
            state = "open"
        items.append(
            dict(
                **rowdata(row),
                status_pendaftaran=state, sisa=avail,
                bisa_daftar=state == "open",
            )
        )
    return dict(items=items, next=offset + limit if len(rows) > limit else None)


@router.post("/jadwal/{eid}/pendaftaran", status_code=201)
def book(eid: int, body: f.Booking, req: Request, key: Key, who=Depends(s.identity)):
    s.require(who, "donor")
    uid = who[0]
    j, l, b = d.events.c, d.places.c, d.bookings.c
    with req.app.state.engine.begin() as c:
        event = c.execute(
            select(d.events)
            .select_from(d.events.join(d.places, j.lokasi_donor_id == l.id))
            .where(
                j.id == eid,
                j.deleted_at.is_(None),
                l.deleted_at.is_(None),
                l.aktif.is_(True),
            )
            .with_for_update()
        ).first()
        if not event:
            raise HTTPException(404, "Jadwal tidak ditemukan.")

        def write():
            now = d.now()
            if (
                event.status != "published"
                or event.selesai_pada < now
                or not event.pendaftaran_dibuka_pada
                <= now
                <= event.pendaftaran_ditutup_pada
            ):
                raise HTTPException(409, "Di luar masa pendaftaran.")
            p = c.execute(
                select(
                    d.users.c.nomor_telepon,
                    d.donors.c.tanggal_lahir,
                    d.donors.c.jenis_kelamin,
                    d.donors.c.alamat,
                    d.donors.c.golongan_darah,
                    d.donors.c.rhesus,
                )
                .select_from(
                    d.donors.join(d.users, d.donors.c.pengguna_id == d.users.c.id)
                )
                .where(d.users.c.id == uid)
            ).first()
            if not p or not all(p):
                raise HTTPException(409, "Lengkapi profil pendonor lebih dulu.")
            if c.scalar(
                select(b.id).where(b.jadwal_donor_id == eid, b.pendonor_id == uid)
            ):
                raise HTTPException(409, "Anda sudah pernah mendaftar pada jadwal ini.")
            used = c.scalar(
                select(func.count())
                .select_from(d.bookings)
                .where(
                    b.jadwal_donor_id == eid, b.deleted_at.is_(None), b.status.in_(USED)
                )
            )
            if used >= event.kuota:
                raise HTTPException(409, "Kuota sudah penuh.")
            answers = body.model_dump(exclude={"catatan"})
            answers["disetujui_pada"] = d.iso(now)
            return c.execute(
                insert(d.bookings).values(
                    nomor_pendaftaran=number("REG"),
                    jadwal_donor_id=eid,
                    pendonor_id=uid,
                    jawaban_skrining=answers,
                    status="pending",
                    catatan=body.catatan or None,
                    created_at=now,
                    updated_at=now,
                )
            ).inserted_primary_key[0]

        pk = once(
            c, uid, "book", key, f"{eid}:{body.model_dump_json()}".encode(), write
        )
        return {
            "id": pk,
            "nomor": c.scalar(select(b.nomor_pendaftaran).where(b.id == pk)),
        }


@router.get("/pendaftaran")
def history(req: Request, who=Depends(s.identity), before: Before = None, limit: PageSize = 50):
    s.require(who, "donor")
    b, j, l = d.bookings.c, d.events.c, d.places.c
    q = (
        select(
            b.id,
            b.nomor_pendaftaran,
            b.status,
            b.alasan_penolakan,
            b.alasan_pembatalan,
            j.judul,
            j.mulai_pada,
            l.nama.label("lokasi"),
        )
        .select_from(
            d.bookings.join(d.events, b.jadwal_donor_id == j.id).join(
                d.places, j.lokasi_donor_id == l.id
            )
        )
        .where(b.pendonor_id == who[0], b.deleted_at.is_(None))
    )
    with req.app.state.engine.connect() as c:
        return listing(c, q, b.id, before, limit)


@router.post("/pendaftaran/{pk}/batal", status_code=204)
def cancel(pk: int, body: f.Reason, req: Request, who=Depends(s.identity)):
    s.require(who, "donor")
    b = d.bookings.c
    with req.app.state.engine.begin() as c:
        item = c.execute(
            select(d.bookings)
            .where(b.id == pk, b.pendonor_id == who[0], b.deleted_at.is_(None))
            .with_for_update()
        ).first()
        if not item:
            raise HTTPException(404, "Pendaftaran tidak ditemukan.")
        if item.status == "cancelled" and item.alasan_pembatalan == body.alasan:
            return
        if item.status not in ("pending", "approved"):
            raise HTTPException(409, "Status pendaftaran sudah berubah.")
        c.execute(
            update(d.bookings)
            .where(b.id == pk)
            .values(
                status="cancelled",
                alasan_pembatalan=body.alasan,
                dibatalkan_pada=d.now(),
                updated_at=d.now(),
            )
        )


def attachment(upload):
    if upload is None:
        return None
    raw = upload.file.read(4 * 1024 * 1024 + 1)
    if not raw or len(raw) > 4 * 1024 * 1024:
        raise HTTPException(422, "Lampiran kosong atau melebihi 4 MB.")
    if raw.startswith(b"%PDF-"):
        try:
            pdf = PdfReader(io.BytesIO(raw), strict=True)
            if pdf.is_encrypted or not 0 < len(pdf.pages) <= 100:
                raise ValueError()
        except Exception as e:
            raise HTTPException(422, "PDF tidak dapat dibaca atau dikunci.") from e
        return "application/pdf", raw
    try:
        with Image.open(io.BytesIO(raw)) as im:
            if im.format not in ("JPEG", "PNG") or im.width * im.height > 16_000_000:
                raise ValueError()
            im.verify()
        with Image.open(io.BytesIO(raw)) as im:
            im.load()
            fmt = im.format
            buf = io.BytesIO()
            (im.convert("RGB") if fmt == "JPEG" else im).save(buf, format=fmt)
            if buf.tell() > 4 * 1024 * 1024:
                raise ValueError()
            return ("image/jpeg" if fmt == "JPEG" else "image/png"), buf.getvalue()
    except (
        ValueError,
        UnidentifiedImageError,
        OSError,
        Image.DecompressionBombError,
    ) as e:
        raise HTTPException(422, "Gunakan JPG, PNG, atau PDF yang valid.") from e


@router.post("/pengajuan", status_code=201)
def submit(
    req: Request,
    data: Annotated[str, Form(max_length=10000)],
    key: Key,
    lampiran: Annotated[UploadFile | None, File()] = None,
    who=Depends(s.identity),
):
    s.require(who, "pemohon_donor")
    try:
        body = f.Need.model_validate_json(data)
    except ValidationError as e:
        raise HTTPException(
            422, "Periksa data pengajuan, jumlah kantong, dan waktu kebutuhan."
        ) from e
    file = attachment(lampiran)
    with req.app.state.engine.begin() as c:
        p = org(c, who[0], lock=True)
        if p.status_verifikasi != "approved":
            raise HTTPException(403, "Profil institusi belum disetujui.")

        def write():
            now = d.now()
            when = body.dibutuhkan_pada.astimezone(d.zone()).replace(tzinfo=None)
            if when <= now:
                raise HTTPException(422, "Pilih waktu kebutuhan yang akan datang.")
            pk = c.execute(
                insert(d.needs).values(
                    **body.model_dump(exclude={"dibutuhkan_pada"}),
                    dibutuhkan_pada=when,
                    profil_rumah_sakit_id=p.id,
                    nomor_permintaan=number("REQ"),
                    status="submitted",
                    created_at=now,
                    updated_at=now,
                )
            ).inserted_primary_key[0]
            if file:
                c.execute(
                    insert(d.files).values(request_id=pk, mime=file[0], body=file[1])
                )
            return pk

        pk = once(
            c,
            who[0],
            "need",
            key,
            body.model_dump_json().encode() + (file[1] if file else b""),
            write,
        )
        return {
            "id": pk,
            "nomor": c.scalar(
                select(d.needs.c.nomor_permintaan).where(d.needs.c.id == pk)
            ),
        }


@router.get("/pengajuan")
def needs(req: Request, who=Depends(s.identity), before: Before = None, limit: PageSize = 50):
    s.require(who, "pemohon_donor")
    r = d.needs.c
    with req.app.state.engine.connect() as c:
        p = org(c, who[0])
        q = select(
            r.id,
            r.nomor_permintaan,
            r.referensi_pasien,
            r.nama_dokter,
            r.golongan_darah,
            r.rhesus,
            r.jumlah_kantong,
            r.tingkat_urgensi,
            r.dibutuhkan_pada,
            r.status,
            r.catatan,
            r.alasan_penolakan,
            r.alasan_pembatalan,
        ).where(r.profil_rumah_sakit_id == p.id, r.deleted_at.is_(None))
        return listing(c, q, r.id, before, limit)


@router.get("/distribusi")
def deliveries(req: Request, who=Depends(s.identity), before: Before = None, limit: PageSize = 50):
    s.require(who, "pemohon_donor")
    r, t = d.needs.c, d.delivery.c
    with req.app.state.engine.connect() as c:
        p = org(c, who[0])
        q = (
            select(
                t.id,
                t.nomor_distribusi,
                r.nomor_permintaan,
                t.dijadwalkan_pada,
                t.diserahkan_pada,
                t.status,
                t.nama_penerima,
            )
            .select_from(d.delivery.join(d.needs, t.permintaan_darah_id == r.id))
            .where(r.profil_rumah_sakit_id == p.id, r.deleted_at.is_(None))
        )
        return listing(c, q, t.id, before, limit)


@router.get("/bukti/{kind}/{pk}")
def receipt(kind: str, pk: int, req: Request, who=Depends(s.identity)):
    s.require(who, "pemohon_donor")
    r, t = d.needs.c, d.delivery.c
    with req.app.state.engine.connect() as c:
        p = org(c, who[0])
        q = select(d.needs).where(
            r.profil_rumah_sakit_id == p.id, r.deleted_at.is_(None)
        )
        if kind == "pengajuan":
            row = c.execute(q.where(r.id == pk)).first()
        elif kind == "distribusi":
            row = c.execute(
                q.add_columns(
                    t.nomor_distribusi,
                    t.status.label("status_serah"),
                    t.diserahkan_pada,
                    t.dijadwalkan_pada,
                )
                .join(d.delivery, t.permintaan_darah_id == r.id)
                .where(t.id == pk)
            ).first()
        else:
            row = None
        if not row:
            raise HTTPException(404, "Bukti tidak ditemukan.")
    no = row.nomor_permintaan if kind == "pengajuan" else row.nomor_distribusi
    labels = {
        "submitted": "Diajukan",
        "under_review": "Ditinjau",
        "waiting_for_stock": "Menunggu stok",
        "approved": "Disetujui",
        "ready_for_pickup": "Siap diambil",
        "completed": "Selesai",
        "cancelled": "Dibatalkan",
        "rejected": "Ditolak",
        "scheduled": "Dijadwalkan",
        "ready": "Siap diserahkan",
        "draft": "Draf",
    }
    status = row.status if kind == "pengajuan" else row.status_serah
    fields = [
        ("Institusi", p.nama_rumah_sakit),
        ("Nomor pengajuan", row.nomor_permintaan),
        ("Referensi pasien", row.referensi_pasien),
        (
            "Kebutuhan",
            f"{row.golongan_darah}{'+' if row.rhesus == 'positive' else '-'} / {row.jumlah_kantong} kantong",
        ),
        ("Status saat dicetak", labels.get(status, status)),
    ]
    if kind == "distribusi":
        fields.extend(
            [
                ("Jadwal serah terima", d.iso(row.dijadwalkan_pada) or "-"),
                ("Diserahkan", d.iso(row.diserahkan_pada) or "-"),
            ]
        )
    buf = io.BytesIO()
    pdf = canvas.Canvas(buf, pagesize=A4)
    pdf.setTitle("Bukti " + kind + " " + no)
    pdf.setFont("Helvetica-Bold", 22)
    pdf.setFillColorRGB(0.47, 0.06, 0.16)
    pdf.drawString(48, 788, "Bukti " + kind)
    pdf.setFont("Helvetica", 13)
    pdf.drawString(48, 760, no)
    y = 712
    pdf.setFillColorRGB(0.12, 0.12, 0.12)
    for label, value in fields:
        pdf.setFont("Helvetica-Bold", 10)
        pdf.drawString(48, y, label)
        y -= 17
        pdf.setFont("Helvetica", 12)
        for line in simpleSplit(str(value), "Helvetica", 12, 470):
            pdf.drawString(48, y, line)
            y -= 16
        y -= 12
    pdf.setFont("Helvetica", 9)
    pdf.drawString(48, 48, "Donor Darah  |  " + d.iso(d.now()))
    pdf.save()
    return Response(
        buf.getvalue(),
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="bukti-{pk}.pdf"'},
    )
