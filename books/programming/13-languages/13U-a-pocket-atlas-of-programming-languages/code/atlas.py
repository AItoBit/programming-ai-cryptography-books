import sys

def main():
    if len(sys.argv) != 2 or sys.argv[1] not in {"bytes", "points", "breaks", "digits", "present"}:
        print("usage error", file=sys.stderr)
        return 64
    s = sys.stdin.buffer.read().decode("utf-8")
    cmd = sys.argv[1]
    if cmd == "present":
        return 0 if s else 1
    print({"bytes": lambda: len(s.encode()), "points": lambda: len(s),
           "breaks": lambda: s.count("\n"), "digits": lambda: sum("0" <= c <= "9" for c in s)}[cmd]())
    return 0

if __name__ == "__main__":
    sys.exit(main())
