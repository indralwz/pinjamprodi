# PinjamProdi · Peminjaman Inventaris Program Studi

Aplikasi peminjaman perangkat perkuliahan untuk mahasiswa dan petugas Tata Usaha (TU). Flutter melayani antarmuka Android dan web, FastAPI melayani REST API, dan SQLite menyimpan akun, biodata, sesi, inventaris, reservasi, serta riwayat serah terima.

![Tampilan katalog, detail, dan bukti peminjaman](docs/preview.png)

## Struktur proyek

| Folder | Isi | Berkas utama |
| --- | --- | --- |
| [frontend/](frontend/) | Aplikasi Flutter untuk mahasiswa dan petugas TU | [main.dart](frontend/lib/main.dart) |
| [api/](api/) | API dan logika backend FastAPI | [main.py](api/app/main.py) |
| [db/](db/) | Skrip database SQLite, relasi, dan indeks | [pinjamprodi.sql](db/pinjamprodi.sql) |
| [docs/](docs/) | Dokumentasi API, tangkapan layar, dan pengujian | [VALIDASI.md](docs/VALIDASI.md) |

Unduh atau kloning seluruh repositori agar API dapat membaca skrip SQL di folder `db/`. Proyek Flutter yang dibuka di Android Studio adalah folder `frontend/`.

## Menjalankan demo lokal

Pasang Flutter dan Python 3.12 dengan pip. Di Windows, tambahkan Python ke PATH. Di Linux, paket `python3-venv` mungkin diperlukan. Gunakan koneksi internet saat menyiapkan aplikasi.

1. Unduh **Code → Download ZIP** dan ekstrak seluruh isinya, atau kloning repositori. Buka terminal di folder yang berisi `run_demo.py`.
2. Buat aplikasi web dari kode sumber. Git tidak menyimpan hasil kompilasi.

   ```sh
   cd frontend
   flutter pub get
   flutter build web --release --no-web-resources-cdn --no-wasm-dry-run
   cd ..
   ```

