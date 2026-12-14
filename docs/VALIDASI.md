# PinjamProdi v2 · Hasil pengujian lokal

Tanggal 14 Desember 2026. Lingkungan: Python 3.12, FastAPI 0.162.0, SQLite, Flutter 3.47.9, Dart 3.13.7.

| Pemeriksaan | Hasil |
| --- | --- |
| SQLite | Skema dapat dijalankan berulang. Pemeriksaan integritas dan relasi berhasil. |
| Backend | 23 tes lulus. Mencakup pendaftaran, biodata wajib, sesi, migrasi, hak akses, perebutan stok terakhir, pembatalan, keterlambatan, pengambilan dan pengembalian. |
| Flutter | Analisis statis bersih. 14 tes lulus, termasuk navigasi pada lebar 320, 390, 768 dan 1440 piksel. |
| Build web | Berhasil dibuat dengan tombol demo untuk kedua peran. Langkah kompilasi tersedia di [README](../README.md#menjalankan-demo-lokal). |
| Dua sesi browser | Akun baru berhasil mendaftar, mengisi biodata, keluar dan masuk ulang langsung ke katalog. Mahasiswa memesan satu dari empat proyektor. Kode `PP-00001` muncul di akun mahasiswa dan loket TU. Serah terima oleh petugas mengubah status menjadi Dipinjam; setelah pengembalian, empat unit tersedia. Tidak ada kesalahan konsol pada pengujian akhir. |
| Simulasi stok | Seluruh 168 hasil sesuai dengan perhitungan acuan alokasi dua unit; metode penjumlahan langsung cocok pada 159 kasus. |

Data yang digunakan merupakan contoh lokal. [Hasil simulasi](hasil_simulasi.csv) dan [program simulasi](../backend/experiment.py) tersedia untuk pengujian ulang.

## Bukti tampilan

- [Masuk](preview-login.png) · [Lengkapi biodata](preview-biodata.png)
- [Katalog](preview-home.png) · [Detail barang](preview-detail.png) · [Bukti reservasi](preview-ticket.png)
- [Loket TU](preview-tudetail.png) · [Dipinjam](preview-borrowed.png) · [Selesai](preview-returned.png)
- [Tampilan desktop](preview-desktop.png)

Verifikasi ini mencakup aplikasi web lokal. Pengujian APK di perangkat Android fisik, peluncur di Windows, Docker, dan publikasi daring belum dilakukan untuk versi ini.
