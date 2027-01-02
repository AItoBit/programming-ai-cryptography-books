import json
import logging
from pathlib import Path
import re
import sys

events = {"start", "validate", "throttle"}
diagnostics = {"retry", "invalid", "limit"}

def main():
    mode, path = sys.argv[1:]
    if mode not in {"minimal", "review"}:
        raise SystemExit(2)
    logger = logging.getLogger("structured")
    logger.setLevel(logging.INFO)
    logger.propagate = False
    logger.addHandler(logging.StreamHandler(sys.stdout))
    with Path(path).open(encoding="utf-8") as stream:
        header = stream.readline()
        if not header.startswith("id"+chr(9)):
            raise SystemExit(2)
        for line in stream:
            fields = line.rstrip("\n").split("\t")
            if len(fields) != 6:
                raise SystemExit(2)
            key, event, diagnostic, correlation, _, _ = fields
            if re.fullmatch(r"case-[0-9]{2}", key) is None or event not in events:
                raise SystemExit(2)
            data = {"case": key, "event": event}
            if mode == "review" and diagnostic in diagnostics:
                data["diagnostic"] = diagnostic
            if mode == "review" and re.fullmatch(r"trace-[0-9]{3}", correlation):
                data["correlation"] = correlation
            logger.info("%s", json.dumps(data, ensure_ascii=True))

if __name__ == "__main__":
    main()
