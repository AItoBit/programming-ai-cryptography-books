"""Executable solutions to the three exercises. No MPI dependency."""
from math import isclose

def monitor_fraction(p, k, depth, period=8):
    assert p > 1 and k % period == 0 and period % depth == 0
    step = 2*(p-1)*(k//depth)
    check = 2*(p-1)*(k//period)
    return step, check, check, step/(step+2*check)

def costs(alpha_us, ns_per_cell, width, height):
    return {s: alpha_us/s + (s-1)*width*ns_per_cell/1000
            for s in (1,2,4,8) if s<=height}

def comparable(period_a, k_a, period_b, k_b):
    """Necessary when all other inputs, initial state and tolerance match."""
    return (period_a == period_b and k_a == k_b and k_a % period_a == 0)

if __name__ == "__main__":
    ledger = monitor_fraction(4,88,8)
    assert ledger[:3] == (66,66,66) and isclose(ledger[3],1/3)
    print("1. Step, check row, check tree and removable share:",ledger)
    choices = costs(5,1,256,16)
    assert min(choices,key=choices.get)==4 and isclose(choices[4],2.018)
    print("2. Microseconds per iteration above the common cost:",choices)
    assert not comparable(1,81,8,88) and comparable(8,88,8,88)
    print("3. The 81-step and 88-step schedules confound two changes.")
