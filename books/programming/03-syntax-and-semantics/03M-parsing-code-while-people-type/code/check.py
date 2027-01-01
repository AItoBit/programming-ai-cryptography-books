"""Recover the edited byte stream independently and audit every reported cursor."""
import csv
import sys
from pathlib import Path

changes,report = map(Path,sys.argv[1:])
commands=changes.read_text().splitlines()
with report.open(newline="") as f:
    rows=list(csv.DictReader(f))
assert len(commands)==len(rows)
doc=b""
for i, (cmd,row) in enumerate(zip(commands,rows),1):
    mode, at, *arg = cmd.split()
    at=int(at)
    assert 0 <= at <= len(doc)
    prefix=doc[:at].decode()
    suffix=doc[at:].decode()
    if mode=="I":
        inserted=chr(int(arg[0],16))
        expected_end=at+len(inserted.encode())
        doc=(prefix+inserted+suffix).encode()
    else:
        assert mode=="D" and suffix
        expected_end=at
        doc=(prefix+suffix[1:]).encode()
    lines=doc[:expected_end].split(b"\n")
    expected=(i,len(doc),expected_end,len(lines)-1,len(lines[-1]))
    assert tuple(int(row[k]) for k in ("step","document_bytes","new_end_byte","new_row","new_byte_column"))==expected
    assert int(row["nodes"])>=1 and row["has_error"] in ("0","1")
errors=sum(int(x["has_error"]) for x in rows)
print(f"{len(rows)} complete comparisons; {errors} trees with error flags; {len(rows)-errors} without.")
print(f"{sum(int(x['nodes']) for x in rows)} node instances compared; maximum document size {max(int(x['document_bytes']) for x in rows)} bytes.")
