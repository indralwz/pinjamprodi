"""Reproduce the three-day availability experiment using a disposable SQLite DB."""
import csv
import sqlite3
from datetime import timedelta
from itertools import combinations_with_replacement, product
from pathlib import Path

from app.database import today
from app.main import available

ROOT = Path(__file__).resolve().parent
INTERVALS = tuple(combinations_with_replacement(range(3), 2))


def overlaps(left, right):
    return left[0] <= right[1] and right[0] <= left[1]


def feasible(bookings):
    """Try every assignment of the bookings to two named units."""
    for assignment in product(('A', 'B'), repeat=len(bookings)):
        if all(assignment[i] != assignment[j] or not overlaps(bookings[i], bookings[j])
               for i in range(len(bookings)) for j in range(i)):
            return True
    return False


def simulate(db):
    db.row_factory = sqlite3.Row
    db.executescript((ROOT / 'app' / 'pinjamprodi.sql').read_text(encoding='utf-8'))
    db.execute("""INSERT INTO users(id,name,email,nim,department,password_hash,created_at)
        VALUES (1,'Simulasi','simulasi@example.invalid','00000000002','Uji','-','-')""")
    db.execute("""INSERT INTO items(id,name,code,category,organization,description,location,
        total,max_days,icon,color,created_at)
        VALUES (1,'Kamera','CAM-UJI','Dokumentasi','Uji','Simulasi','Lab',2,3,'camera','blue','-')""")
    item = db.execute('SELECT * FROM items').fetchone()
    first = today()
    days = [first + timedelta(days=i) for i in range(3)]
    for count in range(3):
        for booked in combinations_with_replacement(INTERVALS, count):
            db.execute('DELETE FROM loans')
            for k, (start, end) in enumerate(booked):
                db.execute("""INSERT INTO loans(user_id,item_id,quantity,start_date,end_date,
                    purpose,status,request_key,created_at,updated_at)
                    VALUES (1,1,1,?,?,'Simulasi','approved',?,'-','-')""",
                    (str(days[start]), str(days[end]), str(k)))
            for query in INTERVALS:
                expected = max(n for n in range(3) if feasible(booked + (query,) * n))
                naive = 2 - sum(overlaps(b, query) for b in booked)
                actual = available(db, item, days[query[0]], days[query[1]])
                yield (count, ';'.join(f'{s+1}-{e+1}' for s,e in booked),
                       query[0]+1, query[1]+1, expected, naive, actual)


if __name__ == '__main__':
    with sqlite3.connect(':memory:') as db:
        results = list(simulate(db))
    filename = ROOT.parent / 'docs' / 'hasil_simulasi.csv'
    with filename.open('w', newline='', encoding='utf-8') as output:
        writer = csv.writer(output, lineterminator='\n')
        writer.writerow(['jumlah_reservasi','jadwal','hari_awal','hari_akhir','acuan',
                         'penjumlahan_langsung','pinjamprodi'])
        writer.writerows(results)
    for count in range(3):
        group = [r for r in results if r[0] == count]
        print(f'{count} reservasi: {len(group)} kasus; '
              f'acuan cocok dengan PinjamProdi: {sum(r[4] == r[6] for r in group)}; '
              f'acuan cocok dengan penjumlahan langsung: {sum(r[4] == r[5] for r in group)}')
    assert len(results) == 168 and all(r[4] == r[6] for r in results)
