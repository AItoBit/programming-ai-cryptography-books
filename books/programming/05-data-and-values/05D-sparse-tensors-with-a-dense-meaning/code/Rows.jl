module SparseRows

export Rows, encode, decode, validate, payloadbytes

struct Rows{T<:Integer}
    nrows::Int
    ncols::Int
    ptr::Vector{Int}
    col::Vector{Int}
    val::Vector{T}
end

function validate(x::Rows)
    x.nrows >= 0 && x.ncols >= 0 || throw(ArgumentError("negative dimensions"))
    length(x.ptr) == x.nrows+1 || throw(ArgumentError("wrong pointer count"))
    length(x.col) == length(x.val) || throw(ArgumentError("column/value mismatch"))
    x.ptr[1] == 1 && x.ptr[end] == length(x.col)+1 || throw(ArgumentError("wrong first or final pointer"))
    for row in 1:x.nrows
        first, after = x.ptr[row], x.ptr[row+1]
        1 <= first <= after <= length(x.col)+1 || throw(ArgumentError("invalid row interval"))
        previous = 0
        for p in first:after-1
            previous < x.col[p] <= x.ncols || throw(ArgumentError("unsorted, repeated or out-of-range column"))
            !iszero(x.val[p]) || throw(ArgumentError("explicit zero"))
            previous = x.col[p]
        end
    end
    return x
end

function encode(a::AbstractMatrix{T}) where {T<:Integer}
    Base.require_one_based_indexing(a)
    nrows, ncols = size(a)
    ptr, col, val = Int[1], Int[], T[]
    for row in 1:nrows
        for c in 1:ncols
            v = a[row,c]
            if !iszero(v)
                push!(col,c)
                push!(val,v)
            end
        end
        push!(ptr,length(col)+1)
    end
    return Rows(nrows,ncols,ptr,col,val)
end

function decode(x::Rows{T}) where {T<:Integer}
    validate(x)
    result = zeros(T,x.nrows,x.ncols)
    for row in 1:x.nrows
        for p in x.ptr[row]:x.ptr[row+1]-1
            result[row,x.col[p]] = x.val[p]
        end
    end
    return result
end

function payloadbytes(x::Rows{T}) where {T}
    isbitstype(T) || throw(ArgumentError("payload bytes require a fixed-width bits type"))
    return sizeof(Int)*(length(x.ptr)+length(x.col)) + sizeof(T)*length(x.val)
end

end

