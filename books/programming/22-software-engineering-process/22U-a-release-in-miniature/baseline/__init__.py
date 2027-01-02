"""Closed integer intervals."""

def clamp(value: int, low: int, high: int) -> int:
    """Return value restricted to the inclusive bounds."""
    if low > high:
        raise ValueError("reversed interval")
    if value < low:
        return low
    return min(value, high)
