"""Uji hanya pada instalasi lokal khusus QA, dengan transport email Laravel log."""
import io
import json
import os
from pathlib import Path
import re
import subprocess
import uuid
from datetime import datetime, timedelta, timezone
import httpx
from PIL import Image

root = Path(__file__).resolve().parent
tag = uuid.uuid4().hex[:10]
pwd = os.environ["QA_PWD"]
php = os.environ.get("PHP_BINARY", "php")


def website(action, *args):
    raw = subprocess.check_output([php, root / "filament.php", action, tag, *args])
    return json.loads(raw)


if os.getenv("APP_ENV") != "testing" or os.getenv("DB_DATABASE") != "donor_qa_website":
    raise SystemExit("Gunakan database donor_qa_website dan APP_ENV=testing.")
event = website("setup")["id"]
with httpx.Client(base_url="http://127.0.0.1:18080", timeout=15, trust_env=False) as api:
    def call(method, path, expected=200, **kwargs):
        result = api.request(method, path, **kwargs)
        assert result.status_code == expected, (path, result.status_code, result.text[:350])
        return result

    def account(alias, role, **fields):
        email = f"{alias}-{tag}@example.test"
        log = Path(os.environ["LARAVEL_ROOT"]) / "storage/logs/laravel.log"
        offset = log.stat().st_size if log.exists() else 0
        call("POST", "/v1/auth/register", 201, json=dict(name="Akun Integrasi "+alias,
             email=email, password=pwd, role=role, nomor_telepon="081200001234", kota="Tangerang",
             provinsi="Banten", alamat="Alamat pengujian", **fields))
        subprocess.run([php, root.parent / "kirim-email.php", "--once"], check=True)
        with log.open("rb") as f:
            f.seek(offset)
            delivered = f.read().decode()
        assert email in delivered
        code = re.search(r"Kode Anda (\d{6})", delivered).group(1)
        call("POST","/v1/auth/verify",json={"email":email,"code":code})
        auth = call("POST","/v1/auth/login",json={"email":email,"password":pwd}).json()
        return {"Authorization":"Bearer "+auth["access_token"]}

    assert call("GET","/health").json()["mode"] == "website"
    assert call("GET","/ready").json()["ready"]
    donor = account("donor","donor",tanggal_lahir="1998-03-01",jenis_kelamin="male",golongan_darah="O",rhesus="positive")
    found=call("GET","/v1/jadwal",headers=donor,params={"q":tag,"tersedia":"true","limit":1}).json()
    assert found["items"][0]["id"] == event and found["items"][0]["sisa"] == 3
    assert not call("GET","/v1/jadwal",headers=donor,params={"q":"absent-"+tag}).json()["items"]
    key={**donor,"Idempotency-Key":str(uuid.uuid4())}
    answers=dict(sehat_hari_ini=True,sedang_minum_obat=False,operasi_terakhir=False,cukup_tidur=True,sudah_makan=True,persetujuan_kebenaran_data=True)
    path=f"/v1/jadwal/{event}/pendaftaran"
    book=call("POST",path,201,headers=key,json=answers).json()
    assert call("POST",path,201,headers=key,json=answers).json()==book
    assert website("pendaftaran",book["nomor"])["status"]=="approved"
    history=call("GET","/v1/pendaftaran?limit=1",headers=donor).json()["items"][0]
    assert (history["nomor_pendaftaran"],history["status"])==(book["nomor"],"approved")
    print("LULUS pendonor: jadwal Laravel, OTP, JWT, pendaftaran, nomor sama di Filament, persetujuan terbaca lewat API.",flush=True)
    org=account("rs","pemohon_donor",nama_rumah_sakit="Institusi Pengujian",nomor_izin="QA-"+tag)
    website("institusi")
    assert call("GET","/v1/me",headers=org).json()["status_verifikasi"]=="approved"
    doc=io.BytesIO();Image.new("RGB",(16,20),"white").save(doc,"PNG")
    form=dict(referensi_pasien="UJI-"+tag,nama_dokter="Dokter Uji",golongan_darah="A",rhesus="positive",jumlah_kantong=1,tingkat_urgensi="normal",dibutuhkan_pada=(datetime.now(timezone.utc)+timedelta(days=3)).isoformat())
    req=call("POST","/v1/pengajuan",201,headers={**org,"Idempotency-Key":str(uuid.uuid4())},
             data={"data":json.dumps(form)},files={"lampiran":("uji.png",doc.getvalue(),"image/png")}).json()
    assert website("pengajuan",req["nomor"])["status"]=="under_review"
    assert call("GET","/v1/pengajuan?limit=1",headers=org).json()["items"][0]["status"]=="under_review"
    assert call("GET",f"/v1/bukti/pengajuan/{req['id']}",headers=org).content.startswith(b"%PDF-")
    download = website("file",req["nomor"])
    assert download == {"status":200,"mime":"image/png"}, download
    assert website("file_donor",req["nomor"])["status"] == 403
    call("GET","/v1/pengajuan",403,headers=donor)
    print("LULUS institusi: verifikasi, pengajuan, lampiran privat, tinjauan Laravel, status lewat API, dan bukti PDF.",flush=True)
    if os.environ.get("DONOR_QA_RESULT"):
        Path(os.environ["DONOR_QA_RESULT"]).write_text(tag)
