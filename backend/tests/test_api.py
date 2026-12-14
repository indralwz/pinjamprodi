import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import timedelta

import pytest
from fastapi.testclient import TestClient

from app import database
from app.database import connect, today
from app.main import app


@pytest.fixture
def client(tmp_path, monkeypatch):
    monkeypatch.setattr(database, 'DATA_DIR', tmp_path)
    monkeypatch.setenv('PINJAMPRODI_DEMO', '1')
    with TestClient(app) as c:
        yield c


def login(c, admin=False):
    r = c.post('/api/auth/login', json={'email': 'admin@pinjamprodi.app' if admin else 'mahasiswa@pinjamprodi.app',
                                      'password': 'Admin123!' if admin else 'PinjamProdi123!'})
    assert r.status_code == 200, r.text
    return {'Authorization': 'Bearer ' + r.json()['access_token']}


def credentials(suffix):
    return {'email': f'siswa{suffix}@kampus.ac.id', 'password': 'Password123!'}


def profile(suffix):
    return {'name': 'Mahasiswa Kedua', 'nim': '040500000' + suffix,
            'angkatan': 2024, 'department': 'Sistem Informasi'}


def register(c, suffix='1', complete=True):
    r = c.post('/api/auth/register', json=credentials(suffix))
    assert r.status_code == 201, r.text
    h = {'Authorization': 'Bearer ' + r.json()['access_token']}
    if complete:
        assert c.patch('/api/me', json=profile(suffix), headers=h).status_code == 200
    return h


def payload(item=3, qty=1, start=None, end=None):
    start = start or today()
    end = end or start
    return {'item_id': item, 'quantity': qty, 'start_date': str(start), 'end_date': str(end),
            'purpose': 'Dokumentasi kegiatan mahasiswa di kampus.', 'request_key': uuid.uuid4().hex}


def request(c, h, **kwargs):
    r = c.post('/api/loans', headers=h, json=payload(**kwargs))
    assert r.status_code == 201, r.text
    return r.json()['id']


def action(c, h, loan_id, name, **kwargs):
    return c.post(f'/api/loans/{loan_id}/action', headers=h, json={'action': name, **kwargs})


def test_authentication_and_role_guards(client):
    assert client.get('/api/items').status_code == 401
    assert client.post('/api/auth/login', json={'email': 'nobody@kampus.ac.id', 'password': 'wrong'}).status_code == 401
    h = login(client)
    assert client.get('/api/me', headers=h).json()['role'] == 'student'
    assert client.post('/api/items', headers=h, json={}).status_code == 403
    assert client.get('/api/items', headers=login(client, True)).status_code == 200


def test_register_validation_unique_and_no_role_escalation(client):
    h = register(client)
    me = client.get('/api/me', headers=h).json()
    assert me['role'] == 'student' and 'password_hash' not in me
    assert client.post('/api/auth/register', json={'email': 'bad-email', 'password': 'short'}).status_code == 422
    assert client.post('/api/auth/register', json=credentials('1')).status_code == 409
    assert client.post('/api/auth/register', json={**credentials('2'), 'role': 'admin'}).status_code == 422
    new = register(client, '2', complete=False)
    assert client.patch('/api/me', headers=new, json=profile('1')).status_code == 409
    assert client.patch('/api/me', headers=new, json={**profile('2'), 'role': 'admin'}).status_code == 422


def test_gate_survives_interrupted_signup_and_next_login(client):
    h = register(client, complete=False)
    register(client, '2', complete=False)
    assert client.get('/api/me', headers=h).json()['profile_complete'] is False
    assert client.get('/api/items', headers=h).status_code == 403
    assert client.post('/api/loans', headers=h, json=payload()).status_code == 403
    assert client.post('/api/auth/logout', headers=h).status_code == 200
    session = client.post('/api/auth/login', json=credentials('1')).json()
    assert not session['user']['profile_complete']
    h = {'Authorization': 'Bearer ' + session['access_token']}
    for invalid in [{'name': '  '}, {'angkatan': today().year + 1}, {'nim': 'A123456789'}, {'department': ''}]:
        assert client.patch('/api/me', headers=h, json={**profile('1'), **invalid}).status_code == 422
    assert client.patch('/api/me', headers=h, json=profile('1')).json()['profile_complete']
    assert client.post('/api/auth/logout', headers=h).status_code == 200
    database.initialize()
    session = client.post('/api/auth/login', json=credentials('1')).json()
    assert session['user']['profile_complete']
    assert profile('1').items() <= session['user'].items()
    h = {'Authorization': 'Bearer ' + session['access_token']}
    assert client.get('/api/items', headers=h).status_code == 200


