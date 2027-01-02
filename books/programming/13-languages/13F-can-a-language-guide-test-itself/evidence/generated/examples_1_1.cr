def ratio(a : Int32, b : Int32, mode : Int32) : String
  return mode == 2 ? "0" : "undefined" if b == 0
  x = a.abs
  y = b.abs
  q = x // y
  opposite = (a < 0) != (b < 0)
  q += 1 if opposite && mode == 1 && x % y != 0
  (opposite ? -q : q).to_s
end

puts "positive" + "\t" + ratio(7, 3, 0)
puts "negative" + "\t" + ratio(-7, 3, 0)
puts "negative-divisor" + "\t" + ratio(7, -3, 0)
puts "two-negatives" + "\t" + ratio(-7, -3, 0)
puts "exact" + "\t" + ratio(-6, 3, 0)
puts "zero-numerator" + "\t" + ratio(0, 3, 0)
puts "zero-divisor" + "\t" + ratio(1, 0, 0)
puts "int-bound" + "\t" + ratio(-10000, 7, 0)
