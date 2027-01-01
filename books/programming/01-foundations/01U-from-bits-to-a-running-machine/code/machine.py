"""Four registers, eight instructions, and separate code and data address spaces."""
import argparse
import csv
from dataclasses import dataclass, field
from pathlib import Path
import re
import struct
import sys

WORD = 1 << 16
PROGRAM_WORDS = 1 << 10
OPCODES = ("movi", "load", "add", "addi", "dec", "jnz", "store", "halt")
REGISTERS = ("r0", "r1", "r2", "r3")
REG_PAIR = {"load", "add", "store"}


class MachineError(ValueError):
    pass


def assemble(source):
    labels = {}
    lines = []
    for no, raw in enumerate(source.splitlines(), 1):
        line = raw.split("#", 1)[0].strip()
        if ":" in line:
            label, line = (x.strip() for x in line.split(":", 1))
            if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", label) or label in labels:
                raise MachineError(f"line {no}: invalid or duplicate label")
            labels[label] = len(lines)
        if line:
            lines.append((no, line))
    if not 1 <= len(lines) <= PROGRAM_WORDS:
        raise MachineError("expected 1 to 1024 instructions")
    words = []
    for no, line in lines:
        mnemonic, *operands = line.split(None, 1)
        arguments = [part.strip() for part in operands[0].split(",")] if operands else []
        try:
            op = OPCODES.index(mnemonic)
            count = 0 if mnemonic == "halt" else 1 if mnemonic == "dec" else 2
            if len(arguments) != count:
                raise ValueError("wrong operand count")
            high = REGISTERS.index(arguments[0]) << 10 if count else 0
            low = 0
            if mnemonic in REG_PAIR:
                low = REGISTERS.index(arguments[1]) << 8
            elif mnemonic in {"movi", "addi", "jnz"}:
                value = (labels[arguments[1]] if mnemonic == "jnz" and arguments[1] in labels
                         else int(arguments[1], 0))
                if mnemonic == "addi":
                    if not -512 <= value <= 511:
                        raise ValueError("signed ten-bit immediate required")
                elif not 0 <= value < (len(lines) if mnemonic == "jnz" else PROGRAM_WORDS):
                    raise ValueError("immediate or jump target out of range")
                low = value & 0x3ff
            words.append((op << 12) | high | low)
        except ValueError as error:
            raise MachineError(f"line {no}: {error}") from error
    return words


def decode(word):
    if not 0 <= word < WORD:
        raise MachineError("word is outside 16 bits")
    opcode, r, operand = word >> 12, (word >> 10) & 3, word & 0x3ff
    if opcode >= len(OPCODES):
        raise MachineError("unknown opcode")
    name = OPCODES[opcode]
    if (name in REG_PAIR and operand & 0xff or name == "dec" and operand
            or name == "halt" and word & 0xfff):
        raise MachineError("reserved bits are nonzero")
    return name, r, operand


def image(words):
    return b"".join(struct.pack("<H", word) for word in words)


def read_image(raw):
    if len(raw) % 2 or not 2 <= len(raw) <= 2*PROGRAM_WORDS:
        raise MachineError("invalid program image length")
    return [word for (word,) in struct.iter_unpack("<H", raw)]


@dataclass(frozen=True)
class State:
    pc: int = 0
    regs: tuple = (0, 0, 0, 0)
    mem: dict = field(default_factory=dict)
    halted: bool = False


def step(program, state):
    if state.halted:
        raise MachineError("already halted")
    if not 0 <= state.pc < len(program):
        raise MachineError("fetch outside program")
    op, r, x = decode(program[state.pc])
    pc = state.pc + 1
    regs = list(state.regs)
    mem = state.mem
    if op == "movi":
        regs[r] = x
    elif op == "load":
        regs[r] = mem.get(regs[x >> 8], 0)
    elif op == "add":
        regs[r] = (regs[r] + regs[x >> 8]) % WORD
    elif op == "addi":
        value = x if x < 512 else x - 1024
        regs[r] = (regs[r] + value) % WORD
    elif op == "dec":
        regs[r] = (regs[r] - 1) % WORD
    elif op == "jnz":
        if regs[r]:
            pc = x
    elif op == "store":
        mem = {**mem, regs[x >> 8]: regs[r]}
    return State(pc, tuple(regs), mem, op == "halt")


def run(program, mem=None, fuel=1000):
    memory = {} if mem is None else dict(mem)
    if any(not 0 <= address < WORD or not 0 <= value < WORD for address, value in memory.items()):
        raise MachineError("data addresses and values must fit in a word")
    states = [State(mem=memory)]
    for _ in range(fuel):
        states.append(step(program, states[-1]))
        if states[-1].halted:
            return states
    raise MachineError("fuel exhausted")


def write_trace(stream, states):
    output = csv.writer(stream, lineterminator="\n")
    output.writerow(("step", "pc", *REGISTERS, "halted"))
    for i, state in enumerate(states):
        output.writerow((i, state.pc, *state.regs, int(state.halted)))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    commands = cli.add_subparsers(dest="command", required=True)
    asm = commands.add_parser("assemble")
    asm.add_argument("source", type=Path)
    asm.add_argument("binary", type=Path)
    execute = commands.add_parser("run")
    execute.add_argument("binary", type=Path)
    execute.add_argument("--data", type=Path)
    execute.add_argument("--fuel", type=int, default=1000)
    args = cli.parse_args()
    try:
        if args.command == "assemble":
            args.binary.write_bytes(image(assemble(args.source.read_text())))
        else:
            data = {}
            if args.data:
                for line in args.data.read_text().splitlines():
                    address, value = (int(field, 0) for field in line.split())
                    if address in data:
                        raise MachineError("duplicate data address")
                    data[address] = value
            write_trace(sys.stdout, run(read_image(args.binary.read_bytes()), data, args.fuel))
    except (OSError, ValueError) as error:
        cli.error(str(error))


if __name__ == "__main__":
    main()