def test_logout_revokes_token_and_sessions_expire(client):
    h = login(client)
    assert client.post('/api/auth/logout', headers=h).status_code == 200
    assert client.get('/api/me', headers=h).status_code == 401
    h = login(client)
    with connect() as db:
        db.execute("UPDATE sessions SET expires_at='2000-01-01T00:00:00+07:00'")
    assert client.get('/api/me', headers=h).status_code == 401


def test_complete_loan_lifecycle_and_inventory(client):
    student, admin = register(client), login(client, True)
    before = client.get('/api/items/3', headers=student).json()['available']
    ticket = client.post('/api/loans', headers=student, json={'item_id': 3, 'request_key': uuid.uuid4().hex}).json()
    loan_id = ticket['id']
    assert ticket['status'] == 'approved' and ticket['reference'].startswith('PP-')
    assert ticket['start_date'] == ticket['end_date'] == str(today()) and ticket['quantity'] == 1
    assert action(client, student, loan_id, 'collect').status_code == 403
    assert client.get('/api/items/3', headers=student).json()['available'] == before - 1
    assert action(client, admin, loan_id, 'collect').status_code == 200
    assert action(client, admin, loan_id, 'return').status_code == 422
    assert action(client, admin, loan_id, 'return', condition='Baik').status_code == 200
    assert client.get('/api/items/3', headers=student).json()['available'] == before
    assert action(client, admin, loan_id, 'return', condition='Baik').status_code == 409
    assert len(client.get(f'/api/loans/{loan_id}', headers=student).json()['events']) == 3


def test_atomic_last_units(client):
    a, b = register(client, '1'), register(client, '2')
    with ThreadPoolExecutor(max_workers=2) as pool:
        results = list(pool.map(lambda h: client.post('/api/loans', headers=h, json=payload(qty=2)).status_code, [a, b]))
    assert sorted(results) == [201, 409]
    assert client.get('/api/items/3', headers=a).json()['available'] == 0


def test_disjoint_reservations_do_not_double_count(client):
    h, admin = register(client), login(client, True)
    for offset in [1, 3]:
        loan_id = request(client, h, qty=1, start=today() + timedelta(days=offset))
    r = client.get('/api/items/3/availability', headers=h, params={'start_date': str(today() + timedelta(days=1)), 'end_date': str(today() + timedelta(days=3))})
    assert r.status_code == 200 and r.json()['available'] == 1
    r = client.get('/api/items/3/availability', headers=h, params={'start_date': str(today() + timedelta(days=2)), 'end_date': str(today() + timedelta(days=2))})
    assert r.json()['available'] == 2


def test_dates_quantity_and_duration_validation(client):
    h = register(client)
    for data in [payload(qty=0), payload(qty=3), payload(start=today() - timedelta(days=1)),
                 payload(end=today() + timedelta(days=3)), payload(start=today() + timedelta(days=91)),
                 payload(start=today() + timedelta(days=2), end=today())]:
        assert client.post('/api/loans', headers=h, json=data).status_code in (409, 422)
    assert client.get('/api/items/3/availability', headers=h, params={'start_date': str(today()), 'end_date': str(today() + timedelta(days=10000))}).status_code == 422


def test_private_loans_and_notifications(client):
    a, b = register(client, '1'), register(client, '2')
    loan_id = request(client, a)
    assert client.get(f'/api/loans/{loan_id}', headers=b).status_code == 403
    assert client.post(f'/api/loans/{loan_id}/cancel', headers=b).status_code == 403
    assert client.get('/api/loans', headers=b).json() == []
    assert client.get('/api/notifications', headers=b).json() == []


