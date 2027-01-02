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

echo "positive" & "\t" & ratio(7, 3, 0)
echo "negative" & "\t" & ratio(-7, 3, 0)
echo "negative-divisor" & "\t" & ratio(7, -3, 0)
echo "two-negatives" & "\t" & ratio(-7, -3, 0)
echo "exact" & "\t" & ratio(-6, 3, 0)
echo "zero-numerator" & "\t" & ratio(0, 3, 0)
echo "zero-divisor" & "\t" & ratio(1, 0, 0)
echo "int-bound" & "\t" & ratio(-10000, 7, 0)
