"""Emit one Unicode insertion or deletion at a time, with byte offsets."""
import random

state = []

def offset(index):
    return len("".join(state[:index]).encode())

def insert(i,c):
    print(f"I {offset(i)} {ord(c):x}")
    state.insert(i,c)

def delete(i):
    print(f"D {offset(i)}")
    state.pop(i)

for ch in '{"label":"é🙂",\n"values":[1,2,3], "ready":true}':
    insert(len(state),ch)
i=state.index("é")
delete(i)
insert(i,"λ")
delete(len(state)-1)
insert(len(state),"}")
for digit in "456789012345678901234567":
    i=state.index("[")+1
    delete(i)
    insert(i,digit)
rng=random.Random(20270101)
for _ in range(240):
    if state and rng.random()<0.45:
        delete(rng.randrange(len(state)))
    else:
        insert(rng.randrange(len(state)+1),rng.choice(' {}[]:"x,12\nλ🙂'))
