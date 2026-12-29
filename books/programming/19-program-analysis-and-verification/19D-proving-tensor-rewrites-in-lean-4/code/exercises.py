"""Runnable worked solutions for the four 19D exercises."""
import json
from pathlib import Path

from rewrites import Domain, Rule, apply_checked, associate_binary32, carry_tiles, eligible, tiles

DATA = Path(__file__).resolve().parents[1] / "data" / "examples.json"
EXAMPLES = json.loads(DATA.read_text(encoding="utf-8"))


def short_final_tile(data=EXAMPLES["short_tile"]):
    width, terms, bias = (data[k] for k in ("width", "terms", "bias"))
    blocks = tiles(width, terms)
    assert blocks == data["tiles"]
    assert [value for block in blocks for value in block] == terms
    total = apply_checked(Domain.INTEGER, Rule.TILED, width, terms, bias)
    assert total == data["total"] == sum(terms) + bias
    return blocks, total


def carry_with_initial(data=EXAMPLES["carry"]):
    blocks = tiles(data["width"], data["terms"])
    via_blocks = carry_tiles(blocks, data["initial"])
    assert via_blocks == data["total"] == sum(data["terms"], data["initial"])
    return via_blocks


def repeated_bias_counterexample(data=EXAMPLES["invalid_bias"]):
    products = [x * column[0] for x, column in zip(data["a"][0], data["b"], strict=True)]
    bias = data["bias"]
    epilogue = sum(products) + bias
    # Diagnostic expression for this proof witness. The evaluator has no such rule.
    invalid = sum((product + bias) for product in products)
    rejected = apply_checked(Domain.INTEGER, Rule.REPEAT_BIAS, 2, products, bias)
    assert (epilogue, invalid) == (data["epilogue"], data["invalid"])
    assert invalid - epilogue == (len(products) - 1) * bias and rejected is None
    return epilogue, invalid, "rejected"


def float_reassociation(data=EXAMPLES["binary32"]):
    left, right = associate_binary32(*data["operands"])
    assert (left, right) == (data["left"], data["right"])
    assert not eligible(Domain.BINARY32, Rule.REASSOCIATE, 2)
    return left, right, "rejected"


if __name__ == "__main__":
    for solution in (short_final_tile, carry_with_initial, repeated_bias_counterexample,
                     float_reassociation):
        print(f"{solution.__name__}: {solution()}")
