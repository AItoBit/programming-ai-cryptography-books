"""An automated adjudicator which receives no agent ID or suite verdict."""


def first_witness(task, program):
    low, high = task.limits
    for x in range(low - 12, high + 13):
        raw = x * task.scale
        # Count occupied integer steps in the interval as a third oracle.
        expected = task.low + sum(i <= raw for i in range(task.low + 1, task.high + 1))
        observed = program(x)
        if observed != expected:
            return (x, expected, observed)
    return None
