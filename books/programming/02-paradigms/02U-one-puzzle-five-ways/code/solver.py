"""Solve a three-session timetable with forward checking."""
import csv
import sys

CONFLICTS = {(0,1):0,(0,2):1,(1,2):2}
PRECEDENCE = {(0,1):0,(0,2):1,(1,0):2,(1,2):3,(2,0):4,(2,1):5}


def solve(masks, conflict, precedence):
    domains = [tuple(slot for slot in range(4) if mask & (1<<slot)) for mask in masks]

    def compatible(a, x, b, y):
        if (conflict >> CONFLICTS[a,b]) & 1 and x == y:
            return False
        if (precedence >> PRECEDENCE[a,b]) & 1 and x >= y:
            return False
        return not ((precedence >> PRECEDENCE[b,a]) & 1 and y >= x)

    def extend(assigned, remaining):
        if not remaining:
            yield assigned
            return
        a = len(assigned)
        for x in remaining[0]:
            narrowed = [tuple(y for y in domain if compatible(a,x,b,y))
                        for b, domain in enumerate(remaining[1:],a+1)]
            if all(narrowed):
                yield from extend((*assigned,x), narrowed)

    return extend((), domains)


def main(path):
    with open(path, newline="") as stream:
        for fields in csv.reader(stream):
            ident, a,b,c, conflict, precedence = map(int, fields)
            text = "|".join(":".join(map(str,t)) for t in solve((a,b,c),conflict,precedence))
            print(f"{ident},{text}")


if __name__ == "__main__":
    main(sys.argv[1])
