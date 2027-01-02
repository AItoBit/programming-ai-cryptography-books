"""Divide tasks, rotating the recipients of the extra tasks."""

def distribute(total, seats, offset=0):
    if (type(total) is not int or type(seats) is not int or type(offset) is not int
            or total < 0 or seats <= 0 or offset < 0):
        raise ValueError("require nonnegative integers for total and offset, and positive seats")
    quotient, remainder = divmod(total, seats)
    return [quotient + int((i - offset) % seats < remainder) for i in range(seats)]
