import argparse
from fairshare import distribute

parser = argparse.ArgumentParser(description="Distribute identical tasks.")
parser.add_argument("total", type=int)
parser.add_argument("seats", type=int)
args = parser.parse_args()
try:
    print(",".join(map(str, distribute(args.total, args.seats))))
except ValueError as exc:
    parser.error(str(exc))
