"""Temporary read-only TAO Control preview for an iPhone on the same LAN."""
import argparse
import os
import secrets
import subprocess
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from datetime import datetime

class Panel(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        if self.path != self.server.panel_path:
            self.send_error(404)
            return
        page = f"""<!doctype html><html lang="es"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>TAO Control</title>
<style>*{{box-sizing:border-box}}body{{background:#101619;color:#eef3f3;font:17px -apple-system,system-ui;margin:0;padding:40px 22px}}
main{{max-width:520px;margin:auto}}h1{{font-size:38px}}h2{{font-size:20px;color:#72dfcb}}
section{{background:#1d272c;border-radius:20px;padding:4px 18px;margin:20px 0}}
p{{display:flex;justify-content:space-between;gap:12px}}button{{background:#72dfcb;color:#102521;border:0;border-radius:12px;padding:15px;font:inherit;font-weight:600;width:100%}}</style>
<main><h1>TAO Control</h1><h2>Sistema del Mac</h2><section>
<p>Carga media · 1 min <b>{os.getloadavg()[0]:.2f}</b></p>
<p>Núcleos lógicos <b>{os.cpu_count()}</b></p>
<p>Memoria instalada <b>{self.server.memory:.1f} GiB</b></p></section>
<p>Última lectura <time>{datetime.now():%H:%M:%S}</time></p>
<button onclick="location.reload()">Solicitar lectura</button></main></html>""".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(page)))
        self.end_headers()
        self.wfile.write(page)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("address")
    address = parser.parse_args().address
    server = ThreadingHTTPServer((address, 0), Panel)
    server.panel_path = "/" + secrets.token_urlsafe(16)
    server.memory = int(subprocess.check_output(["sysctl", "-n", "hw.memsize"])) / 2**30
    print(f"http://{address}:{server.server_port}{server.panel_path}", flush=True)
    server.serve_forever()
