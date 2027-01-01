"""Produce twelve hand-designed and two deterministic families of calendars."""
import itertools
import random

HAND = (
    (15,15,15,0,0), (15,15,15,7,0), (15,15,15,0,9), (15,15,15,0,5),
    (0,15,15,0,0), (1,15,15,0,0), (2,15,15,0,0), (15,15,15,0,36),
    (4,4,4,0,0), (4,4,4,1,0), (8,8,8,0,0), (1,15,15,0,16),
)

if __name__ == "__main__":
    rng = random.Random(20270101)
    unrestricted = [(15,15,15,d,p) for d,p in itertools.product(range(8),range(64))]
    sparse = [(*[rng.randrange(16) for _ in range(3)],rng.randrange(8),rng.randrange(64))
              for _ in range(128)]
    for i, case in enumerate((*HAND,*unrestricted,*sparse)):
        print(",".join(map(str,(i,*case))))
