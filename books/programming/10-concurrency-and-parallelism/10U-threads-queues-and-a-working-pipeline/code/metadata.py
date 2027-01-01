"""Read only image metadata with a bounded thread pipeline."""
import csv
from pathlib import Path
import queue
import sys
import threading
from PIL import Image

HEADER = ["id", "path", "format", "width", "height", "status"]

def inspect(ordinal, path):
    def err(status):
        return (ordinal, path, "", 0, 0, status)
    try:
        source = open(path, "rb")
    except FileNotFoundError:
        return err("missing")
    except OSError:
        return err("open_error")
    with source:
        try:
            with Image.open(source, formats=["JPEG","PNG"]) as img:
                width, height = img.size
                if width < 1 or height < 1:
                    return err("invalid")
                return (ordinal, path, img.format.lower(), width, height, "ok")
        except (OSError, ValueError, SyntaxError, Image.DecompressionBombError):
            return err("invalid")

def pipeline(paths, workers, stream):
    jobs = queue.Queue(2 * workers)
    completed = queue.Queue(2 * workers)
    def produce():
        for ordinal, path in enumerate(paths):
            jobs.put((ordinal, path))
        for _ in range(workers):
            jobs.put(None)
    def consume():
        while (job := jobs.get()) is not None:
            try:
                completed.put(inspect(*job))
            except Exception as error:
                completed.put((job[0], error))
        completed.put(None)

    threads = [threading.Thread(target=consume) for _ in range(workers)]
    producer = threading.Thread(target=produce)
    for thread in threads:
        thread.start()
    producer.start()
    rows = {}
    stops = 0
    invalid = False
    failure = None
    while stops < workers:
        got = completed.get()
        if got is None:
            stops += 1
        elif len(got) == 2:
            failure = got[1]
        elif got[0] in rows or not 0 <= got[0] < len(paths):
            invalid = True
        else:
            rows[got[0]] = got
    for thread in [producer, *threads]:
        thread.join()
    if failure is not None:
        raise failure
    if invalid or len(rows) != len(paths):
        raise RuntimeError("result identity mismatch")
    out = csv.writer(stream, lineterminator="\n")
    out.writerow(HEADER)
    out.writerows(rows[i] for i in range(len(paths)))

def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: metadata.py WORKERS MANIFEST")
    try:
        workers = int(sys.argv[1])
    except ValueError as error:
        raise SystemExit("workers must be 1 to 64") from error
    if not 1 <= workers <= 64:
        raise SystemExit("workers must be 1 to 64")
    rows = Path(sys.argv[2]).read_text().splitlines()
    if any(not row for row in rows):
        raise SystemExit("empty manifest row")
    pipeline(rows, workers, sys.stdout)

if __name__ == "__main__":
    main()
