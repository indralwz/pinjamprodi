PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY, name TEXT NOT NULL DEFAULT '', email TEXT NOT NULL UNIQUE,
    nim TEXT UNIQUE, angkatan INTEGER CHECK(angkatan BETWEEN 1900 AND 9999),
    department TEXT NOT NULL DEFAULT '', phone TEXT NOT NULL DEFAULT '',
    password_hash TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'student'
        CHECK(role IN ('student','admin')), created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS sessions (
    token_hash TEXT PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id),
    expires_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS items (
    id INTEGER PRIMARY KEY, name TEXT NOT NULL, code TEXT NOT NULL UNIQUE,
    category TEXT NOT NULL, organization TEXT NOT NULL, description TEXT NOT NULL,
    location TEXT NOT NULL, total INTEGER NOT NULL CHECK(total BETWEEN 1 AND 500),
    max_days INTEGER NOT NULL CHECK(max_days BETWEEN 1 AND 30),
    icon TEXT NOT NULL, color TEXT NOT NULL, maintenance INTEGER NOT NULL DEFAULT 0 CHECK(maintenance>=0),
    active INTEGER NOT NULL DEFAULT 1,
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS loans (
    id INTEGER PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id),
    item_id INTEGER NOT NULL REFERENCES items(id), quantity INTEGER NOT NULL CHECK(quantity>0),
    start_date TEXT NOT NULL, end_date TEXT NOT NULL, purpose TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending'
        CHECK(status IN ('pending','approved','borrowed','returned','rejected','cancelled')),
    admin_note TEXT NOT NULL DEFAULT '', return_condition TEXT NOT NULL DEFAULT '',
    request_key TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL,
    UNIQUE(user_id, request_key)
);

CREATE INDEX IF NOT EXISTS idx_loans_item_dates ON loans(item_id,status,start_date,end_date);

CREATE INDEX IF NOT EXISTS idx_loans_user ON loans(user_id);

CREATE TABLE IF NOT EXISTS loan_events (
    id INTEGER PRIMARY KEY, loan_id INTEGER NOT NULL REFERENCES loans(id),
    status TEXT NOT NULL, note TEXT NOT NULL, actor_name TEXT NOT NULL, created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS favorites (
    user_id INTEGER REFERENCES users(id), item_id INTEGER REFERENCES items(id),
    PRIMARY KEY(user_id,item_id)
);

CREATE TABLE IF NOT EXISTS notifications (
    id INTEGER PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id),
    title TEXT NOT NULL, body TEXT NOT NULL, loan_id INTEGER REFERENCES loans(id),
    is_read INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL
);

COMMIT;
