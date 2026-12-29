"""Enclose exact-real checks and compare this run's binary64 outputs."""
from dataclasses import dataclass
from decimal import Context, Decimal, ROUND_CEILING, ROUND_FLOOR, ROUND_HALF_EVEN

import numpy as np

from classifier import centered_gradient, fit, load, loss_and_gradient, mean_loss

DOWN = Context(prec=85, rounding=ROUND_FLOOR)
UP = Context(prec=85, rounding=ROUND_CEILING)
NEAREST = Context(prec=85, rounding=ROUND_HALF_EVEN)
ONE = Decimal(1)


@dataclass(frozen=True)
class Interval:
    lo: Decimal
    hi: Decimal

    def __post_init__(self):
        if not self.lo.is_finite() or not self.hi.is_finite() or self.lo > self.hi:
            raise ValueError("expected ordered, finite endpoints")

    @classmethod
    def point(cls, exact):
        if not isinstance(exact, Decimal):
            exact = Decimal(exact)
        return cls(exact, exact)

    def __add__(self, other):
        return Interval(DOWN.add(self.lo, other.lo), UP.add(self.hi, other.hi))

    def __neg__(self):
        return Interval(self.hi.copy_negate(), self.lo.copy_negate())

    def __sub__(self, other):
        return self + -other

    def scale(self, scalar):
        if scalar < 0:
            return (-self).scale(scalar.copy_negate())
        return Interval(DOWN.multiply(self.lo, scalar), UP.multiply(self.hi, scalar))

    def divide(self, denominator):
        if denominator <= 0:
            raise ValueError("expected a positive divisor")
        return Interval(DOWN.divide(self.lo, denominator), UP.divide(self.hi, denominator))

    def inverse(self):
        if self.lo <= 0:
            raise ValueError("reciprocal needs a strictly positive interval")
        return Interval(DOWN.divide(ONE, self.hi), UP.divide(ONE, self.lo))

    def exp(self):
        return Interval(NEAREST.next_minus(NEAREST.exp(self.lo)),
                        NEAREST.next_plus(NEAREST.exp(self.hi)))

    def log(self):
        if self.lo <= 0:
            raise ValueError("logarithm needs a strictly positive interval")
        return Interval(NEAREST.next_minus(NEAREST.ln(self.lo)),
                        NEAREST.next_plus(NEAREST.ln(self.hi)))

    def magnitude(self):
        return max(self.lo.copy_abs(), self.hi.copy_abs())

    def label(self):
        if self.lo >= 0:
            return 1
        if self.hi < 0:
            return 0
        raise ValueError("score interval crosses the decision boundary")


ZERO = Interval.point(0)
UNIT = Interval.point(1)


def observed(number):
    return Interval.point(Decimal.from_float(float(number)))


def dot(row, weights):
    return sum((w.scale(x) for x, w in zip(row, weights, strict=True)), ZERO)


def loss_and_slope(rows, labels, weights):
    contributions = []
    losses = []
    for row, label in zip(rows, labels, strict=True):
        sign = Decimal(1 - 2 * label)
        margin = dot(row, weights).scale(sign)
        losses.append((UNIT + margin.exp()).log())
        slope = (UNIT + (-margin).exp()).inverse().scale(sign)
        contributions.append(tuple(slope.scale(x) for x in row))
    divisor = Decimal(len(rows))
    return (sum(losses, ZERO).divide(divisor),
            tuple(sum(col, ZERO).divide(divisor) for col in zip(*contributions, strict=True)))


def fixtures(name):
    x, y = load(name)
    rows = [tuple(Decimal.from_float(float(a)) for a in row) for row in x]
    return x, y, rows, tuple(map(int, y))


def certify_training():
    x, y, rows, labels = fixtures("train.csv")
    hx, hy, held, _ = fixtures("test.csv")
    weights = (ZERO,) * x.shape[1]
    bound = Decimal(0)
    for step in range(1, 41):
        _, grad = loss_and_slope(rows, labels, weights)
        weights = tuple(w - g for w, g in zip(weights, grad, strict=True))
        binary = fit(x, y, steps=step)
        bound = max(bound, *((observed(v) - w).magnitude()
                              for v, w in zip(binary, weights, strict=True)))
    scores = tuple(dot(row, weights) for row in held)
    labels = tuple(s.label() for s in scores)
    if labels != tuple(map(int, hy)) or labels != tuple(map(int, hx @ binary >= 0)):
        raise AssertionError("certified scores and observed labels disagree")
    return bound, labels


def certify_gradient_check():
    x, y, rows, labels = fixtures("train.csv")
    h_float = 1e-5
    h = Decimal.from_float(h_float)
    bounds = []
    for w in (np.zeros(3), np.array([0.3, -0.2, 0.4])):
        exact = tuple(observed(v) for v in w)
        _, derivative = loss_and_slope(rows, labels, exact)
        verified = centered_gradient(x, y, w, h_float)
        _, binary_grad = loss_and_gradient(x, y, w)
        for col in range(len(w)):
            shift = np.zeros_like(w)
            shift[col] = h_float
            pos, neg = list(exact), list(exact)
            pos[col] += Interval.point(h)
            neg[col] -= Interval.point(h)
            plus, _ = loss_and_slope(rows, labels, pos)
            minus, _ = loss_and_slope(rows, labels, neg)
            dp = (observed(mean_loss(x, y, w + shift)) - plus).magnitude()
            dm = (observed(mean_loss(x, y, w - shift)) - minus).magnitude()
            bounds.append(((observed(verified[col]) - derivative[col]).magnitude(),
                           (observed(binary_grad[col]) - derivative[col]).magnitude(),
                           dp, dm))
    return tuple(max(column) for column in zip(*bounds, strict=True))


if __name__ == "__main__":
    worst, labels = certify_training()
    finite, analytic, plus, minus = certify_gradient_check()
    print("Certified |NumPy − exact real| over 120 training coordinates <=", worst)
    print("Certified held-out labels:", labels)
    print("Certified |NumPy finite difference − real derivative| <=", finite)
    print("Certified |NumPy analytic gradient − real derivative| <=", analytic)
    print("Certified plus/minus loss evaluation errors <=", plus, minus)
