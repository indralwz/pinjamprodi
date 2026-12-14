# Demo PinjamProdi di Render

Aplikasi web Flutter dan API FastAPI disajikan oleh satu layanan. Untuk mencoba aplikasi secara lokal, ikuti README. Panduan di bawah untuk membuat demo daring bila diperlukan.

## 1. Kode sumber

Repositori: [indralwz/pinjamprodi](https://github.com/indralwz/pinjamprodi). Untuk repositori privat, pastikan dosen memiliki akses. Kode Flutter berada di `mobile`, layanan FastAPI di `backend`, dan skema SQLite di `backend/app/pinjamprodi.sql`.

## 2. Render Blueprint

1. Di [Render](https://dashboard.render.com/), hubungkan repositori GitHub, kemudian pilih **New → Blueprint**. Pilih cabang main dan berkas `render.yaml` di direktori utama. Pastikan hanya satu layanan web gratis yang tertera.
2. Masukkan `PINJAMPRODI_ADMIN_PASSWORD` (16–128 karakter) langsung di pengaturan Render. Alamat admin bawaan konfigurasi adalah `admin@pinjamprodi.app`. Gunakan kata sandi baru khusus demo. Jangan memasukkan kredensial ke dalam Git.
3. Setelah build selesai, buka URL layanan yang diberikan Render, lalu tambahkan `/api/health` untuk memeriksa status. Hasil yang diharapkan: `status` bernilai `ok` dan `app` bernilai `PinjamProdi`. Coba registrasi mahasiswa dengan data fiktif, reservasi, dan konfirmasi pengambilan di loket TU.
4. Auto-deploy dimatikan. Setelah mengubah sumber, lakukan deploy manual jika dibutuhkan. Pada layanan gratis, SQLite lokal dapat hilang ketika layanan berhenti, dimulai ulang, atau di-deploy ulang. Gunakan data fiktif untuk demo.

Mode daring menonaktifkan login cepat lokal, membuat admin awal dari konfigurasi, dan menambahkan 12 jenis barang fiktif saat katalog kosong. Pada basis data yang sudah memiliki admin, prosedur awal tidak mengganti kata sandi. Jangan mengunggah basis data lokal ke server.

## 3. APK opsional

Setelah ada alamat HTTPS, buka **Actions → APK demo → Run workflow**. Isi alamat utama layanan tanpa tambahan `/api`. Jika berhasil, unduh artefak `pinjamprodi-apk-debug`. Berkas ini untuk pengujian perangkat.

Referensi: [batas layanan gratis Render](https://render.com/docs/free) dan [spesifikasi Blueprint](https://render.com/docs/blueprint-spec).
