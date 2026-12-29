"""Frozen input bytes, exact integer oracle and prescribed binary32 tree."""
from pathlib import Path
import hashlib
import json
import sys
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT/"data"
UNIT = 1 << 23
DEN = 8 * UNIT
CASES = {"positive":(64,64), "mixed":(257,263), "balanced":(513,517)}
CELL_TOL = 2e-7
MASS_TOL = 2e-6
SIGNAL_TOL = 0.01
SEED = 0x32A17E11

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

def generate(name):
    """Use only integer operations before exact conversion by a power of two."""
    h,w = CASES[name]
    n = h*w
    state = SEED
    def values(count):
        nonlocal state
        for _ in range(count):
            state = (1664525*state + 1013904223) % (1<<32)
            yield (state >> 8) - UNIT
    if name=="balanced":
        half = list(values(n//2))
        a = half + [2048] + [-m for m in reversed(half)]
    else:
        a = list(values(n))
        if name=="positive":
            a = [abs(m) for m in a]
    return (np.array(a,dtype=np.float64)/UNIT).astype("<f4").tobytes()

def manifest():
    return {k:dict(rows=h,cols=w,bytes=4*h*w,sha256=sha(generate(k)))
            for k,(h,w) in CASES.items()}

def load(name):
    spec = json.loads((DATA/"manifest.json").read_text())[name]
    raw = (DATA/(name+".f32")).read_bytes()
    if sha(raw)!=spec["sha256"] or len(raw)!=spec["bytes"]:
        raise ValueError("input bytes changed: "+name)
    if (spec["rows"],spec["cols"])!=CASES[name]:
        raise ValueError("incorrect shape")
    return np.frombuffer(raw,dtype="<f4").reshape(CASES[name])

def exact(x):
    """Return field, sum and absolute contribution mass, in units of 2^-26."""
    if not np.isfinite(x).all() or np.max(np.abs(x))>1 or x.size>16000000:
        raise ValueError("invalid input domain")
    q = x.astype(np.float64)*UNIT
    if not np.array_equal(q,np.rint(q)):
        raise ValueError("input not on lattice")
    z = q.astype(np.int64)
    def stencil(a):
        p = np.pad(a,1)
        return 4*a+p[2:,1:-1]+p[:-2,1:-1]+p[1:-1,:-2]+p[1:-1,2:]
    y = stencil(z)
    total = int(y.sum(dtype=np.int64))
    mass = int(stencil(np.abs(z)).sum(dtype=np.int64))
    return y,total,mass

def field32(x):
    p = np.pad(x.astype(np.float32),1)
    a = p[:-2,1:-1]+p[2:,1:-1]
    b = p[1:-1,:-2]+p[1:-1,2:]
    return np.float32(.5)*x+np.float32(.125)*(a+b)

def tree32(y):
    level = np.asarray(y,dtype=np.float32).reshape(-1)
    while True:
        lanes = np.pad(level,(0,-len(level)%256)).reshape(-1,256)
        for step in (128,64,32,16,8,4,2,1):
            lanes[:,:step] = lanes[:,:step]+lanes[:,step:2*step]
        level = lanes[:,0].copy()
        if len(level)==1:
            return level[0]

def expected(x):
    y = field32(x)
    return y.astype("<f4").tobytes()+np.array([tree32(y)],dtype="<f4").tobytes()

def assess(x,raw):
    if len(raw)!=4*(x.size+1):
        raise ValueError("wrong output length")
    got=np.frombuffer(raw,dtype="<f4")
    if not np.isfinite(got).all():
        raise ValueError("nonfinite result")
    y = got[:-1].reshape(x.shape)
    scalar=float(got[-1])
    numerator,tot,mag=exact(x)
    target,scale=tot/DEN,mag/DEN
    diff=y.astype(np.float64)-numerator/DEN
    linf=float(np.max(np.abs(diff)))
    rms=float(np.sqrt(np.mean(diff**2)))
    field_sum=float(y.sum(dtype=np.float64))
    serial=float(np.add.accumulate(y.ravel(),dtype=np.float32)[-1])
    error=abs(scalar-target)
    norm=error/scale if scale else (0. if error==0 else float("inf"))
    return dict(exact_sum=target,observed_sum=scalar,cell_max=linf,cell_rms=rms,
                mass=scale,sum_abs_error=error,mass_error=norm,
                field_delta=field_sum-target,reduction_delta=scalar-field_sum,
                left_sum=serial,left_abs_error=abs(serial-target),
                output_sha256=sha(raw),bit_match=raw==expected(x),
                arithmetic_pass=linf<=CELL_TOL and norm<=MASS_TOL,
                signal_pass=error<=SIGNAL_TOL*abs(target))

def verify_inputs():
    if manifest()!=json.loads((DATA/"manifest.json").read_text()):
        raise ValueError("unexpected generator or manifest change")
    for name in CASES:
        x=load(name)
        if x.tobytes()!=generate(name):
            raise ValueError(name+" disagrees with generator")

if __name__=="__main__":
    if sys.argv[1:]==["--generate"]:
        DATA.mkdir(exist_ok=True)
        paths=[DATA/(k+".f32") for k in CASES]+[DATA/"manifest.json"]
        if any(p.exists() for p in paths):
            raise SystemExit("Generate into a fresh data directory")
        for name in CASES:
            (DATA/(name+".f32")).write_bytes(generate(name))
        (DATA/"manifest.json").write_text(json.dumps(manifest(),indent=2)+"\n",
                                          encoding="ascii",newline="\n")
    elif sys.argv[1:]:
        raise SystemExit("usage: python reference.py [--generate]")
    verify_inputs()
    for name in CASES:
        x=load(name)
        print(name,x.shape,assess(x,expected(x)))
