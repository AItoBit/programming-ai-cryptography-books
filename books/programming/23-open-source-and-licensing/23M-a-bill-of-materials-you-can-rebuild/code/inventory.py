"""Build a small SPDX 2.3 profile from two pinned metadata sources."""
import csv
from dataclasses import asdict, dataclass
from email.parser import Parser
import hashlib
import json
from pathlib import Path
import re
import sys

KNOWN_LICENSES = {"MIT", "Apache-2.0"}
ROOT = Path("code/fixtures")


@dataclass(frozen=True, order=True)
class Package:
    ecosystem: str
    locator: str
    name: str
    version: str
    license: str
    decision: str


def classify(value, legacy=False):
    if not isinstance(value, str) or not value.strip():
        return "NOASSERTION", "legacy" if legacy else "missing"
    clean = value.strip()
    if clean in KNOWN_LICENSES:
        return clean, "declared"
    return "NOASSERTION", "unsupported"


def required_string(value):
    if not isinstance(value, str) or not value.strip():
        raise ValueError("package name and version must be nonempty")
    return value.strip()


def read_npm(file):
    data = json.loads(file.read_text())
    if data.get("lockfileVersion") != 3 or not isinstance(data.get("packages"), dict):
        raise ValueError("require an npm lockfile version 3 packages table")
    for locator, record in data["packages"].items():
        if not locator:
            continue
        if record.get("link") or not locator.startswith("node_modules/"):
            raise ValueError(f"unsupported npm workspace or link entry: {locator}")
        name = required_string(record.get("name", locator.rsplit("node_modules/", 1)[-1]))
        version = required_string(record.get("version"))
        yield Package("npm", locator, name, version, *classify(record.get("license")))


def read_python(root):
    for file in sorted(root.glob("*.dist-info/METADATA")):
        info = Parser().parsestr(file.read_text())
        name = re.sub(r"[-_.]+", "-", required_string(info.get("Name"))).lower()
        version = required_string(info.get("Version"))
        if len(info.get_all("License-Expression", [])) > 1:
            raise ValueError(f"multiple Python license expressions in {file.parent.name}")
        data = classify(info.get("License-Expression"), legacy=bool(info.get("License")))
        yield Package("python", file.parent.name, name, version, *data)


def write_inventory(rows, output):
    output.mkdir(parents=True, exist_ok=True)
    rows = sorted(rows)
    if len(rows) != len({(r.ecosystem, r.locator) for r in rows}):
        raise ValueError("duplicate ecosystem/locator")
    keys = list(Package.__dataclass_fields__)
    with (output / "inventory.csv").open("w", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=keys, lineterminator="\n")
        writer.writeheader()
        writer.writerows(map(asdict, rows))
    fingerprint = hashlib.sha256((output / "inventory.csv").read_bytes()).hexdigest()
    doc = {
        "spdxVersion": "SPDX-2.3", "dataLicense": "CC0-1.0", "SPDXID": "SPDXRef-DOCUMENT",
        "name": "23M frozen teaching snapshot",
        "documentNamespace": f"https://aitobit.github.io/spdx/23M/{fingerprint}",
        "creationInfo": {"created": "2027-01-02T00:00:00Z", "creators": ["Tool: 23M-inventory-1.0"]},
        "packages": [], "relationships": [],
    }
    for i, row in enumerate(rows, 1):
        ident = f"SPDXRef-Package-{i}"
        doc["packages"].append({
            "SPDXID": ident, "name": row.name, "versionInfo": row.version,
            "downloadLocation": "NOASSERTION", "filesAnalyzed": False,
            "licenseDeclared": row.license, "licenseConcluded": "NOASSERTION",
            "copyrightText": "NOASSERTION",
            "comment": f"{row.ecosystem}:{row.locator}; metadata decision: {row.decision}",
        })
        doc["relationships"].append({
            "spdxElementId": doc["SPDXID"], "relationshipType": "DESCRIBES", "relatedSpdxElement": ident,
        })
    assert len(doc["packages"]) == len(doc["relationships"]) == len(rows)
    (output / "bom.spdx.json").write_text(json.dumps(doc, indent=2) + "\n")


if __name__ == "__main__":
    write_inventory([*read_npm(ROOT / "npm-lock.json"), *read_python(ROOT / "python")], Path(sys.argv[1]))
