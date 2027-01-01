from bisect import bisect_left
from pathlib import Path
import sys
import time
import tracemalloc

class Sorted:
    def __init__(self, words):
        self.words=sorted(set(words))
    def has(self, key):
        i=bisect_left(self.words,key)
        return i<len(self.words) and self.words[i]==key
    def prefix(self, key):
        return self.words[bisect_left(self.words,key):bisect_left(self.words,key+"{")]

class Hash:
    def __init__(self, words):
        self.words=set(words)
    def has(self, key):
        return key in self.words
    def prefix(self, key):
        return sorted(w for w in self.words if w.startswith(key))

class Trie:
    def __init__(self, words):
        self.root={}
        for word in words:
            node=self.root
            for c in word:
                if c not in node:
                    node[c]={}
                node=node[c]
            node[""]=None
    def seek(self,key):
        node=self.root
        for c in key:
            if c not in node:
                return None
            node=node[c]
        return node
    def has(self,key):
        node=self.seek(key)
        return node is not None and "" in node
    def prefix(self,key):
        root=self.seek(key)
        if root is None:
            return []
        def walk(node,word):
            if "" in node:
                yield word
            for edge in sorted(node):
                if edge:
                    yield from walk(node[edge],word+edge)
        return list(walk(root,key))

def read(path,allow_empty=False):
    with Path(path).open(encoding="ascii",newline="") as stream:
        items=[line.removesuffix("\n") for line in stream]
    if any(not (allow_empty or v) or len(v)>32 or any(c not in "abcdefghijklmnopqrstuvwxyz" for c in v)
           for v in items):
        raise ValueError("expected at most 32 lowercase ASCII letters")
    return items

def main():
    w,q,p,mode,op=sys.argv[1:]
    words,queries,prefixes=read(w),read(q,True),read(p,True)
    factory={"sorted":Sorted,"trie":Trie,"hash":Hash}[mode]
    if op=="check":
        index=factory(words)
        for key in queries:
            print(int(index.has(key)))
        for key in prefixes:
            print("".join(w+"," for w in index.prefix(key)))
    elif op=="bench":
        tracemalloc.start()
        before=tracemalloc.get_traced_memory()[0]
        index=factory(words)
        memory=tracemalloc.get_traced_memory()[0]-before
        tracemalloc.stop()
        for run in range(1,8):
            start=time.perf_counter_ns()
            hits=sum(index.has(key) for key in queries)
            split=time.perf_counter_ns()
            matches=sum(len(index.prefix(key)) for key in prefixes)
            end=time.perf_counter_ns()
            print(f"{mode},{run},{memory},{split-start},{end-split},{hits},{matches}")
    else:
        raise ValueError("expected check or bench")
if __name__=="__main__":
    main()

