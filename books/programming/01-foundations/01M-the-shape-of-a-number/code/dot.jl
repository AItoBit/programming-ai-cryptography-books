# Compare four binary64 accumulation orders against a 4,608-bit MPFR reference.
const LIMIT = 64

function frombits(field)
    occursin(r"^[0-9a-f]{16}$", field) || error("expected 16 lowercase hexadecimal digits")
    v = reinterpret(Float64, parse(UInt64, field; base=16))
    isfinite(v) || error("nonfinite input")
    return v
end

function linear(values)
    total = 0.0
    for x in values
        total += x
    end
    return total
end

function pairwise(values, first=firstindex(values), last=lastindex(values))
    first == last && return values[first]
    cut = first + (last - first + 1) ÷ 2
    return pairwise(values, first, cut-1) + pairwise(values, cut, last)
end

function neumaier(values)
    total = correction = 0.0
    for x in values
        next = total + x
        correction += abs(total) >= abs(x) ? (total - next) + x : (x - next) + total
        total = next
    end
    return total + correction
end

function fraction(value)
    p = Rational{BigInt}(value)
    return denominator(p) == 1 ? string(numerator(p)) : string(numerator(p), "/", denominator(p))
end

function evaluate(name, xs, ys)
    products = xs .* ys
    all(isfinite, products) || error("product overflow")
    exact = foldl(+, (BigFloat(x)*BigFloat(y) for (x,y) in zip(xs,ys)); init=BigFloat(0))
    rounded = foldl(+, BigFloat.(products); init=BigFloat(0))
    results = (linear(products), linear(Iterators.reverse(products)), pairwise(products),
               neumaier(products))
    for (method, value) in zip(("forward", "reverse", "pairwise", "neumaier"), results)
        isfinite(value) || error("accumulation overflow or invalid result")
        raw = string(reinterpret(UInt64, value); base=16, pad=16)
        error_value = abs(BigFloat(value) - exact)
        println(join((name, method, raw, fraction(exact), fraction(rounded), fraction(error_value)), ","))
    end
end

function runlab(path)
    name = ""
    xs = Float64[]
    ys = Float64[]
    println("case,method,result_bits,exact_dot,exact_sum_of_rounded_products,absolute_error")
    setprecision(BigFloat, 4608) do
        for line in eachline(path)
            fields = split(line)
            length(fields) == 3 || error("expected a name and two binary64 words")
            label, a, b = fields
            occursin(r"^[a-z0-9-]{1,48}$", label) || error("invalid case name")
            if label != name
                isempty(xs) || evaluate(name, xs, ys)
                empty!(xs)
                empty!(ys)
                name = label
            end
            length(xs) < LIMIT || error("case exceeds 64 terms")
            push!(xs, frombits(a))
            push!(ys, frombits(b))
        end
        isempty(xs) && error("empty input")
        evaluate(name, xs, ys)
    end
end

if ARGS == ["--version"]
    println("Julia ", VERSION, "; MPFR ", Base.MPFR.version(), "; threads=", Threads.nthreads())
else
    length(ARGS) == 1 || error("usage: dot.jl INPUT")
    # The process uses the default Float64 mode and requires preserved subnormals.
    reinterpret(UInt64, nextfloat(0.0) + nextfloat(0.0)) == 2 || error("subnormals unavailable")
    runlab(ARGS[1])
end
