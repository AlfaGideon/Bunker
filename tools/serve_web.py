"""Serve a local Godot web export for a desktop browser.

``python3 -m http.server`` is not enough: the loader refuses to start when
``index.wasm`` arrives with a generic MIME type, and browsers cache the
multi-megabyte ``.pck`` aggressively. This server sets the right types, asks
for a revalidation on every load and binds to ``0.0.0.0`` so the preview also
works through a forwarded port.

Usage::

    python3 tools/serve_web.py builds/web
    python3 tools/serve_web.py builds/web --port 8060

The browser build is single-threaded (``variant/thread_support=false``), so it
needs no ``Cross-Origin-Opener-Policy``/``Cross-Origin-Embedder-Policy``
headers and no SharedArrayBuffer isolation.
"""
import argparse
import functools
import http.server
import pathlib
import sys

MIME = {
    '.html': 'text/html; charset=utf-8',
    '.js': 'text/javascript; charset=utf-8',
    '.wasm': 'application/wasm',
    '.pck': 'application/octet-stream',
    '.json': 'application/json',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.svg': 'image/svg+xml',
    '.ico': 'image/x-icon',
    '.css': 'text/css; charset=utf-8',
    '.txt': 'text/plain; charset=utf-8',
}


class WebHandler(http.server.SimpleHTTPRequestHandler):
    """Static files with Godot's MIME types and no caching of the build."""

    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, **MIME}

    def end_headers(self) -> None:
        self.send_header('Cache-Control', 'no-store')
        self.send_header('X-Content-Type-Options', 'nosniff')
        super().end_headers()

    def log_message(self, fmt: str, *args) -> None:
        sys.stderr.write('%s - %s\n' % (self.address_string(), fmt % args))


def make_server(directory, host: str = '0.0.0.0', port: int = 8060) -> http.server.ThreadingHTTPServer:
    """Return a server for ``directory``; ``port=0`` picks a free port."""
    build = pathlib.Path(directory)
    if not (build / 'index.html').is_file():
        raise FileNotFoundError(f'в {build} нет index.html — сначала экспортируйте проект')
    handler = functools.partial(WebHandler, directory=str(build))
    return http.server.ThreadingHTTPServer((host, port), handler)


def main() -> int:
    parser = argparse.ArgumentParser(description='Раздать локальную веб-сборку Godot')
    parser.add_argument('directory', nargs='?', default='builds/web', help='каталог экспорта (по умолчанию builds/web)')
    parser.add_argument('--host', default='0.0.0.0')
    parser.add_argument('--port', type=int, default=8060)
    args = parser.parse_args()
    try:
        server = make_server(args.directory, args.host, args.port)
    except FileNotFoundError as exc:
        print(exc, file=sys.stderr)
        print('Соберите сборку: godot --headless --path . --export-release "Web" builds/web/index.html', file=sys.stderr)
        return 1
    host, port = server.server_address[:2]
    print(f'Бункер: http://{"127.0.0.1" if host == "0.0.0.0" else host}:{port}/')
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
