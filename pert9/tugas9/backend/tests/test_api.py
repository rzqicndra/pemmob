"""Pengujian lokal dengan SQLite temporer; tidak mengubah database MySQL."""
import os
import unittest
from tempfile import TemporaryDirectory
from pathlib import Path

TMP = TemporaryDirectory()
os.environ['DATABASE_URL'] = 'sqlite:///' + str(Path(TMP.name) / 'test.db')
from alembic import command
from alembic.config import Config
from fastapi.testclient import TestClient
from sqlalchemy import event
from app.main import app
from app.database import engine, SessionLocal
from app.models import Kegiatan
from app.seed_contoh import seed
from sqlalchemy import delete


class ApiTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        command.upgrade(Config('alembic.ini'), 'head')
        command.check(Config('alembic.ini'))
        cls.client = TestClient(app)

    @classmethod
    def tearDownClass(cls):
        cls.client.close()
        engine.dispose()
        TMP.cleanup()

    def setUp(self):
        with SessionLocal.begin() as db:
            db.execute(delete(Kegiatan))

    def test_harian(self):
        seed()
        seed()
        r = self.client.get('/laporan/harian', params={'tanggal':'2026-10-06'})
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json(), {'tanggal':'2026-10-06','jumlah_kegiatan':4,'selesai':2,'pemasukan':50000,'pengeluaran':25000,'tabungan':25000,'per_kategori':[{'kategori':'Makan','total':15000},{'kategori':'Transport','total':10000}]})

    def test_harian_kosong(self):
        r = self.client.get('/laporan/harian?tanggal=2026-10-05')
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.json(), {'tanggal':'2026-10-05','jumlah_kegiatan':0,'selesai':0,'pemasukan':0,'pengeluaran':0,'tabungan':0,'per_kategori':[]})

    def test_rentang_satu_query(self):
        seed()
        queries = []
        def before(conn, cursor, statement, parameters, context, executemany):
            if statement.lstrip().upper().startswith('SELECT'):
                queries.append(statement)
        event.listen(engine, 'before_cursor_execute', before)
        try:
            r = self.client.get('/laporan/rentang?mulai=2026-10-05&sampai=2026-10-07')
        finally:
            event.remove(engine, 'before_cursor_execute', before)
        self.assertEqual(r.status_code, 200)
        self.assertEqual(len(queries), 1)
        self.assertIn('GROUP BY', queries[0].upper())
        self.assertEqual([x['tanggal'] for x in r.json()], ['2026-10-05','2026-10-06','2026-10-07'])
        self.assertEqual([x['tabungan'] for x in r.json()], [0,25000,0])
        self.assertEqual([x['jumlah_kegiatan'] for x in r.json()], [0,4,0])

    def test_batas(self):
        for a,b,code in [('2026-10-01','2026-10-31',200),('2026-10-01','2026-11-01',400),('2026-10-07','2026-10-06',400),('2026-10-06','2026-10-06',200)]:
            r = self.client.get('/laporan/rentang', params={'mulai':a,'sampai':b})
            self.assertEqual(r.status_code,code)
            if code == 200:
                self.assertEqual(len(r.json()), 31 if a != b else 1)
        self.assertEqual(self.client.get('/laporan/harian?tanggal=06-10-2026').status_code,422)

    def test_crud(self):
        payload = {'judul':'Makan siang','tanggal':'2026-10-06','tipe':'pengeluaran','nominal':15000,'kategori':'Makan'}
        r = self.client.post('/kegiatan',json=payload)
        self.assertEqual(r.status_code,201)
        id = r.json()['id']
        url = f'/kegiatan/{id}'
        self.assertEqual(self.client.post('/kegiatan',json={**payload,'judul':' '}).status_code,422)
        self.assertEqual(self.client.post('/kegiatan',json={**payload,'kategori':'Jajan'}).status_code,422)
        self.assertEqual(self.client.patch(url,json={'selesai':True}).json()['selesai'],True)
        self.assertEqual(self.client.patch(url,json={'nominal':0}).status_code,422)
        self.assertEqual(self.client.get(url).json()['nominal'],15000)
        r = self.client.get('/kegiatan?tanggal=2026-10-06&selesai=true&limit=1')
        self.assertEqual(r.headers['x-total-count'],'1')
        self.assertEqual(len(r.json()),1)
        self.assertEqual(self.client.put(url,json={**payload,'tipe':'pemasukan'}).json()['kategori'],'-')
        self.assertEqual(self.client.delete(url).status_code,204)
        self.assertEqual(self.client.get(url).status_code,404)


if __name__ == '__main__':
    unittest.main()
