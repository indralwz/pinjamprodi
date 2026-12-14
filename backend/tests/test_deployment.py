import secrets

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app import database
from app.main import app
from app.web import install_web_frontend


@pytest.fixture
def hosted(monkeypatch, tmp_path):
    monkeypatch.setattr(database, 'DATA_DIR', tmp_path)
    monkeypatch.setenv('PINJAMPRODI_DEMO', '0')
    monkeypatch.setenv('PINJAMPRODI_SEED_CATALOG', '1')
    monkeypatch.setenv('PINJAMPRODI_ADMIN_EMAIL', 'admin@pinjamprodi.app')
    password = secrets.token_urlsafe(24)
    monkeypatch.setenv('PINJAMPRODI_ADMIN_PASSWORD', password)
    return {'email': 'admin@pinjamprodi.app', 'password': password}


def test_admin_only_and_catalog(hosted):
    with TestClient(app) as client:
        assert client.post('/api/auth/login', json={**hosted, 'password': 'Admin123!'}).status_code == 401
        result = client.post('/api/auth/login', json=hosted)
        assert result.status_code == 200
        assert result.headers['cache-control'] == 'no-store'
        token = result.json()['access_token']
        items = client.get('/api/items', headers={'Authorization': 'Bearer ' + token}).json()
        assert len(items) == 12
        with database.connect() as db:
            assert [x[0] for x in db.execute('SELECT role FROM users')] == ['admin']


def test_restart_keeps_existing_admin_and_catalog(hosted, monkeypatch):
    with TestClient(app), database.connect() as db:
        db.execute("UPDATE items SET name='Revisi' WHERE id=1")
    monkeypatch.delenv('PINJAMPRODI_ADMIN_PASSWORD')
    with TestClient(app) as client, database.connect() as db:
        assert client.post('/api/auth/login', json=hosted).status_code == 200
        assert db.execute('SELECT name FROM items WHERE id=1').fetchone()[0] == 'Revisi'


def test_empty_install_needs_secret(hosted, monkeypatch):
    monkeypatch.delenv('PINJAMPRODI_ADMIN_PASSWORD')
    with pytest.raises(RuntimeError, match='PINJAMPRODI_ADMIN_PASSWORD'), TestClient(app):
        pass


def test_frontend_routes_do_not_mask_api_errors(tmp_path, monkeypatch):
    (tmp_path / 'index.html').write_text('Flutter')
    (tmp_path / 'main.dart.js').write_text('ok')
    monkeypatch.setenv('PINJAMPRODI_STATIC_DIR', str(tmp_path))
    site = FastAPI()
    install_web_frontend(site)
    with TestClient(site) as client:
        assert client.get('/').text == 'Flutter'
        assert client.get('/items/2').text == 'Flutter'
        assert client.get('/main.dart.js').headers['cache-control'] == 'no-cache'
        for path in ['/api', '/api/missing', '/missing.js']:
            assert client.get(path).status_code == 404


def test_rejects_missing_web_build(tmp_path, monkeypatch):
    monkeypatch.setenv('PINJAMPRODI_STATIC_DIR', str(tmp_path))
    with pytest.raises(RuntimeError, match='index.html'):
        install_web_frontend(FastAPI())
