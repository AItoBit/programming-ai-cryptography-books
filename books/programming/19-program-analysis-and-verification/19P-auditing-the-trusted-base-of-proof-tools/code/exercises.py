"""Independent finite observations of the three theorem models."""
from itertools import product


def value(expr, env):
    tag, *args = expr
    match tag:
        case "n":
            return args[0]
        case "x":
            return env
        case "add":
            left, right = args
            return value(left, env) + value(right, env)
        case _:
            raise ValueError(tag)


def add_zero(left, right):
    return left if right == ("n", 0) else ("add", left, right)


def emit(expr, env, tail=()):
    tag, *args = expr
    match tag:
        case "n" | "x":
            return (("push", value(expr, env)),) + tail
        case "add":
            left, right = args
            return emit(left, env, emit(right, env, (("add", 0),) + tail))
        case _:
            raise ValueError(tag)


def run(program, stack):
    stack = list(stack)
    for op, literal in program:
        if op == "push":
            stack.insert(0, literal)
        elif op == "add":
            if len(stack) < 2:
                return None
            right, left, *rest = stack
            stack = [left + right, *rest]
        else:
            raise ValueError(op)
    return tuple(stack)


def write(memory, pos, val):
    return {**memory, pos: val}


def main():
    atom = [("x",), *(("n", n) for n in range(4))]
    exps = atom + [("add", l, r) for l, r in product(atom, repeat=2)]
    fold_count = 0
    for env, left, right in product(range(4), exps, exps):
        assert value(add_zero(left, right), env) == value(("add", left, right), env)
        fold_count += 1
    assert value(("x",), 5) != value(("add", ("x",), ("n", 1)), 5)
    assert value(add_zero(("x",), ("n", 0)), 5) == 5

    compile_count = 0
    tails = [(), (("add", 0),), (("push", 2), ("add", 0))]
    for expr, tail, stack in product(exps, tails, [(), (11,), (2, 11)]):
        closed_expr = expr
        assert run(emit(closed_expr, 3, tail), stack) == run(tail, (value(expr, 3), *stack))
        compile_count += 1
    assert run((("add", 0),), (0,)) is None
    assert run(emit(("add", ("n", 2), ("n", 7)), 0), (11,)) == (9, 11)
    assert run((("push", 2), ("add", 0)), ()) is None

    store_count = 0
    for p, q, a, b in product(range(4), repeat=4):
        baseline = {p: 12}
        result = write(write(baseline, p, a), q, b)
        if p == q:
            assert result == write(baseline, p, b)
        else:
            assert result[p] == a
        store_count += 1
    assert write(write({}, 3, 1), 4, 2).get(3) == 1
    assert write({}, 4, 2).get(3) is None
    print(f"Python checks: Fold {fold_count}, Compile {compile_count}, Store {store_count}")


if __name__ == "__main__":
    main()
