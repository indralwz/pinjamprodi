import os

from pydantic import ValidationError

from .database import connect, now, transaction
from .schemas import COUNTER, OWNER, Login
from .security import password_hasher

def item(name, code, category, description, total, days, icon, color):
    return (name, code, category, OWNER, description, COUNTER, total, days, icon, color)


ITEMS = [
    item('Proyektor Epson', 'PRJ-001', 'Presentasi',
         'Proyektor untuk presentasi kelas, seminar, dan sidang. Satu set berisi proyektor, kabel HDMI, kabel daya, remote, dan tas.', 4, 3, 'projector', 'blue'),
    item('Kabel Olor 10 m', 'ELK-001', 'Kabel',
         'Kabel roll sepanjang 10 meter dengan empat stopkontak. Cocok untuk meja praktikum atau ruang kelas yang jauh dari sumber listrik.', 8, 3, 'cable', 'orange'),
    item('Kamera Mirrorless', 'CAM-001', 'Dokumentasi',
         'Kamera dengan lensa kit, baterai, pengisi daya, kartu memori, dan tas. Salin rekaman pribadi sebelum dikembalikan.', 2, 3, 'camera', 'purple'),
    item('Mikrofon Nirkabel', 'AUD-002', 'Audio',
         'Satu set mic wireless untuk presentasi dan seminar. Dilengkapi penerima sinyal, baterai, serta kabel audio.', 5, 3, 'mic', 'mint'),
    item('Laptop Presentasi', 'LPT-001', 'Komputasi',
         'Laptop untuk demonstrasi program, sidang, dan presentasi. Termasuk pengisi daya dan tas. Keluar dari akun pribadi sebelum mengembalikan.', 3, 2, 'laptop', 'blue'),
    item('Speaker Portabel', 'AUD-001', 'Audio',
         'Pengeras suara aktif dengan koneksi Bluetooth dan masukan mikrofon. Termasuk adaptor daya dan kabel audio.', 3, 3, 'speaker', 'orange'),
    item('Adaptor USB-C', 'ADP-001', 'Kabel',
         'Hub USB-C ke HDMI dan USB-A. Gunakan untuk menghubungkan laptop yang mendukung keluaran video USB-C ke proyektor kelas.', 6, 3, 'adapter', 'mint'),
    item('Tripod Kamera', 'DOC-001', 'Dokumentasi',
         'Tripod aluminium dengan dudukan kamera yang dapat dilepas, kepala putar, dan tas. Cocok untuk merekam presentasi.', 4, 3, 'tripod', 'purple'),
    item('Kabel HDMI 3 m', 'HDM-001', 'Kabel',
         'Kabel HDMI ke HDMI sepanjang tiga meter untuk menghubungkan laptop dengan monitor atau proyektor.', 9, 3, 'hdmi', 'blue'),
    item('Router Wi-Fi', 'NET-001', 'Komputasi',
         'Router nirkabel untuk praktikum jaringan. Termasuk adaptor dan kabel LAN. Kembalikan konfigurasi sesuai petunjuk laboratorium.', 3, 2, 'router', 'mint'),
    item('Remote Presentasi', 'PTR-001', 'Presentasi',
         'Remote untuk berpindah slide presentasi dari jarak jauh. Sertakan penerima USB di dalam kompartemennya saat kembali.', 5, 3, 'pointer', 'orange'),
    item('Layar Proyektor', 'PRJ-002', 'Presentasi',
         'Layar portabel dengan penyangga lipat untuk kelas dan seminar. Gulung kembali dan rapikan kaki penyangga setelah digunakan.', 2, 2, 'screen', 'purple'),
]


def bootstrap_admin():
    with connect() as db, transaction(db):
        if db.execute("SELECT 1 FROM users WHERE role='admin'").fetchone():
            return
        try:
            login = Login(email=os.getenv('PINJAMPRODI_ADMIN_EMAIL', ''),
                          password=os.getenv('PINJAMPRODI_ADMIN_PASSWORD', ''))
            if len(login.password) < 16:
                raise ValueError()
        except (ValidationError, ValueError):
            raise RuntimeError('Isi PINJAMPRODI_ADMIN_EMAIL dan PINJAMPRODI_ADMIN_PASSWORD '
                               '(16–128 karakter) untuk membuat admin pertama.') from None
        db.execute('''INSERT INTO users(name,email,nim,department,role,password_hash,created_at)
            VALUES (?,?,?,?,?,?,?)''', ('Petugas TU', login.email, '00000000001',
            'Tata Usaha Prodi', 'admin', password_hasher.hash(login.password), now()))


def _insert_items(db):
    db.executemany('''INSERT INTO items(name,code,category,organization,description,location,total,max_days,icon,color,created_at)
        VALUES (?,?,?,?,?,?,?,?,?,?,?)''', [(*row, now()) for row in ITEMS])


def seed_catalog():
    with connect() as db, transaction(db):
        if not db.execute('SELECT 1 FROM items').fetchone():
            _insert_items(db)


def seed_demo():
    with connect() as db, transaction(db):
        if db.execute('SELECT COUNT(*) FROM users').fetchone()[0]:
            return
        for name, email, nim, department, role, password in [
            ('Nadia Putri', 'mahasiswa@pinjamprodi.app', '24051234567', 'Sistem Informasi', 'student', 'PinjamProdi123!'),
            ('Petugas TU', 'admin@pinjamprodi.app', '00000000001', 'Tata Usaha Prodi', 'admin', 'Admin123!'),
        ]:
            db.execute('INSERT INTO users(name,email,nim,department,role,password_hash,created_at) VALUES (?,?,?,?,?,?,?)',
                       (name, email, nim, department, role, password_hasher.hash(password), now()))
        db.execute("UPDATE users SET angkatan=2024 WHERE role='student'")
        if not db.execute('SELECT 1 FROM items').fetchone():
            _insert_items(db)
        student = db.execute("SELECT id FROM users WHERE role='student'").fetchone()[0]
        db.execute("INSERT INTO favorites SELECT ?, id FROM items WHERE code IN ('CAM-001','PRJ-001')", (student,))
        db.execute('INSERT INTO notifications(user_id,title,body,created_at) VALUES (?,?,?,?)',
                   (student, 'Selamat datang di PinjamProdi!', 'Pilih barang dan tekan Pinjam. Tunjukkan kode dan KTM di TU untuk mengambilnya.', now()))
