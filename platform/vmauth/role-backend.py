from http.server import BaseHTTPRequestHandler, HTTPServer
from threading import Thread
from time import sleep


class Backend(BaseHTTPRequestHandler):
    def do_GET(self) -> None:
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"disposable-role-check")

    do_POST = do_GET


servers = [HTTPServer(("0.0.0.0", p), Backend) for p in (9093, 9094, 9095)]
for server in servers:
    Thread(target=server.serve_forever, daemon=True).start()
sleep(150)
