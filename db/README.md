# Database PinjamProdi

Skrip [pinjamprodi.sql](pinjamprodi.sql) membuat tujuh tabel dan indeks di SQLite. API membaca skrip ini pada saat mulai, termasuk saat demo dijalankan. Tidak perlu mengimpor SQL secara manual.

| Tabel | Fungsi |
| --- | --- |
| `users` | Akun, peran, dan biodata mahasiswa |
| `sessions` | Sesi pengguna dan batas waktu |
| `items` | Katalog, jumlah unit, dan unit dalam pemeriksaan |
| `loans` | Relasi peminjam dan barang, tanggal, jumlah, dan status |
| `loan_events` | Riwayat perubahan status dan petugas terkait |
| `favorites` | Pilihan barang favorit per pengguna |
| `notifications` | Pemberitahuan kepada pengguna |

Untuk memeriksa skema secara terpisah, buka terminal di folder `db/`, jalankan `sqlite3 uji.db` lalu ketik:

```sql
.read pinjamprodi.sql
.tables
PRAGMA integrity_check;
PRAGMA foreign_key_check;
```

Hasil yang diharapkan adalah tujuh tabel, `ok` untuk integritas, dan tidak ada baris pelanggaran relasi. Berkas uji ini terpisah dari `db/data/pinjamprodi.db` yang digunakan server lokal. Direktori data dapat diubah dengan `PINJAMPRODI_DATA_DIR`. Data akun maupun riwayat peminjaman tidak disimpan di Git.

Data contoh untuk mode demo disiapkan oleh [seed.py](../api/app/seed.py). Untuk memindahkan data versi lama, ikuti [panduan migrasi](../README.md#basis-data-dan-migrasi).
