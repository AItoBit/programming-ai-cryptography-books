import argparse
import json
from pathlib import Path

parser = argparse.ArgumentParser(description="Execute a generated affine bundle")
parser.add_argument("bundle", type=Path)
parser.add_argument("payload", type=int)
args = parser.parse_args()
bundle = json.loads(args.bundle.read_text(encoding="utf-8"))
print(bundle["factor"] * args.payload + bundle["bias"])
