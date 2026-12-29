"""Worked examples for the three exercises. Python standard library only."""
from order_test import compute,F
from math import ceil
import struct

def impulse(h,w,i,j):
    data=b"".join(F.pack(8. if k==i*w+j else 0.) for k in range(w*h))
    ref,tree,_,_,raw=compute(data,h,w)
    return ref,tree,[x[0] for x in struct.iter_unpack("<f",raw[:-4])]

if __name__=="__main__":
    ref,tree,y=impulse(2,3,0,2)
    assert ref==tree==6 and y==[0,1,4,0,0,1]
    assert impulse(3,3,1,1)[0]==8
    print("Corner and interior totals",ref,8)
    n=513*517
    groups,tail=divmod(n,256)
    assert (groups,tail,ceil(ceil(n/256)/256))==(1036,5,5)
    print("Full blocks, remaining lanes, next pass",groups,tail,5)
    error=16384-12288
    assert error<=5000 and error>16384//100
    print("Relative error",error/16384,"maximum accepted ticks",16384//100)
