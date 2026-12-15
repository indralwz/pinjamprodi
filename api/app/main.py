import os
import sqlite3
from contextlib import asynccontextmanager
from datetime import date, timedelta

from fastapi import Depends, FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware

from .database import EXPIRED, get_db, initialize, now, today, transaction
from .schemas import CATEGORIES, ItemInput, LoanAction, LoanInput, Login, Profile, Register
from .security import admin_user, bearer, create_session, current_user, password_hasher, public_user, session_user, token_hash
from .seed import bootstrap_admin, seed_catalog, seed_demo
from .web import install_web_frontend


@asynccontextmanager
async def lifespan(app):
    initialize()
    if os.getenv('PINJAMPRODI_DEMO', '1') == '1':
        seed_demo()
    else:
        bootstrap_admin()
        if os.getenv('PINJAMPRODI_SEED_CATALOG') == '1':
            seed_catalog()
    yield


app = FastAPI(title='PinjamProdi API', version='2.0.0', description='Inventaris prodi dan pengambilan di loket TU.', lifespan=lifespan)
origins = os.getenv('PINJAMPRODI_CORS_ORIGINS', 'http://localhost:5173,http://127.0.0.1:5173').split(',')
app.add_middleware(CORSMiddleware, allow_origins=origins, allow_methods=['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
                   allow_headers=['Authorization', 'Content-Type'])


def require_item(db, item_id, include_inactive=False):
    row = db.execute('SELECT * FROM items WHERE id=?', (item_id,)).fetchone()
    if row is None or (not include_inactive and not row['active']):
        raise HTTPException(404, 'Barang tidak ditemukan atau sudah diarsipkan.')
    return row


def available(db, item, start, end, exclude=None):
    rows = db.execute("SELECT * FROM loans WHERE item_id=? AND status IN ('approved','borrowed')", (item['id'],)).fetchall()
    peak = 0
    day = start
    while day <= end:
        used = 0
        for row in rows:
            if row['id'] == exclude:
                continue
            overdue = row['status'] == 'borrowed' and row['end_date'] < str(today())
            if row['start_date'] <= str(day) and (overdue or row['end_date'] >= str(day)):
                used += row['quantity']
        peak = max(peak, used)
        day += timedelta(days=1)
    return max(0, item['total'] - item['maintenance'] - peak)


def peak_committed(db, item_id):
    rows = db.execute("SELECT * FROM loans WHERE item_id=? AND status IN ('approved','borrowed')", (item_id,)).fetchall()
    overdue = sum(r['quantity'] for r in rows if r['status'] == 'borrowed' and r['end_date'] < str(today()))
    events = {}
    for row in rows:
        if row['end_date'] < str(today()):
            continue
        start = max(str(today()), row['start_date'])
        end = str(date.fromisoformat(row['end_date']) + timedelta(days=1))
        events[start] = events.get(start, 0) + row['quantity']
        events[end] = events.get(end, 0) - row['quantity']
    current = peak = overdue
    for day in sorted(events):
        current += events[day]
        peak = max(peak, current)
    return peak


def item_json(db, item, user_id, start=None, end=None):
    data = dict(item)
    data['available'] = available(db, item, start or today(), end or start or today())
    data['is_favorite'] = db.execute('SELECT 1 FROM favorites WHERE user_id=? AND item_id=?', (user_id, item['id'])).fetchone() is not None
    data['active'] = bool(data['active'])
    return data


LOAN_SELECT = '''SELECT l.*, i.name AS item_name, i.code AS item_code, i.icon AS item_icon,
    i.color AS item_color, i.organization, i.location, u.name AS borrower_name, u.nim AS borrower_nim,
    u.angkatan AS borrower_angkatan, u.phone AS borrower_phone, u.department AS borrower_department
    FROM loans l JOIN items i ON i.id=l.item_id JOIN users u ON u.id=l.user_id'''


def loan_json(row):
    data = dict(row)
    data['reference'] = f"PP-{row['id']:05d}"
    data['overdue'] = row['status'] == 'borrowed' and row['end_date'] < str(today())
    data['pickup_expired'] = row['status'] == 'cancelled' and row['admin_note'] == EXPIRED
    return data


def require_loan(db, loan_id, user):
    row = db.execute(LOAN_SELECT + ' WHERE l.id=?', (loan_id,)).fetchone()
    if row is None:
        raise HTTPException(404, 'Peminjaman tidak ditemukan.')
    if row['user_id'] != user['id'] and user['role'] != 'admin':
        raise HTTPException(403, 'Peminjaman ini bukan milik Anda.')
    return row


def notify(db, user_id, title, body, loan_id):
    db.execute('INSERT INTO notifications(user_id,title,body,loan_id,created_at) VALUES (?,?,?,?,?)',
               (user_id, title, body, loan_id, now()))


def event(db, loan_id, status, note, actor):
    db.execute('INSERT INTO loan_events(loan_id,status,note,actor_name,created_at) VALUES (?,?,?,?,?)',
               (loan_id, status, note, actor['name'], now()))


def check_dates(start, end, max_days=30):
    if end < start:
        raise HTTPException(422, 'Tanggal kembali harus setelah atau sama dengan tanggal ambil.')
    if (end - start).days + 1 > max_days:
        raise HTTPException(422, f'Durasi peminjaman maksimal {max_days} hari, termasuk hari ambil dan kembali.')
    if start < today():
        raise HTTPException(422, 'Tanggal ambil tidak boleh sebelum hari ini.')
    if start > today() + timedelta(days=90):
        raise HTTPException(422, 'Pengajuan maksimal 90 hari sebelum tanggal ambil.')


@app.get('/api/health', tags=['Status'])
def health():
    return {'status': 'ok', 'app': 'PinjamProdi', 'date': str(today()), 'timezone': 'Asia/Jakarta'}


@app.post('/api/auth/register', status_code=201, tags=['Autentikasi'])
def register(data: Register, db=Depends(get_db)):
    hashed = password_hasher.hash(data.password)
    try:
        with transaction(db):
            cur = db.execute('INSERT INTO users(email,password_hash,created_at) VALUES (?,?,?)',
                             (data.email, hashed, now()))
            user = db.execute('SELECT * FROM users WHERE id=?', (cur.lastrowid,)).fetchone()
            token = create_session(db, user['id'])
            return {'access_token': token, 'token_type': 'bearer', 'user': public_user(user)}
    except sqlite3.IntegrityError:
        raise HTTPException(409, 'Email sudah terdaftar. Silakan masuk.')


@app.post('/api/auth/login', tags=['Autentikasi'])
def login(data: Login, db=Depends(get_db)):
    user = db.execute('SELECT * FROM users WHERE email=?', (data.email,)).fetchone()
    valid_hash = user['password_hash'] if user else DUMMY_HASH
    valid = password_hasher.verify(data.password, valid_hash)
    if user is None or not valid:
        raise HTTPException(401, 'Email atau kata sandi tidak sesuai.')
    return {'access_token': create_session(db, user['id']), 'token_type': 'bearer', 'user': public_user(user)}


DUMMY_HASH = password_hasher.hash('unused-password-for-timing')


@app.post('/api/auth/logout', tags=['Autentikasi'])
def logout(user=Depends(session_user), credentials=Depends(bearer), db=Depends(get_db)):
    db.execute('DELETE FROM sessions WHERE token_hash=?', (token_hash(credentials.credentials),))
    return {'message': 'Berhasil keluar.'}


@app.get('/api/me', tags=['Profil'])
def me(user=Depends(session_user)):
    return public_user(user)


@app.patch('/api/me', tags=['Profil'])
def update_me(data: Profile, user=Depends(session_user), db=Depends(get_db)):
    if user['role'] != 'student':
        raise HTTPException(403, 'Biodata ini khusus mahasiswa.')
    try:
        with transaction(db):
            current = db.execute('SELECT * FROM users WHERE id=?', (user['id'],)).fetchone()
            if current['nim'] and current['nim'] != data.nim and db.execute(
                "SELECT 1 FROM loans WHERE user_id=? AND status IN ('pending','approved','borrowed')", (user['id'],)
            ).fetchone():
                raise HTTPException(409, 'NIM tidak dapat diubah selama ada peminjaman aktif.')
            db.execute('UPDATE users SET name=?,nim=?,angkatan=?,department=? WHERE id=?',
                       (data.name, data.nim, data.angkatan, data.department, user['id']))
            return public_user(db.execute('SELECT * FROM users WHERE id=?', (user['id'],)).fetchone())
    except sqlite3.IntegrityError:
        raise HTTPException(409, 'NIM sudah terdaftar pada akun lain.')


@app.get('/api/categories', tags=['Inventaris'])
def categories(user=Depends(current_user)):
    return list(CATEGORIES)


@app.get('/api/items', tags=['Inventaris'])
def items(q: str = Query('', max_length=100), category: str = '', favorite: bool = False,
          start_date: date | None = None, end_date: date | None = None,
          user=Depends(current_user), db=Depends(get_db)):
    if start_date or end_date:
        if not (start_date and end_date):
            raise HTTPException(422, 'Isi tanggal ambil dan kembali.')
        check_dates(start_date, end_date)
    sql = 'SELECT i.* FROM items i WHERE i.active=1'
    args = []
    if q:
        sql += ' AND (i.name LIKE ? OR i.code LIKE ? OR i.organization LIKE ? OR i.description LIKE ?)'
        args.extend([f'%{q}%'] * 4)
    if category:
        sql += ' AND i.category=?'
        args.append(category)
    if favorite:
        sql += ' AND EXISTS(SELECT 1 FROM favorites f WHERE f.item_id=i.id AND f.user_id=?)'
        args.append(user['id'])
    rows = db.execute(sql + ' ORDER BY i.id', args).fetchall()
    return [item_json(db, r, user['id'], start_date, end_date) for r in rows]


@app.get('/api/items/{item_id}', tags=['Inventaris'])
def item_detail(item_id: int, user=Depends(current_user), db=Depends(get_db)):
    return item_json(db, require_item(db, item_id), user['id'])


@app.get('/api/items/{item_id}/availability', tags=['Inventaris'])
def availability(item_id: int, start_date: date, end_date: date, user=Depends(current_user), db=Depends(get_db)):
    item = require_item(db, item_id)
    check_dates(start_date, end_date, item['max_days'])
    return {'item_id': item_id, 'start_date': str(start_date), 'end_date': str(end_date),
            'available': available(db, item, start_date, end_date), 'total': item['total']}


@app.put('/api/items/{item_id}/favorite', tags=['Favorit'])
def favorite(item_id: int, user=Depends(current_user), db=Depends(get_db)):
    require_item(db, item_id)
    db.execute('INSERT OR IGNORE INTO favorites VALUES (?,?)', (user['id'], item_id))
    return {'is_favorite': True}


@app.delete('/api/items/{item_id}/favorite', tags=['Favorit'])
def unfavorite(item_id: int, user=Depends(current_user), db=Depends(get_db)):
    db.execute('DELETE FROM favorites WHERE user_id=? AND item_id=?', (user['id'], item_id))
    return {'is_favorite': False}


@app.post('/api/items', status_code=201, tags=['Admin'])
def create_item(data: ItemInput, user=Depends(admin_user), db=Depends(get_db)):
    values = data.model_dump()
    try:
        cur = db.execute(f"INSERT INTO items({','.join(values)},created_at) VALUES ({','.join('?' for _ in values)},?)", (*values.values(), now()))
    except sqlite3.IntegrityError:
        raise HTTPException(409, 'Kode barang sudah dipakai.')
    return item_json(db, require_item(db, cur.lastrowid), user['id'])


@app.put('/api/items/{item_id}', tags=['Admin'])
def update_item(item_id: int, data: ItemInput, user=Depends(admin_user), db=Depends(get_db)):
    with transaction(db):
        require_item(db, item_id)
        if data.total - data.maintenance < peak_committed(db, item_id):
            raise HTTPException(409, 'Total barang tidak boleh lebih kecil dari jumlah unit yang sedang dipesan atau dipinjam.')
        values = data.model_dump()
        try:
            db.execute(f"UPDATE items SET {','.join(k+'=?' for k in values)} WHERE id=?", (*values.values(), item_id))
        except sqlite3.IntegrityError:
            raise HTTPException(409, 'Kode barang sudah dipakai.')
    return item_json(db, require_item(db, item_id), user['id'])


@app.delete('/api/items/{item_id}', tags=['Admin'])
def archive_item(item_id: int, user=Depends(admin_user), db=Depends(get_db)):
    with transaction(db):
        require_item(db, item_id)
        if db.execute("SELECT 1 FROM loans WHERE item_id=? AND status IN ('pending','approved','borrowed')", (item_id,)).fetchone():
            raise HTTPException(409, 'Selesaikan atau batalkan seluruh peminjaman aktif sebelum mengarsipkan barang.')
        db.execute('UPDATE items SET active=0 WHERE id=?', (item_id,))
    return {'message': 'Barang diarsipkan. Riwayat peminjaman tetap tersedia.'}


@app.get('/api/loans', tags=['Peminjaman'])
def loans(status: str = '', user=Depends(current_user), db=Depends(get_db)):
    clauses, args = [], []
    if user['role'] != 'admin':
        clauses.append('l.user_id=?')
        args.append(user['id'])
    if status:
        clauses.append('l.status=?')
        args.append(status)
    where = ' WHERE ' + ' AND '.join(clauses) if clauses else ''
    return [loan_json(r) for r in db.execute(LOAN_SELECT + where + ' ORDER BY l.id DESC', args).fetchall()]


@app.post('/api/loans', status_code=201, tags=['Peminjaman'])
def request_loan(data: LoanInput, user=Depends(current_user), db=Depends(get_db)):
    if user['role'] != 'student':
        raise HTTPException(403, 'Gunakan akun mahasiswa untuk mengajukan peminjaman.')
    with transaction(db):
        existing = db.execute(LOAN_SELECT + ' WHERE l.user_id=? AND l.request_key=?', (user['id'], data.request_key)).fetchone()
        if existing:
            if any(existing[key] != value for key, value in [('item_id', data.item_id), ('quantity', data.quantity), ('start_date', str(data.start_date)), ('end_date', str(data.end_date)), ('purpose', data.purpose)]):
                raise HTTPException(409, 'Identitas pengajuan sudah digunakan untuk data berbeda.')
            return loan_json(existing)
        item = require_item(db, data.item_id)
        check_dates(data.start_date, data.end_date, item['max_days'])
        if db.execute("SELECT 1 FROM loans WHERE user_id=? AND status='borrowed' AND end_date<?", (user['id'], str(today()))).fetchone():
            raise HTTPException(409, 'Kembalikan barang yang terlambat sebelum membuat pengajuan baru.')
        active_count = db.execute("SELECT COUNT(*) FROM loans WHERE user_id=? AND status IN ('pending','approved','borrowed')", (user['id'],)).fetchone()[0]
        if active_count >= 3:
            raise HTTPException(409, 'Maksimal tiga pengajuan atau pinjaman aktif per mahasiswa.')
        if data.quantity > available(db, item, data.start_date, data.end_date):
            raise HTTPException(409, 'Jumlah unit tidak tersedia pada tanggal tersebut.')
        cur = db.execute('''INSERT INTO loans(user_id,item_id,quantity,start_date,end_date,purpose,request_key,created_at,updated_at,status)
            VALUES (?,?,?,?,?,?,?,?,?,'approved')''', (user['id'], data.item_id, data.quantity, str(data.start_date), str(data.end_date), data.purpose, data.request_key, now(), now()))
        event(db, cur.lastrowid, 'approved', 'Stok ditahan. Tunjukkan kode dan KTM di loket TU.', user)
        for admin in db.execute("SELECT id FROM users WHERE role='admin'").fetchall():
            notify(db, admin['id'], 'Menunggu konfirmasi TU', f"{user['name']} memesan {item['name']} ({data.quantity} unit).", cur.lastrowid)
        return loan_json(require_loan(db, cur.lastrowid, user))


@app.get('/api/loans/{loan_id}', tags=['Peminjaman'])
def loan_detail(loan_id: int, user=Depends(current_user), db=Depends(get_db)):
    data = loan_json(require_loan(db, loan_id, user))
    data['events'] = [dict(r) for r in db.execute('SELECT * FROM loan_events WHERE loan_id=? ORDER BY id', (loan_id,)).fetchall()]
    return data


@app.post('/api/loans/{loan_id}/cancel', tags=['Peminjaman'])
def cancel_loan(loan_id: int, user=Depends(current_user), db=Depends(get_db)):
    with transaction(db):
        loan = require_loan(db, loan_id, user)
        if loan['status'] not in ('pending', 'approved'):
            raise HTTPException(409, 'Peminjaman ini sudah tidak dapat dibatalkan.')
        db.execute("UPDATE loans SET status='cancelled',updated_at=? WHERE id=?", (now(), loan_id))
        event(db, loan_id, 'cancelled', 'Peminjaman dibatalkan.', user)
        if loan['user_id'] != user['id']:
            notify(db, loan['user_id'], 'Peminjaman dibatalkan', 'Petugas TU membatalkan peminjaman Anda.', loan_id)
        return loan_json(require_loan(db, loan_id, user))


@app.post('/api/loans/{loan_id}/action', tags=['Admin'])
def act_on_loan(loan_id: int, data: LoanAction, user=Depends(admin_user), db=Depends(get_db)):
    transitions = {'approve': ('pending', 'approved'), 'reject': ('pending', 'rejected'),
                   'collect': ('approved', 'borrowed'), 'return': ('borrowed', 'returned')}
    previous, target = transitions[data.action]
    with transaction(db):
        loan = require_loan(db, loan_id, user)
        if loan['status'] != previous and not (data.action == 'reject' and loan['status'] == 'approved'):
            raise HTTPException(409, 'Status peminjaman sudah berubah. Muat ulang data terlebih dahulu.')
        item = require_item(db, loan['item_id'], include_inactive=True)
        if data.action == 'approve':
            if loan['start_date'] < str(today()):
                raise HTTPException(409, 'Tanggal ambil sudah lewat. Tolak pengajuan dan minta mahasiswa mengajukan tanggal baru.')
            if loan['quantity'] > available(db, item, date.fromisoformat(loan['start_date']), date.fromisoformat(loan['end_date']), loan_id):
                raise HTTPException(409, 'Stok sudah dipesan peminjam lain pada tanggal tersebut.')
        if data.action == 'collect':
            if not loan['start_date'] <= str(today()) <= loan['end_date']:
                raise HTTPException(409, 'Barang hanya dapat diambil dalam rentang tanggal peminjaman.')
            if loan['quantity'] > available(db, item, today(), date.fromisoformat(loan['end_date']), loan_id):
                raise HTTPException(409, 'Ada barang yang belum kembali. Unit belum tersedia untuk diambil.')
        if data.action == 'reject' and len(data.note) < 5:
            raise HTTPException(422, 'Berikan alasan penolakan minimal lima karakter.')
        if data.action == 'return' and not data.condition:
            raise HTTPException(422, 'Catat kondisi barang saat dikembalikan.')
        if data.action == 'return' and data.condition == 'Perlu pemeriksaan':
            db.execute('UPDATE items SET maintenance=maintenance+? WHERE id=?', (loan['quantity'], item['id']))
        messages = {'approved': 'Tunjukkan kode dan KTM di loket TU.', 'rejected': 'Pengajuan ditolak.',
                    'borrowed': 'Petugas TU telah menyerahkan barang.', 'returned': 'Pengembalian tercatat. Terima kasih sudah menjaga barang.'}
        note = data.note or messages[target]
        db.execute('UPDATE loans SET status=?,admin_note=?,return_condition=?,updated_at=? WHERE id=?',
                   (target, note, data.condition, now(), loan_id))
        event(db, loan_id, target, note + (f' Kondisi: {data.condition}.' if data.condition else ''), user)
        notify(db, loan['user_id'], messages[target], note, loan_id)
        return loan_json(require_loan(db, loan_id, user))


@app.get('/api/notifications', tags=['Notifikasi'])
def notifications(user=Depends(current_user), db=Depends(get_db)):
    return [dict(r) for r in db.execute('SELECT * FROM notifications WHERE user_id=? ORDER BY id DESC LIMIT 100', (user['id'],)).fetchall()]


@app.post('/api/notifications/read', tags=['Notifikasi'])
def read_notifications(user=Depends(current_user), db=Depends(get_db)):
    db.execute('UPDATE notifications SET is_read=1 WHERE user_id=?', (user['id'],))
    return {'message': 'Notifikasi ditandai sudah dibaca.'}


@app.get('/api/dashboard', tags=['Ringkasan'])
def dashboard(user=Depends(current_user), db=Depends(get_db)):
    rows = loans(user=user, db=db)
    return {'item_types': db.execute('SELECT COUNT(*) FROM items WHERE active=1').fetchone()[0],
            'total_units': db.execute('SELECT COALESCE(SUM(total),0) FROM items WHERE active=1').fetchone()[0],
            'pending': sum(r['status'] in ('pending', 'approved') for r in rows),
            'active': sum(r['status'] == 'borrowed' for r in rows),
            'completed': sum(r['status'] == 'returned' for r in rows),
            'overdue': sum(r['overdue'] for r in rows)}


install_web_frontend(app)
