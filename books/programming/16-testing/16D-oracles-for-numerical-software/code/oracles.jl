using MPFR_jll

const U = eps(1.0)

function mpfr_round(k, precision)
    setprecision(BigFloat, precision) do
        setrounding(BigFloat, RoundNearest) do
            exact = BigFloat(1) + ldexp(BigFloat(k), -56)
            Float64(exact, RoundNearest)
        end
    end
end

steps(value) = Int((value - 1.0) / U)

function odd_ties(k, clean)
    quotient, remainder = divrem(k, 16)
    if remainder == 8
        return 1.0 + (quotient + Int(iseven(quotient))) * U
    end
    clean
end

function report(path)
    println(stderr, "Julia ", VERSION, ", MPFR ",
        unsafe_string(ccall((:mpfr_get_version, MPFR_jll.libmpfr), Cstring, ())))
    limit = parse(Int, strip(read(path, String)))
    @assert limit == 95
    println("k,mpfr256,mpfr512,clean,truncate,odd,spike")
    for k in 0:limit
        clean = 1.0 + ldexp(Float64(k), -56)
        truncate = 1.0 + div(k, 16) * U
        odd = odd_ties(k, clean)
        spike = k == 24 ? clean + U : clean
        values = (mpfr_round(k, 256), mpfr_round(k, 512), clean, truncate, odd, spike)
        println(join((k, map(steps, values)...), ','))
    end
end

report(only(ARGS))
