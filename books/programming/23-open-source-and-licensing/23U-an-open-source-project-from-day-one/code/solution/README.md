# FairShare

FairShare distributes identical tasks to numbered seats. An optional
nonnegative offset rotates the starting recipient of extra tasks.

    python -B . 11 4
    3,3,3,2
    python -B . 11 4 --offset 3
    3,3,2,3

See [fairshare.py](fairshare.py), the [contribution guide](CONTRIBUTING.md),
and the [MIT License](LICENSE).
