"""Divide a nonnegative number of identical tasks over ordered seats."""

def distribute(total, seats):
    if type(total) is not int or type(seats) is not int or total < 0 or seats <= 0:
        raise ValueError("total must be nonnegative and seats must be positive integers")
    quotient, remainder = divmod(total, seats)
    return [quotient + int(i < remainder) for i in range(seats)]
