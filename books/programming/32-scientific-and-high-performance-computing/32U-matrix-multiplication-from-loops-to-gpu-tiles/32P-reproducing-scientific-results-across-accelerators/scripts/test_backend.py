"""Run edge cases on a selected compiled backend without changing saved data."""
import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from order_test import compute, F

def test(exe,device):
    with TemporaryDirectory() as tmp:
        path=Path(tmp)
        x=path/"case.f32"
        for i,(h,w) in enumerate([(1,1),(1,255),(256,1),(3,87),(17,15),(257,263)]):
            data=b"".join(F.pack(((j*239017 % 16777199)-8388608)/(1<<23)) for j in range(h*w))
            x.write_bytes(data)
            dest=path/str(i)
            args=[str(exe.resolve()),str(x),str(h),str(w),str(device),"2",str(dest)]
            subprocess.run(args,check=True,capture_output=True,timeout=90)
            if dest.read_bytes()!=compute(data,h,w)[-1]:
                raise ValueError(("mismatch",h,w))
            print("PASS",h,w)
        x.write_bytes(b"short")
        args[-1]=str(path/"bad")
        r=subprocess.run(args,capture_output=True,timeout=30)
        if r.returncode==0 or Path(args[-1]).exists() or b"input length" not in r.stderr:
            raise ValueError("truncated input was not rejected correctly")
        print("PASS truncated input rejected")

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("exe",type=Path)
    p.add_argument("--device",type=int,default=0)
    args=p.parse_args()
    test(args.exe,args.device)