3. Buka **Jalankan_Windows.bat** atau jalankan `python run_demo.py` (macOS/Linux: `python3 run_demo.py`). Saat pertama dijalankan, peluncur membuat lingkungan Python dan mengunduh dependensi.
4. Buka [http://127.0.0.1:8000](http://127.0.0.1:8000) jika browser tidak terbuka otomatis. API interaktif tersedia di [http://127.0.0.1:8000/docs](http://127.0.0.1:8000/docs). Biarkan terminal terbuka selama demo. Untuk berhenti, tekan Ctrl+C.

Untuk menjalankan demo kembali, ulangi langkah 3 dan 4. Akun dan riwayat tersimpan di `db/data/pinjamprodi.db`, terpisah dari cache browser. Jika mengubah kode Flutter, ulangi langkah 2 terlebih dahulu. Untuk menjalankan backend dan frontend secara terpisah, lihat [petunjuk pengembangan](#mengembangkan-dari-kode-sumber).

## Skenario demo dengan dua peran

- **Mahasiswa:** tekan **Daftar**, isi email dan kata sandi minimal 8 karakter yang memuat huruf dan angka. Sesi pertama langsung terbuka. Isi Nama Lengkap, NIM (8–20 digit), Angkatan, dan Prodi. Jika proses terhenti, formulir muncul lagi sampai lengkap. Setelah disimpan, masuk berikutnya langsung membuka katalog.
- Pilih **Proyektor Epson**. Periksa deskripsi, total dan sisa unit. Tekan **Pinjam** untuk satu unit hari ini, atau ubah tanggal dan jumlah terlebih dahulu. Reservasi menahan stok dan menghasilkan kode `PP-xxxxx`. Bukti bisa dibuka kembali di menu **Pinjaman**.
- **Petugas TU:** gunakan jendela privat terpisah agar sesi mahasiswa tetap terbuka. Masuk sebagai **Petugas TU**, cari kode atau NIM dan buka transaksinya. Di loket, cocokkan kode, nama dan NIM dengan KTM asli. Tekan **Konfirmasi pengambilan → Konfirmasi** saat barang diserahkan. Hanya petugas yang dapat mengubah status menjadi **Dipinjam**.
- **Mahasiswa:** tekan tombol muat ulang di bukti atau tunggu penyegaran otomatis sekitar 20 detik. Kembalikan barang ke loket paling lambat pada tanggal kembali.
- **Petugas:** pilih **Catat pengembalian**. Kondisi **Baik** membuat unit tersedia lagi. Kondisi **Perlu pemeriksaan** menahan unit sampai petugas mengurangi jumlah pemeriksaan di menu **Inventaris**.

| Akun demo lokal | Email | Kata sandi |
| --- | --- | --- |
| Mahasiswa | mahasiswa@pinjamprodi.app | PinjamProdi123! |
| Petugas TU | admin@pinjamprodi.app | Admin123! |

Semua 12 jenis barang, jumlah, dan lokasi merupakan data contoh, bukan data resmi kampus. Petugas dapat mengubah stok, lokasi dan deskripsi atau menambahkan barang. Satu instalasi melayani satu katalog prodi bersama. Kolom Prodi merupakan identitas peminjam. Alur ini tidak memverifikasi email universitas, lokasi GPS, atau KTM secara otomatis; petugas melakukan pemeriksaan fisik.

## Aturan peminjaman

- Maksimal tiga transaksi aktif per mahasiswa. Peminjam yang terlambat harus mengembalikan barang terlebih dahulu.
- Jadwal berdasarkan WIB. Pilihan bawaan satu hari. Tanggal awal dan akhir dihitung, durasi maksimum tergantung barang. Stok memperhitungkan pemesanan, unit dalam pemeriksaan, dan pinjaman terlambat.
- Reservasi yang belum diambil bisa dibatalkan. Setelah tanggal akhir terlewat, server membatalkan reservasi yang belum diambil saat permintaan API berikutnya. Barang yang sudah diambil tetap terhitung sampai diterima TU.
- Pendaftaran selalu menghasilkan akun mahasiswa. Kata sandi di-hash dengan Argon2. Sesi dapat dicabut saat keluar dan berakhir setelah tujuh hari. Biodata tersimpan di server meski sesi berakhir.

## Mengembangkan dari kode sumber

Contoh perintah di bawah menggunakan dua terminal, dimulai dari akar repositori. Versi yang diuji: Python 3.12, Flutter 3.47.9, Dart 3.13.7.

```sh
cd api
python -m venv .venv
# Linux/macOS: source .venv/bin/activate
# Windows PowerShell: .venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

```sh
cd frontend
flutter pub get
flutter run -d chrome --web-port 5173
```

Untuk menghasilkan paket web lokal gunakan `flutter build web --release --no-web-resources-cdn --no-wasm-dry-run` dari `frontend`. Hentikan server sebelumnya sebelum menjalankan `run_demo.py`. Emulator Android menggunakan alamat `10.0.2.2:8000`. Gunakan `--dart-define=API_BASE_URL=https://alamat-server` untuk mengatur server lain tanpa akhiran `/api`.

## Basis data dan migrasi

Skema SQLite berada di [db/pinjamprodi.sql](db/pinjamprodi.sql). Server otomatis menjalankan skema dan menambahkan contoh dari `seed.py` ketika basis data demo kosong. Untuk membuat skema kosong secara manual gunakan `sqlite3 pinjamprodi.db < db/pinjamprodi.sql` dari akar proyek untuk salinan terpisah. Skrip SQL tidak berisi kredensial maupun data pribadi.

Jika menggunakan versi lama, hentikan server dan cadangkan seluruh folder data lama (`backend/data` pada versi sebelumnya). Salin cadangan tersebut ke `db/data` sebelum server pertama kali dijalankan. Jika nama file basis data lama berbeda, ubah nama salinannya menjadi `pinjamprodi.db` dan sesuaikan juga nama berkas pendamping `-wal` dan `-shm` jika ada. Jangan menimpa data baru. Akun lama tetap memakai email dan kata sandi yang sudah didaftarkan. Saat startup, `migrate_v2.py` mempertahankan ID pengguna dan relasi serta menambahkan Angkatan. Mahasiswa lama melengkapi data yang belum ada. Migrasi menyesuaikan inventaris contoh asli dan tidak menimpa barang yang sudah diedit petugas.

Gunakan peluncur hanya untuk demo lokal. Untuk server dengan data asli gunakan `PINJAMPRODI_DEMO=0`, email dan kata sandi admin sendiri serta penyimpanan persisten. Pada server dengan sistem berkas sementara, SQLite dapat hilang ketika instans diganti. Lihat [konfigurasi server](docs/DEPLOYMENT.md).

## Pengujian dan dokumentasi

- Dari `api`: `python -m pytest -q` dan `python experiment.py`.
- Dari `frontend`: `flutter analyze` dan `flutter test`.
- [Ringkasan pengujian](docs/VALIDASI.md) · [Kontrak API](docs/API.md) · [OpenAPI](docs/openapi.json) · [Postman](docs/PinjamProdi.postman_collection.json)
