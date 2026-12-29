"""Logistic regression with two features and an intercept."""
from pathlib import Path
import numpy as np

DATA = Path(__file__).resolve().parents[1] / "data"


def load(name):
    rows = np.loadtxt(DATA / name, delimiter=",", skiprows=1, ndmin=2)
    if rows.shape[1] != 3 or len(rows) == 0 or not np.isfinite(rows).all():
        raise ValueError("expected finite x1, x2, label rows")
    y = rows[:, 2]
    if not np.isin(y, (0, 1)).all():
        raise ValueError("expected binary labels")
    return np.column_stack((rows[:, :2], np.ones(len(rows)))), y


def sigmoid(z):
    return np.exp(-np.logaddexp(0.0, -z))


def mean_loss(x, y, weights):
    return float(np.logaddexp(0.0, (1 - 2 * y) * (x @ weights)).mean())


def loss_and_gradient(x, y, weights):
    signs = 1 - 2 * y
    wrong_margin = signs * (x @ weights)
    loss = np.logaddexp(0.0, wrong_margin).mean()
    gradient = x.T @ (signs * sigmoid(wrong_margin)) / len(y)
    return float(loss), gradient


def centered_gradient(x, y, weights, h=1e-5):
    estimate = np.empty_like(weights, dtype=float)
    for column in range(len(weights)):
        shift = np.zeros_like(estimate)
        shift[column] = h
        above = mean_loss(x, y, weights + shift)
        below = mean_loss(x, y, weights - shift)
        estimate[column] = (above - below) / (2 * h)
    return estimate


def fit(x, y, steps=40, rate=1.0):
    weights = np.zeros(x.shape[1])
    for _ in range(steps):
        _, gradient = loss_and_gradient(x, y, weights)
        weights -= rate * gradient
    return weights


def predict(x, weights):
    return (x @ weights >= 0).astype(int)


def main():
    train_x, train_y = load("train.csv")
    test_x, test_y = load("test.csv")
    origin = np.zeros(train_x.shape[1])
    initial, gradient = loss_and_gradient(train_x, train_y, origin)
    print("origin gradient:", gradient)
    print("centered difference:", centered_gradient(train_x, train_y, origin))
    weights = fit(train_x, train_y)
    final, _ = loss_and_gradient(train_x, train_y, weights)
    print(f"training loss: {initial:.9f} -> {final:.9f}")
    for point, score, got, expected in zip(test_x, test_x @ weights,
                                            predict(test_x, weights), test_y):
        print(f"{point[:2]}  {score:+.6f}  predicted={got}  label={int(expected)}")


if __name__ == "__main__":
    main()
