"""Executable restricted rewrite model and binary32 experiments."""
from enum import Enum
import struct
from typing import Iterable

BOUND = 2**25


class Domain(Enum):
    INTEGER = "integer"
    BINARY32 = "binary32"


class Rule(Enum):
    TILED = "tiled"
    REPEAT_BIAS = "repeat-bias"
    REASSOCIATE = "reassociate"


def eligible(domain: Domain, rule: Rule, width: int) -> bool:
    return domain is Domain.INTEGER and rule is Rule.TILED and width > 0


def tiles(width: int, terms: list[int]) -> list[list[int]]:
    if width <= 0:
        raise ValueError("tile width must be positive")
    return [terms[start:start + width] for start in range(0, len(terms), width)]


def carry_tiles(blocks: Iterable[list[int]], initial: int = 0) -> int:
    carry = initial
    for block in blocks:
        for value in block:
            carry += value
    return carry


def apply_checked(domain: Domain, rule: Rule, width: int,
                  terms: list[int], bias: int) -> int | None:
    if not eligible(domain, rule, width):
        return None
    return carry_tiles(tiles(width, terms)) + bias


def round_binary32_integer(value: int) -> int:
    """Pack to binary32 and reopen it. Endpoint conversion to binary64 is exact."""
    if abs(value) > BOUND:
        raise ValueError("integer outside the two-spacing model")
    return int(struct.unpack(">f", struct.pack(">f", value))[0])


def associate_binary32(a: int, b: int, c: int) -> tuple[int, int]:
    a, b, c = (round_binary32_integer(x) for x in (a, b, c))
    ab = round_binary32_integer(a + b)
    bc = round_binary32_integer(b + c)
    return round_binary32_integer(ab + c), round_binary32_integer(a + bc)
