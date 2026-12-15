"""Run the included web client with the local FastAPI server."""
import os
import socket
import subprocess
import sys
import time
import urllib.request
import venv
import webbrowser
from pathlib import Path

ROOT = Path(__file__).resolve().parent
WEB = ROOT / 'frontend' / 'build' / 'web'
API = ROOT / 'api'
ENV = ROOT / '.venv'
PY = ENV / ('Scripts/python.exe' if os.name == 'nt' else 'bin/python')
URL = 'http://127.0.0.1:8000'


def main():
    if sys.version_info < (3, 10):
        sys.exit('Gunakan Python 3.10 atau lebih baru. Disarankan Python 3.12.')
    if not (WEB / 'index.html').is_file():
        sys.exit('Hasil build web belum ada. Jalankan flutter build web di folder frontend sesuai README.')
    with socket.socket() as probe:
        # A previous connection in TIME_WAIT does not mean a server is still running.
        probe.settimeout(1)
        if probe.connect_ex(('127.0.0.1', 8000)) == 0:
            sys.exit('Port 8000 sedang dipakai. Tutup server lokal sebelumnya dan coba lagi.')
    if not PY.is_file():
        print('Menyiapkan Python untuk PinjamProdi ...', flush=True)
        venv.create(ENV, with_pip=True)
    requirements = API / 'requirements.txt'
    marker = ENV / 'pinjamprodi-requirements.txt'
    if not marker.is_file() or marker.read_bytes() != requirements.read_bytes():
        print('Menginstal dependensi server. Koneksi internet diperlukan.', flush=True)
        subprocess.run([str(PY), '-m', 'pip', 'install', '-r', str(requirements)], check=True)
        marker.write_bytes(requirements.read_bytes())
    env = dict(os.environ, PINJAMPRODI_STATIC_DIR=str(WEB), PINJAMPRODI_DEMO='1',
               PINJAMPRODI_DATA_DIR=str(ROOT / 'db' / 'data'))
    server = subprocess.Popen([str(PY), '-m', 'uvicorn', 'app.main:app',
                               '--host', '127.0.0.1', '--port', '8000'], cwd=API, env=env)
    try:
        for _ in range(120):
            if server.poll() is not None:
                sys.exit(server.returncode)
            try:
                with urllib.request.urlopen(URL + '/api/health', timeout=1) as reply:
                    if reply.status == 200:
                        print(f'Buka {URL} di browser. Tekan Ctrl+C di sini untuk berhenti.', flush=True)
                        if '--no-browser' not in sys.argv:
                            webbrowser.open(URL)
                        break
            except OSError:
                time.sleep(.25)
        sys.exit(server.wait())
    except KeyboardInterrupt:
        print('Menghentikan server PinjamProdi.')
    finally:
        if server.poll() is None:
            server.terminate()
            server.wait()


if __name__ == '__main__':
    main()
