"""Small ELF-loading RV64I interpreter for the instructions in this corpus."""
import struct
from pathlib import Path


MASK = (1 << 64) - 1


def signed(v, width):
    return v - (1 << width) if v >> (width-1) else v


def load_elf(path):
    data = Path(path).read_bytes()
    if data[:7] != b"\x7fELF\x02\x01\x01":
        raise ValueError("expected little-endian ELF64")
    _, machine, _, entry, phoff, _, _, _, size, count, *_ = struct.unpack_from("<HHIQQQIHHHHHH", data, 16)
    if machine != 243 or size != 56:
        raise ValueError("wrong ELF machine or segment header size")
    memory = {}
    for i in range(count):
        kind, _, offset, addr, _, file_size, mem_size, _ = struct.unpack_from("<IIQQQQQQ", data, phoff+i*size)
        if kind != 1:
            continue
        if not 0 <= file_size <= mem_size <= 65536 or offset+file_size > len(data):
            raise ValueError("segment outside teaching interpreter bounds")
        memory.update((addr+j, data[offset+j] if j < file_size else 0) for j in range(mem_size))
    return entry, memory


def run(path, first, last, fuel=2000):
    pc, memory = load_elf(path)
    r = [0]*32
    pcs = []
    output = b""

    def read(address, width):
        if address % width:
            raise ValueError("unaligned memory access")
        return int.from_bytes(bytes(memory[address+i] for i in range(width)), "little")

    def store(address, value):
        if address % 8 or any(address+i not in memory for i in range(8)):
            raise ValueError("invalid store address")
        memory.update((address+i, b) for i,b in enumerate(value.to_bytes(8,"little")))

    for _ in range(fuel):
        if first <= pc < last:
            pcs.append(pc)
        w = read(pc, 4)
        op, dst, f3, a, b, f7 = w&127, (w>>7)&31, (w>>12)&7, (w>>15)&31, (w>>20)&31, w>>25
        next_pc = pc+4
        value = None
        if op == 0x17:
            value = pc + signed(w&0xfffff000,32)
        elif op == 0x13 and f3 == 0:
            value = r[a] + signed(w>>20,12)
        elif op == 0x33 and f3 == 0 and f7 in (0,0x20):
            value = r[a]+r[b] if f7 == 0 else r[a]-r[b]
        elif op == 0x03 and f3 == 3:
            value = read((r[a]+signed(w>>20,12))&MASK, 8)
        elif op == 0x23 and f3 == 3:
            store((r[a]+signed((f7<<5)|dst,12))&MASK, r[b])
        elif op == 0x63 and f3 == 1:
            delta = ((w>>31)<<12) | (((w>>7)&1)<<11) | (((w>>25)&63)<<5) | (((w>>8)&15)<<1)
            if r[a] != r[b]:
                next_pc = pc + signed(delta,13)
        elif w == 0x00000073 and r[17] == 64 and r[10] == 1:
            if r[12] != 48:
                raise ValueError("unexpected write length")
            output += bytes(memory[r[11]+i] for i in range(r[12]))
            value, dst = r[12], 10
        elif w == 0x00000073 and r[17] == 93 and r[10] == 0:
            return output, pcs
        else:
            raise ValueError(f"unsupported instruction {w:08x} at {pc:08x}")
        if value is not None and dst:
            r[dst] = value & MASK
        pc = next_pc & MASK
    raise ValueError("fuel exhausted")
