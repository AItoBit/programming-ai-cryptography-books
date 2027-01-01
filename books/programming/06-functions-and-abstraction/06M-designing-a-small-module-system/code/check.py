import csv
import hashlib
import os
from pathlib import Path
import random
import shlex
import subprocess
import sys

ROOT=Path(__file__).resolve().parent.parent
boundary=1_000_000
def make(box):
    a,b,c,d=box
    return tuple(box) if all(abs(v)<=boundary for v in box) and a<=c and b<=d else None
def show(box):
    return "-" if box is None else ":".join(map(str,box))
def oracle(case):
    left,right=make(case[:4]),make(case[4:8])
    dx,dy,x,y=case[8:]
    if left is None or right is None:
        return "invalid"
    a,b,c,d=left
    e,f,g,h=right
    translated=make([a+dx,b+dy,c+dx,d+dy]) if abs(dx)<=boundary and abs(dy)<=boundary else None
    overlap=(max(a,e),max(b,f),min(c,g),min(d,h))
    overlap=overlap if overlap[0]<overlap[2] and overlap[1]<overlap[3] else None
    return ",".join((show(left),str((c-a)*(d-b)),str(int(a<=x<c and b<=y<d)),
                     show(translated),show(overlap)))
def cases():
    tests=[
        [0,0,3,2,2,1,4,4,1,-1,3,1],
        [0,0,3,2,3,0,5,2,0,0,0,0],
        [0,0,0,3,0,0,5,5,0,0,0,0],
        [4,0,1,3,0,0,5,5,0,0,0,0],
        [-boundary,-boundary,boundary,boundary,0,0,1,1,1,0,0,0],
        [-10,-10,-2,-3,-9,-9,-5,-4,-2,5,-5,-5],
    ]
    r=random.Random(610041)
    for i in range(300):
        data=[r.randint(-50,50) for _ in range(12)]
        if i%7:
            data[0],data[2]=sorted([data[0],data[2]])
            data[1],data[3]=sorted([data[1],data[3]])
        data[4],data[6]=sorted([data[4],data[6]])
        data[5],data[7]=sorted([data[5],data[7]])
        tests.append(data)
    return tests
def main():
    tests=cases()
    raw="".join(" ".join(map(str,x))+"\n" for x in tests)
    expected="".join(oracle(x)+"\n" for x in tests)
    if sys.argv[1:]==["--generate"]:
        (ROOT/"data"/"cases.txt").write_text(raw)
        return
    assert (ROOT/"data"/"cases.txt").read_text()==raw
    for cmd in sys.argv[1:]:
        result=subprocess.check_output(shlex.split(cmd),cwd=ROOT/"code",input=raw,text=True)
        assert result==expected,(cmd, result.splitlines()[:7])
        print(len(tests),"geometry cases matched with both representations")
    (ROOT/"data"/"results.txt").write_text(expected)
    print("Matched trace SHA-256",hashlib.sha256(expected.encode()).hexdigest())
if __name__=="__main__":
    main()

