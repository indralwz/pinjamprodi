import os
from pathlib import Path

from starlette.exceptions import HTTPException
from starlette.staticfiles import StaticFiles


class FlutterFiles(StaticFiles):
    async def get_response(self, path, scope):
        if path == 'api' or path.startswith('api/'):
            raise HTTPException(status_code=404)
        try:
            return await super().get_response(path, scope)
        except HTTPException as exc:
            if exc.status_code != 404 or Path(path).suffix:
                raise
            return await super().get_response('index.html', scope)


def install_web_frontend(app):
    @app.middleware('http')
    async def response_headers(request, call_next):
        response = await call_next(request)
        response.headers['X-Content-Type-Options'] = 'nosniff'
        response.headers['Referrer-Policy'] = 'same-origin'
        path = request.url.path
        if path == '/api' or path.startswith('/api/'):
            response.headers['Cache-Control'] = 'no-store'
        elif not Path(path).suffix or path.endswith(('.html', '.js', '.json')):
            response.headers['Cache-Control'] = 'no-cache'
        return response

    folder = os.getenv('PINJAMPRODI_STATIC_DIR')
    if not folder:
        return
    if not (Path(folder) / 'index.html').is_file():
        raise RuntimeError('PINJAMPRODI_STATIC_DIR harus berisi hasil build Flutter (index.html).')
    app.mount('/', FlutterFiles(directory=folder, html=True), name='frontend')
