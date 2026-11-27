"""Checks for tools/serve_web.py: MIME types, caching and path handling.

Run with ``python3 tools/test_web_preview.py``; no third-party packages.
"""
import pathlib
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import serve_web  # noqa: E402


class WebPreviewTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.directory = tempfile.TemporaryDirectory()
        root = pathlib.Path(cls.directory.name)
        (root / 'index.html').write_text('<!DOCTYPE html><title>Бункер</title>', encoding='utf-8')
        (root / 'index.js').write_text('// loader', encoding='utf-8')
        (root / 'index.wasm').write_bytes(b'\0asm')
        (root / 'index.pck').write_bytes(b'\0' * 32)
        (root / 'index.audio.worklet.js').write_text('// audio', encoding='utf-8')
        cls.root = root
        cls.server = serve_web.make_server(root, '127.0.0.1', 0)
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()
        cls.base = 'http://127.0.0.1:%d' % cls.server.server_address[1]

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.thread.join(timeout=5)
        cls.directory.cleanup()

    def get(self, path, method='GET'):
        request = urllib.request.Request(self.base + path, method=method)
        return urllib.request.urlopen(request, timeout=10)

    def test_index_is_html(self):
        with self.get('/') as response:
            self.assertEqual(response.status, 200)
            self.assertIn('text/html', response.headers['Content-Type'])
            self.assertIn('Бункер', response.read().decode('utf-8'))

    def test_wasm_is_served_as_webassembly(self):
        with self.get('/index.wasm') as response:
            self.assertEqual(response.headers['Content-Type'], 'application/wasm')
            self.assertEqual(response.read(), b'\0asm')

    def test_pack_and_loader_types(self):
        with self.get('/index.pck') as response:
            self.assertEqual(response.headers['Content-Type'], 'application/octet-stream')
        with self.get('/index.js') as response:
            self.assertIn('javascript', response.headers['Content-Type'])
        with self.get('/index.audio.worklet.js') as response:
            self.assertIn('javascript', response.headers['Content-Type'])

    def test_no_cache_so_a_new_build_is_picked_up(self):
        with self.get('/index.html') as response:
            self.assertEqual(response.headers['Cache-Control'], 'no-store')
            self.assertEqual(response.headers['X-Content-Type-Options'], 'nosniff')

    def test_no_cross_origin_isolation_headers(self):
        # The web build is single-threaded, so SharedArrayBuffer isolation is
        # not needed and would only break embedding into an iframe.
        with self.get('/index.html') as response:
            self.assertNotIn('Cross-Origin-Opener-Policy', response.headers)
            self.assertNotIn('Cross-Origin-Embedder-Policy', response.headers)

    def test_missing_file_is_404(self):
        with self.assertRaises(urllib.error.HTTPError) as caught:
            self.get('/index.wasm.map')
        self.assertEqual(caught.exception.code, 404)

    def test_cannot_escape_the_build_directory(self):
        for path in ('/../etc/passwd', '/%2e%2e/%2e%2e/etc/passwd'):
            try:
                response = self.get(path)
            except urllib.error.HTTPError as exc:
                self.assertIn(exc.code, (400, 403, 404))
                continue
            body = response.read()
            self.assertNotIn(b'root:', body)

    def test_directory_without_index_is_rejected(self):
        with tempfile.TemporaryDirectory() as empty:
            with self.assertRaises(FileNotFoundError):
                serve_web.make_server(empty, '127.0.0.1', 0)


if __name__ == '__main__':
    unittest.main(verbosity=2)
