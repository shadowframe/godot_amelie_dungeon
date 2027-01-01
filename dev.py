"""Export with Godot and serve only the Web build on loopback."""
import argparse
import functools
import http.server
import os
from pathlib import Path
import shutil
import subprocess
import threading
import time
import webbrowser

ROOT = Path(__file__).resolve().parent
OUT = ROOT / "build/web"
os.chdir(ROOT)
parser = argparse.ArgumentParser()
parser.add_argument("--port", type=int, default=8000)
parser.add_argument("--no-open", action="store_true")
parser.add_argument("--no-watch", action="store_true")
args = parser.parse_args()
godot = os.getenv("GODOT") or shutil.which("godot4") or shutil.which("godot")
if not godot:
    godot = next((str(p) for p in sorted(Path("/Applications").glob("Godot*.app/Contents/MacOS/Godot"))
                  if subprocess.check_output([p, "--version"], text=True).startswith("4.8.")), None)
if not godot:
    parser.error("Godot 4.8 fehlt. Bitte GODOT auf das Programm setzen.")
OUT.mkdir(parents=True, exist_ok=True)


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {".wasm": "application/wasm", ".js": "application/javascript"}

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def build():
    for flags in [["--import"], ["--export-release", "Web"]]:
        subprocess.run([godot, "--headless", *flags], check=True)
    print(f"Spiel bereit auf {url} – zum Aktualisieren neu laden", flush=True)


def state():
    return {p: p.stat().st_mtime_ns for folder in (ROOT, ROOT / "assets", *[d for d in (ROOT / "assets").rglob("*") if d.is_dir()])
            for p in folder.iterdir() if p.is_file() and p.suffix in
            (".gd", ".godot", ".tscn", ".cfg", ".tres", ".glb", ".png", ".gdshader")}


def watch():
    last = state()
    while True:
        time.sleep(1)
        now = state()
        if now != last:
            last = now
            try:
                build()
            except subprocess.CalledProcessError:
                print("Export fehlgeschlagen. Nächste Änderung startet neuen Versuch.")


url = f"http://127.0.0.1:{args.port}/"
with http.server.ThreadingHTTPServer(("127.0.0.1", args.port),
                                     functools.partial(Handler, directory=str(OUT))) as server:
    build()
    if not args.no_watch:
        threading.Thread(target=watch, daemon=True).start()
    if not args.no_open:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
