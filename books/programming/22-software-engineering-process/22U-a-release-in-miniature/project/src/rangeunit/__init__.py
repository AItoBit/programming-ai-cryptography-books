"""Closed integer intervals."""

def clamp(value: int, low: int, high: int) -> int:
    """Return value restricted to the inclusive bounds."""
    if low > high:
        raise ValueError("reversed interval")
    if value < low:
        return low
    return min(value, high)


def intersection(a: tuple[int, int], b: tuple[int, int]) -> tuple[int, int] | None:
    """Return the common inclusive interval or no intersection."""
    if a[0] > a[1] or b[0] > b[1]:
        raise ValueError("reversed interval")
    lower = max(a[0], b[0])
    upper = min(a[1], b[1])
    return (lower, upper) if lower <= upper else None
