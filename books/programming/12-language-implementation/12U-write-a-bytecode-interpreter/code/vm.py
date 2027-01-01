import itertools
import json
import subprocess
import sys
from pathlib import Path

MASK = (1 << 64) - 1


def evaluate(expr, env, defs):
    match expr:
        case ["const", n]: return n
        case ["var", name]: return env[name]
        case ["add", a, b]:
            return (evaluate(a, env, defs) + evaluate(b, env, defs)) & MASK
        case ["if", test, yes, no]:
            return evaluate(yes if evaluate(test, env, defs) else no, env, defs)
        case ["call", name, argument]:
            return evaluate(defs[name], {"x": evaluate(argument, env, defs)}, defs)
        case _: raise ValueError(f"bad expression: {expr!r}")


def compile_module(defs, expr):
    code = []
    def emit(e):
        match e:
            case ["const", n] if type(n) is int and 0 <= n <= MASK:
                code.append(("const", n))
            case ["var", "x"]: code.append(("load",))
            case ["add", a, b]:
                emit(a)
                emit(b)
                code.append(("add",))
            case ["call", name, arg] if name in defs:
                emit(arg)
                code.append(("call", name))
            case ["if", test, yes, no]:
                emit(test)
                test_pc = len(code)
                code.append(None)
                emit(yes)
                jump_pc = len(code)
                code.append(None)
                code[test_pc] = ("jz", len(code))
                emit(no)
                code[jump_pc] = ("jmp", len(code))
            case _: raise ValueError(f"cannot compile {e!r}")
    emit(expr)
    code.append(("halt",))
    entries = {}
    for name, body in defs.items():
        entries[name] = len(code)
        emit(body)
        code.append(("ret",))
    return [(op, entries[args[0]]) if op == "call" else (op, *args)
            for op, *args in code]


def execute(code, x, fuel=1024):
    stack, frames, trace = [], [], []
    pc = 0
    for _ in range(fuel):
        if not 0 <= pc < len(code):
            raise ValueError("bad pc")
        trace.append(f"{pc}:{x}:" + ",".join(map(str, stack)))
        op, *arg = code[pc]
        pc += 1
        floor = frames[-1][2] if frames else 0
        def pop():
            if len(stack) == floor:
                raise ValueError("stack underflow")
            return stack.pop()
        if op == "const":
            stack.append(arg[0])
        elif op == "load":
            stack.append(x)
        elif op in ("add", "sub"):
            b, a = pop(), pop()
            stack.append((a + b if op == "add" else a - b) & MASK)
        elif op == "call":
            argument = pop()
            frames.append((pc, x, len(stack)))
            pc, x = arg[0], argument
        elif op == "ret":
            if not frames or len(stack) != floor + 1:
                raise ValueError("bad return")
            pc, x, _ = frames.pop()
        elif op == "jz":
            if pop() == 0:
                pc = arg[0]
        elif op == "jmp":
            pc = arg[0]
        elif op == "halt":
            if frames or len(stack) != 1:
                raise ValueError("bad halt")
            return stack[0], trace
        else:
            raise ValueError("unknown instruction")
    raise ValueError("fuel exhausted")


def wire(code):
    return "".join(" ".join(map(str, ins)) + "\n" for ins in code)


def rust_run(binary, tmp, code, x):
    tmp.write_text(wire(code))
    return subprocess.run([binary, str(tmp), str(x)], text=True, capture_output=True)


def regression(binary, tmp, fixtures):
    defs = {"twice": ["add", ["var", "x"], ["var", "x"]],
            "next": ["add", ["call", "twice", ["var", "x"]], ["const", 1]]}
    programs = json.loads(fixtures.read_text())
    checked = 0
    for e, x in itertools.product(programs, (0, 1, 2, MASK)):
        code = compile_module(defs, e)
        result, trace = execute(code, x)
        assert result == evaluate(e, {"x": x}, defs)
        p = rust_run(binary, tmp, code, x)
        assert p.returncode == 0, p.stderr
        assert p.stdout.splitlines() == [*trace, f"result:{result}"]
        checked += 1
    code = compile_module(defs, ["add", ["const", 7], ["const", 2]])
    mutant = [(op if op != "add" else "sub", *args) for op, *args in code]
    actual = rust_run(binary, tmp, mutant, 0).stdout.splitlines()
    result, expected = execute(code, 0)
    expected.append(f"result:{result}")
    mismatch = next(i for i, (a, b) in enumerate(itertools.zip_longest(expected, actual)) if a != b)
    assert mismatch > 0 and actual[mismatch] == "3:0:5" and expected[mismatch] == "3:0:9"
    responsible = int(expected[mismatch - 1].split(":")[0])
    assert code[responsible] == ("add",)
    print(f"first divergence at step {mismatch}, after executed pc {responsible}: {expected[mismatch]} vs {actual[mismatch]}")
    for bad, reason in [([("add",)], "stack underflow"), ([("jmp", 2)], "bad pc"),
                        ([("ret",)], "bad return"), ([("jmp", 0)], "fuel exhausted"),
                        ([("const", 9), ("const", 1), ("call", 4), ("halt",), ("add",)],
                         "stack underflow")]:
        try:
            execute(bad, 0)
        except ValueError as err:
            assert str(err) == reason
        else:
            raise AssertionError("Python accepted malformed bytecode")
        p = rust_run(binary, tmp, bad, 0)
        assert p.returncode != 0 and p.stderr.strip() == reason
    try:
        compile_module(defs, ["call", "missing", ["const", 1]])
    except ValueError:
        pass
    else:
        raise AssertionError("accepted unresolved name")
    print(f"{checked} AST/Python/Rust comparisons with full traces; 6 negative cases")


if __name__ == "__main__":
    regression(sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3]))
