"""One-time migration: preserve identities, sessions, history and custom inventory."""
import hashlib

from .database import now, transaction
from .seed import ITEMS

# Fingerprints of the ten untouched v1 fixtures, excluding id and created_at.
ORIGINAL = {
    'PRJ-001': 'f8bd8cd6013bda7926877135e1f92309ea5923e78298759605e94515c4e13d99',
    'AUD-001': '43cfe61ca06d3ba51efb457611f9f67f085550229c930161d2070bee3b9edcf8',
    'CAM-001': '753bb203a299a86c2b67f69b021dfebf720c05288c0fa2fc819fda52d8869e99',
    'DOC-001': '6834b2a64e8e16cf6ea29ec138651c0eb5ad107ef597acc643f3a37561f3656c',
    'AUD-002': '63f9c45035c8b1aa16795666d999872640e5a61ec7ef2c69fb15e9d6c0927a42',
    'ELK-001': 'eb0e036cbcbcbe8783448d86235829e5510e325eb09e2db2b0238b1bcb632613',
    'OUT-001': 'ddd064fd5d6cf5b635545ebc4edf0abaa481e8077720a9ff933b201f911f02a9',
    'EVT-001': '261ab540167a4d0aa5deefa80736f1146f52e8ef39d0ec31a50d422b954b76db',
    'LPT-001': 'e4cd40fa771566af7f3619dda0a80add88cd840618b12bb829793a3282459737',
    'PRJ-002': '791961fa46cfff7762d3f4e68b4c7867ab7ff640ffdc9399abaaf2763c08d374',
}


def upgrade(db, schema):
    # SQLite requires rebuilding the table to make users.nim nullable.
    db.execute('PRAGMA foreign_keys=OFF')
    try:
        with transaction(db):
            if 'angkatan' in {row['name'] for row in db.execute('PRAGMA table_info(users)')}:
                return
            start = schema.index('CREATE TABLE IF NOT EXISTS users')
            db.execute(schema[start:schema.index(';', start)].replace('users (', 'users_v2 ('))
            fields = 'id,name,email,nim,department,phone,password_hash,role,created_at'
            db.execute(f'INSERT INTO users_v2({fields}) SELECT {fields} FROM users')
            db.execute('DROP TABLE users')
            db.execute('ALTER TABLE users_v2 RENAME TO users')
            upgrade_examples(db)
            if db.execute('PRAGMA foreign_key_check').fetchone():
                raise RuntimeError('Relasi basis data lama bermasalah. Migrasi dibatalkan.')
    finally:
        db.execute('PRAGMA foreign_keys=ON')


def upgrade_examples(db):
    fields = 'name,code,category,organization,description,location,total,max_days,icon,color'
    catalog = {item[1]: item for item in ITEMS}
    matched = False
    for row in db.execute(f'SELECT {fields},id FROM items WHERE active=1 AND maintenance=0').fetchall():
        code = row['code']
        fingerprint = hashlib.sha256(repr(tuple(row)[:-1]).encode()).hexdigest()
        if ORIGINAL.get(code) != fingerprint:
            continue
        matched = True
        if code in catalog:
            # Preserve quantities, durations and all foreign keys to the original item.
            db.execute('UPDATE items SET name=?,category=?,organization=?,description=?,location=?,color=? WHERE id=?',
                       (*(catalog[code][i] for i in (0, 2, 3, 4, 5, 9)), row['id']))
        elif not db.execute("SELECT 1 FROM loans WHERE item_id=? AND status IN ('pending','approved','borrowed')",
                            (row['id'],)).fetchone():
            db.execute('UPDATE items SET active=0 WHERE id=?', (row['id'],))
    if matched:
        for code, item in catalog.items():
            if code not in ORIGINAL:
                db.execute(f'INSERT INTO items({fields},created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?) ON CONFLICT(code) DO NOTHING',
                           (*item, now()))
