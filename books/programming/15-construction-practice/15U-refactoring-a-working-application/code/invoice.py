import json
import sys


def number(n, limit):
    if type(n) is not int or not 0 <= n <= limit:
        raise ValueError("bounded integer required")
    return n


def parse(raw):
    if not isinstance(raw, dict) or set(raw) != {"items", "discount_bp", "tax_bp"}:
        raise ValueError("invalid invoice fields")
    if not isinstance(raw["items"], list) or len(raw["items"]) > 50:
        raise ValueError("invalid item list")
    lines = []
    for item in raw["items"]:
        if not isinstance(item, list) or len(item) != 2:
            raise ValueError("invalid line")
        lines.append((number(item[0], 100), number(item[1], 100_000)))
    return lines, number(raw["discount_bp"], 10_000), number(raw["tax_bp"], 10_000)


def result(gross, discount, tax):
    return dict(accepted=True, gross=gross, discount=discount, tax=tax,
                total=gross - discount + tax)


def legacy(lines, discount_bp, tax_bp):
    gross = 0
    for quantity, cents in lines:
        gross += quantity * cents
    discount = (gross * discount_bp + 5_000) // 10_000
    tax = ((gross - discount) * tax_bp + 5_000) // 10_000
    return result(gross, discount, tax)


def gross_cents(lines):
    return sum(quantity * cents for quantity, cents in lines)


def extracted_subtotal(lines, discount_bp, tax_bp):
    gross = gross_cents(lines)
    discount = (gross * discount_bp + 5_000) // 10_000
    tax = ((gross - discount) * tax_bp + 5_000) // 10_000
    return result(gross, discount, tax)


def percentage(amount, basis_points):
    return (amount * basis_points + 5_000) // 10_000


def refactored(lines, discount_bp, tax_bp):
    gross = gross_cents(lines)
    discount = percentage(gross, discount_bp)
    tax = percentage(gross - discount, tax_bp)
    return result(gross, discount, tax)


if __name__ == "__main__":
    fn = {"legacy": legacy, "subtotal": extracted_subtotal, "refactored": refactored}[sys.argv[1]]
    for record in sys.stdin:
        try:
            answer = fn(*parse(json.loads(record)))
        except ValueError:
            answer = {"accepted": False}
        print(json.dumps(answer))