def test_cancellation_releases_stock_and_rejection_needs_reason(client):
    h, admin = register(client), login(client, True)
    loan_id = request(client, h)
    assert action(client, admin, loan_id, 'reject').status_code == 422
    assert client.post(f'/api/loans/{loan_id}/cancel', headers=h).status_code == 200
    assert client.get('/api/items/3', headers=h).json()['available'] == 2
    loan_id = request(client, h)
    assert action(client, admin, loan_id, 'reject', note='Kegiatan belum disetujui.').status_code == 200
    notices = client.get('/api/notifications', headers=h).json()
    assert notices and any(n['loan_id'] == loan_id for n in notices)
    client.post('/api/notifications/read', headers=h)
    assert all(n['is_read'] == 1 for n in client.get('/api/notifications', headers=h).json())


def test_idempotent_submission_and_active_limit(client):
    h = register(client)
    data = payload()
    r1 = client.post('/api/loans', headers=h, json=data)
    r2 = client.post('/api/loans', headers=h, json=data)
    assert r1.json()['id'] == r2.json()['id']
    data['quantity'] = 2
    assert client.post('/api/loans', headers=h, json=data).status_code == 409
    request(client, h, item=6); request(client, h, item=8)
    assert client.post('/api/loans', headers=h, json=payload(item=10)).status_code == 409


def test_favorites_profile_and_search(client):
    h = register(client)
    client.put('/api/items/3/favorite', headers=h)
    assert len(client.get('/api/items', headers=h, params={'favorite': 'true'}).json()) == 1
    client.delete('/api/items/3/favorite', headers=h)
    assert client.get('/api/items', headers=h, params={'favorite': 'true'}).json() == []
    assert len(client.get('/api/items', headers=h, params={'q': 'Kamera', 'category': 'Dokumentasi'}).json()) == 2
    data = {**profile('1'), 'name': 'Nama Baru', 'department': 'Informatika'}
    assert client.patch('/api/me', headers=h, json=data).json()['name'] == data['name']
    data['nim'] = '12abc'
    assert client.patch('/api/me', headers=h, json=data).status_code == 422


def test_admin_inventory_crud_and_stock_floor(client):
    h, admin = register(client), login(client, True)
    item = client.get('/api/items/3', headers=admin).json()
    data = {k: item[k] for k in ['name', 'code', 'category', 'organization', 'description', 'location', 'total', 'max_days', 'icon', 'color']}
    loan_id = request(client, h, qty=2)
    data['total'] = 1
    assert client.put('/api/items/3', headers=admin, json=data).status_code == 409
    assert client.delete('/api/items/3', headers=admin).status_code == 409
    data['code'] = 'NEW-001'; data['total'] = 3
    r = client.post('/api/items', headers=admin, json=data)
    assert r.status_code == 201
    new_id = r.json()['id']
    assert client.post('/api/items', headers=admin, json=data).status_code == 409
    data['name'] = 'Kamera Baru'
    assert client.put(f'/api/items/{new_id}', headers=admin, json=data).json()['name'] == 'Kamera Baru'
    assert client.delete(f'/api/items/{new_id}', headers=admin).status_code == 200
    assert client.get(f'/api/items/{new_id}', headers=h).status_code == 404
    assert client.get(f'/api/loans/{loan_id}', headers=h).status_code == 200


def test_overdue_blocks_new_requests_and_future_capacity(client):
    h, admin = register(client), login(client, True)
    loan_id = request(client, h)
    action(client, admin, loan_id, 'collect')
    with connect() as db:
        db.execute('UPDATE loans SET start_date=?,end_date=? WHERE id=?', (str(today() - timedelta(days=2)), str(today() - timedelta(days=1)), loan_id))
    assert client.get(f'/api/loans/{loan_id}', headers=h).json()['overdue'] is True
    assert client.post('/api/loans', headers=h, json=payload(item=6)).status_code == 409
    r = client.get('/api/items/3/availability', headers=h, params={'start_date': str(today() + timedelta(days=1)), 'end_date': str(today() + timedelta(days=1))})
    assert r.json()['available'] == 1


