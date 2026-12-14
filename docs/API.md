# REST API PinjamProdi 2.0

Basis URL lokal `http://127.0.0.1:8000/api`. Kirim JSON dengan `Content-Type: application/json`. Rute terlindungi memerlukan `Authorization: Bearer <access_token>`. Lihat [spesifikasi OpenAPI](openapi.json) atau `http://127.0.0.1:8000/docs` ketika server berjalan.

## Masuk dan biodata

1. `POST /auth/register` untuk membuat akun mahasiswa atau `POST /auth/login` untuk membuka sesi. Kedua operasi mengembalikan `access_token`, `token_type` dan `user`.

```json
{"email":"mahasiswa@example.org","password":"Contoh123!"}
```

2. Jika `user.profile_complete` bernilai `false`, klien wajib menampilkan biodata. Hanya akses profil dan keluar yang diizinkan di antara rute yang membutuhkan autentikasi. `PATCH /me` menerima keempat kolom berikut dalam satu permintaan.

```json
{"name":"Nadia Putri","nim":"24050000012","angkatan":2024,"department":"S1 Sistem Informasi"}
```

3. `GET /me` mengembalikan profil dari SQLite untuk pemulihan sesi. Pengguna yang sudah melengkapi profil tidak perlu mengirim data ulang. `POST /auth/logout` mencabut token saat ini.

NIM adalah teks agar angka nol di awal tetap ada. NIM harus unik dan tidak dapat diganti selama masih ada transaksi aktif. Angkatan berupa angka tahun masuk. Petugas memakai akun khusus dari konfigurasi server; pendaftaran publik tidak menerima kolom role.

## Katalog dan serah terima

| Rute | Fungsi |
| --- | --- |
| `GET /health` | Status dan tanggal server WIB, tanpa login |
| `GET /categories` | Kategori perangkat prodi |
| `GET /items` | Katalog; filter `q`, `category`, `favorite`, `start_date`, `end_date` |
| `GET /items/{id}` | Detail dan ketersediaan hari ini: `total`, `available`, `maintenance` |
| `GET /items/{id}/availability` | Sisa stok untuk rentang `start_date` sampai `end_date`, format YYYY-MM-DD |
| `PUT /items/{id}/favorite`, `DELETE /items/{id}/favorite` | Simpan atau hapus favorit pengguna |
| `POST /loans` | Tahan stok; khusus mahasiswa |
| `GET /loans`, `GET /loans/{id}` | Daftar dan bukti beserta riwayat. Mahasiswa hanya melihat miliknya. |
| `POST /loans/{id}/cancel` | Lepas reservasi sebelum diserahkan |
| `POST /loans/{id}/action` | Konfirmasi pengambilan, pengembalian, atau penolakan oleh TU |
| `GET /notifications`, `POST /notifications/read` | Notifikasi dan penandaan dibaca |
| `GET /dashboard` | Jumlah inventaris dan ringkasan transaksi sesuai peran |
| `POST /items`, `PUT /items/{id}`, `DELETE /items/{id}` | Tambah, ubah, atau arsipkan barang oleh petugas |

Contoh permintaan saat menekan **Pinjam**:

```json
{"item_id":1,"request_key":"contoh-unik-8127"}
```

Gunakan kunci baru 8–100 karakter untuk setiap tindakan berbeda. Jika respons terputus, pengiriman ulang dengan kunci dan data sama mengembalikan transaksi yang sama. `quantity` bawaan 1, `start_date` hari ini WIB dan `end_date` sama dengan tanggal mulai; `purpose` opsional. Server memeriksa stok dan mencatat transaksi dalam satu transaksi SQLite. Respons HTTP 201 memuat `reference` (contoh `PP-00001`), `location`, dan `status`.

| Status internal | Makna |
| --- | --- |
| `approved` | Stok sudah dipesan. Menunggu konfirmasi TU. Belum diserahkan. |
| `borrowed` | TU mencatat serah terima fisik. |
| `returned` | Barang dikembalikan; kondisi dicatat. |
| `cancelled`, `rejected` | Batal, kedaluwarsa, atau ditolak. Stok dilepas. |
| `pending` | Hanya pengajuan lama sebelum migrasi. Aksi `approve` berlaku khusus status ini. |

Sesudah memeriksa KTM dan kode di loket, petugas mengirim `{"action":"collect"}` ke rute tindakan. Untuk pengembalian gunakan `{"action":"return","condition":"Baik"}` atau kondisi `Perlu pemeriksaan`. Penolakan memerlukan `{"action":"reject","note":"Alasan penolakan"}`. Hanya petugas yang berwenang mencatat ketiga tindakan ini.

Kesalahan: 401 sesi tidak valid; 403 akses peran, kepemilikan, atau biodata; 404 data tidak ditemukan; 409 stok tidak cukup, konflik identitas atau status; 422 validasi formulir.
