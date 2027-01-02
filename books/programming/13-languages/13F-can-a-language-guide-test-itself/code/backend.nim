proc ratio(a, b, mode: int): string =
  if b == 0:
    return (if mode == 2: "0" else: "undefined")
  let x = abs(a)
  let y = abs(b)
  var q = x div y
  let opposite = (a < 0) != (b < 0)
  if opposite and mode == 1 and x mod y != 0:
    inc q
  result = $(if opposite: -q else: q)
