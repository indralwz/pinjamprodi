import os
import sqlite3
from contextlib import closing, contextmanager
from datetime import datetime, timedelta, timezone
from pathlib import Path

TIMEZONE = timezone(timedelta(hours=7), name='Asia/Jakarta')
DB_DIR = Path(__file__).resolve().parents[2] / 'db'
SCHEMA = DB_DIR / 'pinjamprodi.sql'
DATA_DIR = Path(os.getenv('PINJAMPRODI_DATA_DIR', DB_DIR / 'data'))


def now():
    return datetime.now(TIMEZONE).isoformat(timespec='seconds')


def today():
    return datetime.now(TIMEZONE).date()


def connect():
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(DATA_DIR / 'pinjamprodi.db', timeout=20, isolation_level=None, check_same_thread=False)
    db.row_factory = sqlite3.Row
    db.execute('PRAGMA foreign_keys=ON')
    db.execute('PRAGMA journal_mode=WAL')
    return db


def get_db():
    db = connect()
    try:
        expire_pickups(db)
        yield db
    finally:
        db.close()


@contextmanager
def transaction(db):
    db.execute('BEGIN IMMEDIATE')
    try:
        yield
        db.commit()
    except Exception:
        db.rollback()
        raise


EXPIRED = 'Batas pengambilan di TU terlewat.'


def expire_pickups(db):
    # Do not write on normal reads. Check again under the write lock at day rollover.
    sql = "SELECT id,user_id FROM loans WHERE status IN ('approved','pending') AND end_date<?"
    day = str(today())
    if not db.execute(sql, (day,)).fetchone():
        return
    with transaction(db):
        for loan in db.execute(sql, (day,)).fetchall():
            db.execute("UPDATE loans SET status='cancelled',admin_note=?,updated_at=? WHERE id=?",
                       (EXPIRED, now(), loan['id']))
            db.execute("INSERT INTO loan_events(loan_id,status,note,actor_name,created_at) VALUES (?,'cancelled',?,'PinjamProdi',?)",
                       (loan['id'], EXPIRED, now()))
            db.execute('INSERT INTO notifications(user_id,title,body,loan_id,created_at) VALUES (?,?,?,?,?)',
                       (loan['user_id'], 'Reservasi berakhir', EXPIRED, loan['id'], now()))


def initialize():
    schema = SCHEMA.read_text(encoding='utf-8')
    with closing(connect()) as db:
        db.executescript(schema)
        if 'angkatan' not in {row['name'] for row in db.execute('PRAGMA table_info(users)')}:
            from .migrate_v2 import upgrade
            upgrade(db, schema)
