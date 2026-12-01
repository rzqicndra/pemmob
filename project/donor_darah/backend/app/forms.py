from datetime import date, datetime
from typing import Annotated, Literal
from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StringConstraints,
    field_validator,
    model_validator,
)


def st(size, minimum=1):
    return Annotated[
        str,
        StringConstraints(strip_whitespace=True, min_length=minimum, max_length=size),
    ]


Email = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True,
        to_lower=True,
        max_length=254,
        pattern=r"^[^\s@]+@[^\s@]+\.[^\s@]+$",
    ),
]
Pwd = Annotated[str, Field(min_length=10, max_length=72)]
Group = Literal["A", "B", "AB", "O"]
Rh = Literal["positive", "negative"]


class Form(BaseModel):
    model_config = ConfigDict(extra="forbid")


class Login(Form):
    email: Email
    password: Annotated[str, Field(min_length=1, max_length=256)]


class EmailForm(Form):
    email: Email


class Code(EmailForm):
    code: Annotated[str, StringConstraints(pattern=r"^\d{6}$")]


class Reset(Code):
    password: Pwd


class Refresh(Form):
    refresh_token: st(180)


class Contact(Form):
    name: st(255, 3)
    nomor_telepon: Annotated[
        str,
        StringConstraints(
            strip_whitespace=True, min_length=9, max_length=30, pattern=r"^[+0-9() -]+$"
        ),
    ]
    alamat: st(1000, 3)
    kota: st(100)
    provinsi: st(100)
    tanggal_lahir: date | None = None
    jenis_kelamin: Literal["male", "female"] | None = None
    golongan_darah: Group | None = None
    rhesus: Rh | None = None
    bersedia_dihubungi: bool = False
    nama_rumah_sakit: st(255, 3) | None = None
    nomor_izin: st(100) | None = None

    def check_for(self, role):
        if role == "donor":
            if not (
                self.tanggal_lahir
                and self.jenis_kelamin
                and self.golongan_darah
                and self.rhesus
            ):
                raise ValueError("Lengkapi identitas pendonor.")
            born = self.tanggal_lahir
            today = date.today()
            if (
                born.year < 1900
                or today.year
                - born.year
                - ((today.month, today.day) < (born.month, born.day))
                < 17
            ):
                raise ValueError(
                    "Periksa tanggal lahir. Usia minimal untuk mendaftar 17 tahun."
                )
        elif not (self.nama_rumah_sakit and self.nomor_izin):
            raise ValueError("Lengkapi nama institusi dan nomor izin.")


class RegistrationProfile(Contact):
    role: Literal["donor", "pemohon_donor"]

    @model_validator(mode="after")
    def complete(self):
        self.check_for(self.role)
        return self


class Register(RegistrationProfile):
    email: Email
    password: Pwd


class GoogleLogin(Form):
    id_token: st(16384)
    registration: RegistrationProfile | None = None
    password: Annotated[str, Field(min_length=1, max_length=256)] | None = None


class Booking(Form):
    sehat_hari_ini: bool
    sedang_minum_obat: bool
    operasi_terakhir: bool
    cukup_tidur: bool
    sudah_makan: bool
    persetujuan_kebenaran_data: Literal[True]
    catatan: st(2000, 0) = ""


class Reason(Form):
    alasan: st(1000, 3)


class Need(Form):
    referensi_pasien: st(150)
    nama_dokter: st(255)
    golongan_darah: Group
    rhesus: Rh
    jumlah_kantong: Annotated[int, Field(ge=1, le=100)]
    tingkat_urgensi: Literal["normal", "urgent", "emergency"]
    dibutuhkan_pada: datetime
    catatan: st(5000, 0) = ""

    @field_validator("dibutuhkan_pada")
    @classmethod
    def aware(cls, v):
        if v.tzinfo is None:
            raise ValueError("Zona waktu wajib diisi.")
        return v
