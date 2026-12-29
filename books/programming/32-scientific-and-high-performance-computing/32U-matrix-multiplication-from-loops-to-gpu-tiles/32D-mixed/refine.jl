# 32D. Julia Base, no package dependencies. Run with --math-mode=ieee.
const N = 16
const POWERS = (0, 4, 8, 12, 16, 18, 20, 22, 24, 25, 30, 46)
const MAX_STEPS = 8
const RESIDUAL_BUDGET = 1e-12
const FORWARD_BUDGET = 1e-9

function system(p)
    tau = ldexp(1.0, -p)
    alpha = (1.0 - tau) / N
    A = [(i == j ? 1.0 : 0.0) - alpha for i in 1:N, j in 1:N]
    v = [isodd(i) ? 1.0 : -1.0 for i in 1:N]
    return A, v .+ tau, v
end

# In-place scalar operations on a private copy. Earliest row breaks pivot ties.
function factor(A)
    lu = copy(A)
    perm = collect(1:size(A, 1))
    n = length(perm)
    for k in 1:n
        r = k
        for i in k+1:n
            if abs(lu[i,k]) > abs(lu[r,k])
                r = i
            end
        end
        iszero(lu[r,k]) && return nothing
        if r != k
            perm[r], perm[k] = perm[k], perm[r]
            for j in 1:n
                lu[r,j], lu[k,j] = lu[k,j], lu[r,j]
            end
        end
        for i in k+1:n
            lu[i,k] /= lu[k,k]
            for j in k+1:n
                lu[i,j] -= lu[i,k] * lu[k,j]
            end
        end
    end
    return lu, perm
end

function solve(F, b)
    lu, perm = F
    n = length(b)
    x = b[perm]
    for i in 1:n
        for j in 1:i-1
            x[i] -= lu[i,j]*x[j]
        end
    end
    for i in n:-1:1
        for j in i+1:n
            x[i] -= lu[i,j]*x[j]
        end
        x[i] /= lu[i,i]
    end
    return x
end

# Keep the j loop in increasing order. No BLAS, reassociation or fast math.
function residual(A, b, x)
    r = similar(b)
    for i in eachindex(b)
        s = zero(eltype(b))
        for j in eachindex(x)
            s += A[i,j]*x[j]
        end
        r[i] = b[i] - s
    end
    return r
end

norm2(x) = sqrt(sum(t -> t*t, x))

function oracle(A, b, v)
    M = BigFloat.(A)
    rhs = BigFloat.(b)
    ref = solve(factor(M), rhs)
    known = BigFloat.(v .+ 1.0)
    # Check the formula on the actual binary64 inputs, including p = 46.
    @assert all(iszero, residual(M, rhs, known))
    @assert norm2(ref-known) / norm2(known) < big"1e-55"
    return M, rhs, known
end

function assess(reference, x)
    M, b, target = reference
    z = BigFloat.(x)
    rr = norm2(residual(M,b,z)) / norm2(b)
    fe = norm2(z-target) / norm2(target)
    return Float64(rr), Float64(fe)
end

csv(io, values...) = println(io, join(values, ','))

function trajectory(trace, vectors, p, F, A, b, ref, T)
    M, rhs = T.(A), T.(b)
    x = T.(solve(F, Float32.(b)))
    first = assess(ref,x)
    label = T == Float32 ? "low" : "mixed"
    history = typeof(x)[]
    for step in 0:MAX_STEPS
        @assert all(isfinite, x)
        rr, fe = assess(ref,x)
        r = residual(M,rhs,x)
        csv(trace,p,label,step,Float64(norm2(r)/norm2(rhs)),rr,fe)
        if T == Float64
            for i in 1:N
                csv(vectors,p,step,i,x[i],r[i])
            end
        end
        # A laboratory acceptance test uses the oracle. The iteration itself
        # only uses the finite-precision residual and the cached FP32 factors.
        if rr <= RESIDUAL_BUDGET && fe <= FORWARD_BUDGET
            return first, (rr,fe), step, "budget"
        elseif step == MAX_STEPS
            return first, (rr,fe), step, "step_limit"
        elseif all(iszero, r)
            return first, (rr,fe), step, "zero_working_residual"
        end
        d = solve(F, Float32.(r))
        next = x .+ T.(d)
        if next == x
            return first, (rr,fe), step, "unchanged"
        elseif any(y -> y == next, history)
            return first, (rr,fe), step, "cycle"
        end
        push!(history,x)
        x = next
    end
    error("unreachable")
end

function experiment(out)
    @assert precision(BigFloat) == 256
    @assert solve(factor(Float32[0 1; 2 1]), Float32[3,7]) == Float32[2,3]
    @assert isnothing(factor(Float32[1 2; 2 4]))
    mkdir(out)
    open(joinpath(out, "summary.csv"),"w") do summary
        open(joinpath(out, "trace.csv"),"w") do trace
            open(joinpath(out, "vectors.csv"),"w") do vectors
                println(summary, "p,kappa2,lambda32,initial_residual,initial_error,low_steps,low_residual,low_error,low_stop,mixed_steps,mixed_residual,mixed_error,mixed_stop")
                println(trace, "p,method,step,working_residual,audit_residual,forward_error")
                println(vectors, "p,step,row,x,residual64")
                for p in POWERS
                    A, b, v = system(p)
                    ref = oracle(A,b,v)
                    Af = Float32.(A)
                    # Exact eigenvalue of the stored FP32 matrix in the ones
                    # direction. Binary64 exactly represents this dyadic sum.
                    small = Float64(Af[1,1]) + (N-1)*Float64(Af[1,2])
                    @assert iszero(small) == (p >= 25)
                    if iszero(small)
                        csv(summary,p,1<<p,small,"","","","","","rank_loss","","","","rank_loss")
                        continue
                    end
                    F = factor(Af)
                    @assert !isnothing(F)
                    a0, low, ls, lt = trajectory(trace,vectors,p,F,A,b,ref,Float32)
                    b0, mixed, ms, mt = trajectory(trace,vectors,p,F,A,b,ref,Float64)
                    @assert a0 == b0
                    if p == 12
                        @assert mt == "budget" && mixed[2] < a0[2]
                    end
                    csv(summary,p,1<<p,small,a0...,ls,low...,lt,ms,mixed...,mt)
                end
            end
        end
    end
    # Independently chosen approximate solution, not an LU output.
    open(joinpath(out, "probe.csv"),"w") do io
        println(io,"p,kappa2,residual,error,passes_residual,passes_error")
        for p in (12,24,46)
            A,b,v = system(p)
            rr, fe = assess(oracle(A,b,v),v)
            tau = ldexp(1.0,-p)
            @assert isapprox(rr,tau/sqrt(1+tau*tau), rtol=3e-16)
            @assert isapprox(fe,1/sqrt(2.0), rtol=3e-16)
            if p == 46
                @assert rr < RESIDUAL_BUDGET && fe > FORWARD_BUDGET
            end
            csv(io,p,1<<p,rr,fe,rr<=RESIDUAL_BUDGET,fe<=FORWARD_BUDGET)
        end
    end
    println("Julia ",VERSION,", MPFR ",Base.MPFR.version(),", ",precision(BigFloat)," bits")
    println("Host ",Sys.KERNEL," ",Sys.ARCH,", Julia threads ",Threads.nthreads())
    println("PASS: pivot swap, singular factor, exact solution, 256-bit oracle, ",
            "matched starts, refinement, rank loss and residual counterexample")
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS)==1 || error("usage: julia refine.jl NEW_OUTPUT_DIRECTORY")
    setprecision(BigFloat,256) do
        experiment(ARGS[1])
    end
end