def test_early_pickup_and_expired_approval_are_blocked(client):
    h, admin = register(client), login(client, True)
    loan_id = request(client, h, start=today() + timedelta(days=1))
    assert action(client, admin, loan_id, 'collect').status_code == 409
    with connect() as db:
        db.execute('UPDATE loans SET start_date=?,end_date=? WHERE id=?', (str(today() - timedelta(days=2)), str(today() - timedelta(days=1)), loan_id))
    assert client.get(f'/api/loans/{loan_id}', headers=h).json()['pickup_expired'] is True
    assert action(client, admin, loan_id, 'collect').status_code == 409
    assert client.get(f'/api/loans/{loan_id}', headers=h).json()['status'] == 'cancelled'
    assert client.get('/api/items/3', headers=h).json()['available'] == 2


def test_return_for_inspection_holds_stock_until_repaired(client):
    h, admin = register(client), login(client, True)
    loan_id = request(client, h)
    action(client, admin, loan_id, 'collect')
    assert action(client, admin, loan_id, 'return', condition='Perlu pemeriksaan', note='Periksa dudukan lensa.').status_code == 200
    item = client.get('/api/items/3', headers=admin).json()
    assert item['available'] == 1 and item['maintenance'] == 1
    data = {k: item[k] for k in ['name', 'code', 'category', 'organization', 'description', 'location', 'total', 'max_days', 'icon', 'color', 'maintenance']}
    data['maintenance'] = 0
    assert client.put('/api/items/3', headers=admin, json=data).json()['available'] == 2


def test_data_persists_between_connections(client):
    h = register(client)
    loan_id = request(client, h)
    with connect() as db:
        assert db.execute('SELECT status FROM loans WHERE id=?', (loan_id,)).fetchone()['status'] == 'approved'
        account = db.execute("SELECT * FROM users WHERE email='siswa1@kampus.ac.id'").fetchone()
        assert account['password_hash'].startswith('$argon2')
        assert 'Password123!' not in account['password_hash']


def test_upgrade_v1_preserves_accounts_history_and_custom_edits(tmp_path, monkeypatch):
    from app.security import create_session
    monkeypatch.setattr(database, 'DATA_DIR', tmp_path)
    with connect() as db:
        db.execute("""CREATE TABLE users (
            id INTEGER PRIMARY KEY, name TEXT NOT NULL, email TEXT NOT NULL UNIQUE,
            nim TEXT NOT NULL UNIQUE, department TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '',
            password_hash TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'student', created_at TEXT NOT NULL)""")
        db.execute("INSERT INTO users VALUES(7,'Nadia','nadia@example.invalid','02405123456','SI','','hash','student','-')")
        db.executescript(database.Path(database.__file__).with_name('pinjamprodi.sql').read_text())
        token = create_session(db, 7)
        db.execute("""INSERT INTO items VALUES(11,'Proyektor Epson','PRJ-001','Perangkat','Himpunan Sistem Informasi',
            'Proyektor untuk presentasi, rapat, dan kelas. Termasuk kabel daya, HDMI, remote, dan tas. Periksa kelengkapan saat mengambil barang.',
            'Sekretariat Himpunan · Gedung A',4,5,'projector','blue',0,1,'-')""")
        db.execute("""INSERT INTO items VALUES(12,'Edit TU','AUD-001','Audio','Prodi','Catatan','Loket TU',3,3,'speaker','mint',0,1,'-')""")
        db.execute("INSERT INTO favorites VALUES(7,11)")
        db.execute("""INSERT INTO loans(id,user_id,item_id,quantity,start_date,end_date,purpose,status,request_key,created_at,updated_at)
                   VALUES(42,7,11,1,'2024-01-01','2024-01-02','Kelas','returned','contoh-v1','-','-')""")
    with TestClient(app) as c:
        h = {'Authorization': 'Bearer ' + token}
        account = c.get('/api/me', headers=h).json()
        assert not account['profile_complete'] and account['nim'] == '02405123456'
        assert c.patch('/api/me', headers=h, json={**profile('1'), 'nim': account['nim']}).status_code == 200
        assert c.get('/api/loans/42', headers=h).json()['item_id'] == 11
        item = c.get('/api/items/11', headers=h).json()
        assert item['is_favorite'] and item['location'] == 'Loket TU Prodi'
        assert c.get('/api/items/12', headers=h).json()['name'] == 'Edit TU'
        register(c, '3', complete=False)
    database.initialize()
    with connect() as db:
        assert not db.execute('PRAGMA foreign_key_check').fetchall()
        assert db.execute('SELECT COUNT(*) FROM items').fetchone()[0] == 6
