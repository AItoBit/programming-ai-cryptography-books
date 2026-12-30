"""Suite A uses directly derived examples near the lower cutoff."""


def examples(task):
    low_x, high_x = task.limits
    return [(low_x - 4, task.low), (low_x - 1, task.low),
            (low_x, task.low), (low_x + 1, task.low + task.scale),
            (high_x - 1, task.high - task.scale)]
