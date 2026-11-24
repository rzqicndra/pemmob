"""Uji HTTP nyata terhadap API yang sedang berjalan, tanpa mengubah data."""
import json
from urllib.request import urlopen
from urllib.error import HTTPError

BASE = 'http://127.0.0.1:8000'


def get(path, status=200):
    try:
        with urlopen(BASE + path, timeout=20) as res:
            code, body = res.status, res.read()
    except HTTPError as exc:
        code, body = exc.code, exc.read()
    if code != status:
        raise RuntimeError(f'{path}: HTTP {code}, diharapkan {status}: {body!r}')
    data = json.loads(body)
    print(f'HTTP {code} {path}\n{json.dumps(data, indent=2, ensure_ascii=False)}')
    return data


def cek(condition, message):
    if not condition:
        raise RuntimeError(message)


def main():
    harian = get('/laporan/harian?tanggal=2026-10-06')
    expected = {'tanggal':'2026-10-06','jumlah_kegiatan':4,'selesai':2,'pemasukan':50000,'pengeluaran':25000,'tabungan':25000,'per_kategori':[{'kategori':'Makan','total':15000},{'kategori':'Transport','total':10000}]}
    cek(harian == expected, 'Hasil harian berbeda dari contoh Modul 7.')
    rentang = get('/laporan/rentang?mulai=2026-10-05&sampai=2026-10-07')
    cek([r['tanggal'] for r in rentang] == ['2026-10-05','2026-10-06','2026-10-07'], 'Tanggal rentang tidak lengkap.')
    cek(rentang[1] == {k:v for k,v in expected.items() if k != 'per_kategori'}, 'Ringkasan tanggal contoh tidak cocok.')
    for row in (rentang[0], rentang[2]):
        cek(all(row[k] == 0 for k in ('jumlah_kegiatan','selesai','pemasukan','pengeluaran','tabungan')), 'Tanggal sekitar contoh tidak kosong; periksa data yang sudah ada.')
    get('/laporan/rentang?mulai=2026-10-07&sampai=2026-10-06', 400)
    get('/laporan/rentang?mulai=2026-10-01&sampai=2026-11-01', 400)
    cek(len(get('/laporan/rentang?mulai=2026-10-01&sampai=2026-10-31')) == 31, 'Rentang 31 hari tidak lengkap.')
    get('/laporan/harian?tanggal=06-10-2026', 422)
    print('LULUS: seluruh pemeriksaan HTTP laporan.')


if __name__ == '__main__':
    main()
