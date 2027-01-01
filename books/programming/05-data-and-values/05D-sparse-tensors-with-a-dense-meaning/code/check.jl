include("Rows.jl")
using .SparseRows
using Test, Random, SparseArrays

signature(x) = (x.nrows,x.ncols,x.ptr,x.col,x.val)
function check(a)
    csr=encode(a)
    @test decode(csr)==a
    @test signature(encode(decode(csr)))==signature(csr)
    oracle=sparse(a)
    @test nnz(oracle)==length(csr.val)
    @test Matrix(oracle)==decode(csr)
    for row in 1:size(a,1)
        expected=findall(!iszero,a[row,:])
        actual=csr.ptr[row]:csr.ptr[row+1]-1
        @test csr.col[actual]==expected
        @test csr.val[actual]==a[row,expected]
    end
    return csr
end

@testset "Round trips, layout and rejection" begin
    matrix=[0 5 0 -3; 0 0 0 0; 7 0 0 0]
    csr=check(matrix)
    @test csr.ptr==[1,3,3,4]
    @test csr.col==[2,4,1]
    @test csr.val==[5,-3,7]
    @test payloadbytes(csr)==80
    @test_throws ArgumentError payloadbytes(encode(fill(big(1),1,1)))
    @test payloadbytes(check(zeros(Int,0,0)))==8
    check(zeros(Int,3,0))
    check(zeros(Int,0,4))
    check(zeros(Int,4,4))
    for broken in (
        Rows(1,3,[1,3],[2,1],[5,6]),
        Rows(1,3,[1,3],[2,2],[5,6]),
        Rows(1,3,[1,2],[0],[5]),
        Rows(1,3,[1,2],[4],[5]),
        Rows(1,3,[1,2],[2],[0]),
        Rows(1,3,[1,2],[2],Int[]),
        Rows(2,3,[1,4,2],[2],[5]),
        Rows(2,3,[1,2],[2],[5]),
        Rows(1,3,[0,2],[2],[5]),
        Rows(-1,3,[1],Int[],Int[])
    )
        @test_throws ArgumentError decode(broken)
    end
    rng=MersenneTwister(5064)
    for r in 0:6,c in 0:8,trial in 1:4
        a=rand(rng,(-2,0,0,0,3),r,c)
        check(a)
    end
end

function storage(io)
    rng=MersenneTwister(20270101)
    println(io,"rows,columns,target_percent,nonzeros,csr_payload_bytes,dense_payload_bytes,csr_summarysize_bytes,dense_summarysize_bytes,csc_summarysize_bytes")
    for width in (64,256), pct in (0,1,5,20,50,100)
        dense=zeros(Int,16,width)
        k=round(Int,length(dense)*pct/100)
        for j in randperm(rng,length(dense))[1:k]
            dense[j]=iseven(j) ? 3 : -2
        end
        csr=encode(dense)
        csc=sparse(dense)
        @assert decode(csr)==dense && Matrix(csc)==dense && nnz(csc)==k
        println(io,join((16,width,pct,k,payloadbytes(csr),sizeof(dense),
                        Base.summarysize(csr),Base.summarysize(dense),Base.summarysize(csc)),","))
    end
end

if !isempty(ARGS)
    open(storage,ARGS[1],"w")
end

