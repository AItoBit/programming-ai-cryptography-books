"""Build fixed diagnostic graphs and the separately seeded held-out suite."""
import random

diagnostics = [
    (8,[4,4,1,1],[0,0,1,2]),     # greedy fills the budget before either consumer
    (5,[4,4,1,1],[0,0,1,2]),     # lower cap steers the same heuristic
    (4,[4,4,1,1],[0,0,1,2]),     # no plan
    (10,[1,1],[2,1]),            # cycle
    (3,[3],[0]),                 # exact budget
    (2,[3],[0]),                 # impossible leaf
    (4,[2,1,1],[0,1,1]),         # a shared tensor consumed twice
    (0,[],[]),                   # empty workflow
]


def heldout():
    rng = random.Random(2027010203)
    for _ in range(36):
        n=rng.randint(4,7)
        order=list(range(n));rng.shuffle(order)
        sizes=[rng.randrange(1,7) for _ in range(n)]
        deps=[0]*n
        for rank, i in enumerate(order):
            deps[i]=sum(1<<j for j in order[:rank] if rng.random()<0.35)
        yield rng.randrange(5,14),sizes,deps


if __name__ == "__main__":
    for i,(cap,sizes,deps) in enumerate((*diagnostics,*heldout())):
        list_text=lambda xs: "["+",".join(map(str,xs))+"]"
        print(f"graph({i},{cap},{list_text(sizes)},{list_text(deps)}).")
