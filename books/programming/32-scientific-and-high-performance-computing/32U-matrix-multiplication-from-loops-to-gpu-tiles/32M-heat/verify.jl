# Independent closed-form checks and critical-rank timing statistics.
using SHA, Printf

function times(dir)
    lines=readlines(joinpath(dir,"rank_times.csv"))
    @assert lines[1]=="n,p,trial,rank,compute_ms,exchange_ms,total_ms"
    triplets=Dict{Tuple{Int,Int,Int},Vector{Float64}}()
    for line in lines[2:end]
        v=split(line,",")
        n,p,t,id=parse.(Int,v[1:4])
        a,b,c=parse.(Float64,v[5:end])
        @assert n==128 && p in (0,1,2,4) && 1<=t<=9 && 0<=id<max(1,p)
        @assert all(isfinite,(a,b,c)) && a>=0 && b>=0 && c>0 && abs(a+b-c)<1e-8
        @assert p>1 || b==0
        @assert !haskey(triplets,(p,t,id))
        triplets[p,t,id]=[a,b,c]
    end
    @assert length(triplets)==72
    summary=IOBuffer()
    println(summary,"n,p,trials,median_trial,rank,compute_ms,exchange_ms,total_median_ms,total_q1_ms,total_q3_ms,compute_median_ms,exchange_median_ms,messages,bytes")
    for p in (0,1,2,4)
        samples=zeros(9,3)
        ids=zeros(Int,9)
        for trial=1:9
            rows=[triplets[p,trial,r] for r=0:max(p,1)-1]
            ids[trial]=argmax(last.(rows))-1
            samples[trial,:]=rows[ids[trial]+1]
        end
        ordered=sort(samples,dims=1)
        k=sortperm(samples[:,3])[5]
        sends=2*max(p-1,0)*1024
        @printf(summary,"128,%d,9,%d,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%d,%d\n",
            p,k,ids[k],samples[k,1],samples[k,2],samples[k,3],ordered[3,3],
            ordered[7,3],ordered[5,1],ordered[5,2],sends,sends*127*8)
    end
    return String(take!(summary))
end

function check_field(file,n)
    @assert ENDIAN_BOM==0x04030201
    # Fortran and Julia both store the first subscript contiguously.
    u=reshape(reinterpret(Float64,read(file)),n+1,n+1)
    @assert all(isfinite,u)
    @assert all(iszero,u[[1,end],:]) && all(iszero,u[:,[1,end]])
    exact=exp(-(pi*pi)/64)
    discrete=cospi(1/(2*n))^(2*div(n^2,16))
    maxerr=l2=defect=0.0
    for j in 0:n, i in 0:n
        shape=sinpi(i/n)*sinpi(j/n)
        err=abs(u[i+1,j+1]-exact*shape)
        maxerr=max(maxerr,err)
        l2+=err^2
        defect=max(defect,abs(u[i+1,j+1]-discrete*shape))
    end
    @assert defect<2e-12
    return maxerr,sqrt(l2)/n,defect
end

function main(dir)
    header=readlines(joinpath(dir,"fields.csv"))
    @assert header[1]=="n,p,sha256"
    signatures=Dict{Tuple{Int,Int},String}()
    for line in header[2:end]
        ns,ps,sig=split(line,",")
        key=(parse(Int,ns),parse(Int,ps))
        @assert !haskey(signatures,key) && occursin(r"^[0-9a-f]{64}$",sig)
        signatures[key]=sig
    end
    @assert length(signatures)==14
    report=IOBuffer()
    println(report,"n,steps,max_error,grid_l2_error,order_inf,discrete_max_defect")
    old=0.0
    for n in (4,20,32,64,128,256)
        ps=n in (4,20) ? (0,3) : (n==128 ? (0,1,2,4) : (0,4))
        @assert all(signatures[n,p]==signatures[n,0] for p in ps)
        file=joinpath(dir,"n$n.bin")
        @assert bytes2hex(sha256(read(file)))==signatures[n,0]
        maxerr,l2,defect=check_field(file,n)
        if n>=32
            rate=old==0 ? "" : @sprintf("%.6f",log2(old/maxerr))
            if old>0
                @assert 1.98<log2(old/maxerr)<2.02
            end
            @printf(report,"%d,%d,%.12e,%.12e,%s,%.6e\n",n,div(n^2,16),maxerr,l2,rate,defect)
            old=maxerr
        end
    end
    return String(take!(report))
end

length(ARGS)==1 || error("usage: julia verify.jl RUN_DIRECTORY")
dir=ARGS[1]
for (file,content) in (("errors.csv",main(dir)),("timing.csv",times(dir)))
    path=joinpath(dir,file)
    if isfile(path)
        @assert read(path,String)==content
    else
        write(path,content)
    end
    print(content)
end
