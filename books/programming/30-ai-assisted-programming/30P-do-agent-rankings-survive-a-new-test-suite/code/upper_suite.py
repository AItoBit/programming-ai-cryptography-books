"""Suite B uses substitutions near the upper cutoff and a sorting oracle."""


def examples(task):
    _, cap = task.limits
    probes = (0, cap * 2, cap + 1, cap, cap - 1)
    return [(x, sorted((task.low, task.high, task.scale * x))[1]) for x in probes]
