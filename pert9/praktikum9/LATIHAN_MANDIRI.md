# Latihan Mandiri Pertemuan 9 — Bagian 5

1. **Filter selesai:** sudah diimplementasikan pada `GET /kegiatan?selesai=true|false`.
2. **Urut terbaru/terlama:** sudah diimplementasikan pada `GET /kegiatan?urut=terbaru|terlama`. Pengelompokan kegiatan belum selesai tetap didahulukan seperti contoh bagian E.
3. **Revisi 0001b catatan:** lakukan sementara di lingkungan pengembangan, lalu hapus kembali agar Pertemuan 10 tetap berawal dari revisi 0001.

   - Tambahkan sementara ke `backend/app/models.py`:

   ```python
   from sqlalchemy import Text
   catatan: Mapped[str | None] = mapped_column(Text, nullable=True)
   ```

   `catatan` diletakkan sebagai field di kelas `Kegiatan`, bukan pada level modul.

   - Pada CMD, jalankan:

   ```cmd
   docker compose exec api alembic revision --autogenerate --rev-id 0001b -m tambah_catatan
   docker compose exec api alembic upgrade head
   docker compose exec api alembic current
   ```

   - Periksa kolom `catatan` di Adminer. Simpan screenshot. Kemudian:

   ```cmd
   docker compose exec api alembic downgrade -1
   docker compose exec api alembic current
   ```

   - Hapus revisi `0001b_tambah_catatan.py`, dan hapus kembali field `catatan` serta import `Text` dari `models.py`.
   - Periksa `docker compose exec api alembic check`. **Jangan meninggalkan revisi 0001b** setelah latihan.
4. **Tanggal salah:** request `"tanggal":"06-10-2026"` tidak memenuhi format ISO `YYYY-MM-DD`, sehingga FastAPI/Pydantic membalas HTTP 422 dengan detail validasi tanggal. Tanggal valid: `"2026-10-06"`.

**Perhatikan:** Tugas ini memerlukan percobaan nyata dan screenshot sendiri. Jangan menjalankan downgrade `0001` karena akan menghapus tabel utama.
