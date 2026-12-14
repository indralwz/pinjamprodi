import hashlib
import secrets
from datetime import datetime, timedelta

from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pwdlib import PasswordHash

from .database import TIMEZONE, get_db, now

password_hasher = PasswordHash.recommended()
bearer = HTTPBearer(auto_error=False)


def token_hash(token):
    return hashlib.sha256(token.encode()).hexdigest()


def create_session(db, user_id):
    token = secrets.token_urlsafe(48)
    expires = (datetime.now(TIMEZONE) + timedelta(days=7)).isoformat(timespec='seconds')
    db.execute('DELETE FROM sessions WHERE expires_at<?', (now(),))
    db.execute('INSERT INTO sessions VALUES (?,?,?)', (token_hash(token), user_id, expires))
    return token


def profile_complete(user):
    return user['role'] == 'admin' or all(user[k] for k in ('name', 'nim', 'department', 'angkatan'))


def public_user(user):
    data = {key: user[key] for key in ('id', 'name', 'email', 'nim', 'department', 'phone', 'role', 'angkatan')}
    data['profile_complete'] = profile_complete(user)
    return data


def session_user(credentials: HTTPAuthorizationCredentials | None = Depends(bearer), db=Depends(get_db)):
    if credentials is None:
        raise HTTPException(401, 'Silakan masuk terlebih dahulu.', headers={'WWW-Authenticate': 'Bearer'})
    user = db.execute('''SELECT u.* FROM users u JOIN sessions s ON s.user_id=u.id
        WHERE s.token_hash=? AND s.expires_at>?''', (token_hash(credentials.credentials), now())).fetchone()
    if user is None:
        raise HTTPException(401, 'Sesi berakhir. Silakan masuk kembali.', headers={'WWW-Authenticate': 'Bearer'})
    return user


def current_user(user=Depends(session_user)):
    if not profile_complete(user):
        raise HTTPException(403, 'Lengkapi biodata sebelum membuka inventaris prodi.')
    return user


def admin_user(user=Depends(current_user)):
    if user['role'] != 'admin':
        raise HTTPException(403, 'Hanya admin yang dapat melakukan tindakan ini.')
    return user
