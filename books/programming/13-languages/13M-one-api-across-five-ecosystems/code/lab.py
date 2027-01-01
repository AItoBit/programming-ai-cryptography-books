import csv
from datetime import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
import subprocess
import sys
import threading
import time
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
cases = json.loads((ROOT / "data/calendar.json").read_text())
by_path = {row[0]: row for row in cases}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_):
        pass

    def do_GET(self):
        row = by_path[self.path]
        if row[0] == "/slow":
            time.sleep(2)
        payload = (row[1] + "\t" + row[2] + "\n").encode("ascii")
        self.send_response(404 if row[0] == "/missing" else 200)
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        try:
            self.wfile.write(payload)
        except (BrokenPipeError, ConnectionResetError):
            pass


def main():
    for _, instant, zone, expected in cases:
        if isinstance(expected, str):
            t = datetime.fromisoformat(instant).astimezone(ZoneInfo(zone))
            assert f"{t:%H:%M}\t{int(t.utcoffset().total_seconds() / 60)}\n" == expected
    tmp = Path(sys.argv[1])
    tools = {
        "Kotlin": ["java", "-jar", tmp / "kotlin.jar"],
        "Swift": [tmp / "swift-client"],
        "C#": ["dotnet", tmp / "dotnet/Calendar.dll"],
        "Dart": [tmp / "dart-client"],
        "TypeScript": ["node", tmp / "js/calendar.js"],
    }
    server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    worker = threading.Thread(target=server.serve_forever, daemon=True)
    worker.start()
    try:
        with (ROOT / "evidence/clients.csv").open("w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["client", "fixture", "status", "stdout", "native_diagnostic", "process_elapsed_ns"])
            for name, proc in tools.items():
                for endpoint, _, _, answer in cases:
                    path = f"http://127.0.0.1:{server.server_port}{endpoint}"
                    start = time.monotonic_ns()
                    p = subprocess.run([*proc, path, "350" if endpoint == "/slow" else "8000"],
                                       text=True, capture_output=True, timeout=12)
                    elapsed = time.monotonic_ns() - start
                    if isinstance(answer, str):
                        assert (p.returncode, p.stdout, p.stderr) == (0, answer, ""), (name, endpoint, p)
                    else:
                        assert p.returncode == answer and not p.stdout and p.stderr.strip(), (name, endpoint, p)
                    w.writerow([name, endpoint, p.returncode, p.stdout, p.stderr.strip(), elapsed])
                    if p.stderr:
                        print(name, endpoint, p.returncode, p.stderr.strip())
            print("30 time-zone observations and 15 error/cancellation observations passed")
    finally:
        server.shutdown()
        server.server_close()
        worker.join()


if __name__ == "__main__":
    main()
