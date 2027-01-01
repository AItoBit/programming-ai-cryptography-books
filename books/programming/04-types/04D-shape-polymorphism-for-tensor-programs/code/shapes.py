"""Conservative symbolic rules for dense, contiguous tensor shapes."""
from collections import Counter
from itertools import zip_longest
import re

NAME = re.compile(r"[A-Za-z][A-Za-z0-9_]*", re.ASCII)

def check_shape(shape):
    shape = tuple(shape)
    for dim in shape:
        if type(dim) is int and dim >= 0:
            continue
        if isinstance(dim, str) and NAME.fullmatch(dim):
            continue
        raise ValueError(f"invalid dimension {dim!r}")
    return shape

def broadcast(left, right):
    left, right = check_shape(left), check_shape(right)
    result = []
    for x, y in zip_longest(reversed(left), reversed(right), fillvalue=1):
        if x == y or y == 1:
            result.append(x)
        elif x == 1:
            result.append(y)
        else:
            return None
    return tuple(reversed(result))

def normal(shape):
    coefficient = 1
    factors = Counter()
    for dim in check_shape(shape):
        if type(dim) is int:
            coefficient *= dim
        else:
            factors[dim] += 1
    if coefficient == 0:
        return 0, ()
    return coefficient, tuple(sorted(factors.items()))

def reshape_supported(source, target):
    return normal(source) == normal(target)

def evaluate(shape, assignment):
    value = tuple(assignment[d] if isinstance(d, str) else d for d in check_shape(shape))
    if any(type(x) is not int or x < 0 for x in value):
        raise ValueError("assignments must supply nonnegative integers")
    return value

