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

echo "positive" & "\t" & ratio(7, 3, 1)
echo "negative" & "\t" & ratio(-7, 3, 1)
echo "negative-divisor" & "\t" & ratio(7, -3, 1)
echo "two-negatives" & "\t" & ratio(-7, -3, 1)
echo "exact" & "\t" & ratio(-6, 3, 1)
echo "zero-numerator" & "\t" & ratio(0, 3, 1)
echo "zero-divisor" & "\t" & ratio(1, 0, 1)
echo "int-bound" & "\t" & ratio(-10000, 7, 1)
