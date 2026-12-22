"""Local preview of the packaged browser game. No project files outside web/ are served."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import webbrowser

class Preview(SimpleHTTPRequestHandler):
    def end_headers(self):
        if self.path.startswith(("/data-", "/engine-")):
            self.send_header("Cache-Control","public, max-age=31536000, immutable")
        else:
            self.send_header("Cache-Control","no-cache")
        super().end_headers()

def main():
    web = Path(__file__).resolve().parent / "web"
    handler = partial(Preview, directory=str(web))
    with ThreadingHTTPServer(("127.0.0.1", 8907), handler) as server:
        address = "http://127.0.0.1:8907/"
        print("Signal Run Review", address, "Press Ctrl+C to stop.")
        webbrowser.open(address)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass

if __name__ == "__main__":
    main()
