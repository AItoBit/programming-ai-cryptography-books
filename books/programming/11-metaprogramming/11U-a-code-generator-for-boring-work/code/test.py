import codec

def sample(i):
    return {"name": f"Zoë-{i}🙂" if i%3 else f"x\0:{i},",
            "level": i if i%2 else 2147483647,
            "address": {"town": "Zürich" if i%2 else "", "postal": i*17}}

def oracle(value):
    a=value["address"]
    chunks=[value["name"],str(value["level"]),a["town"],str(a["postal"])]
    out=bytearray()
    for chunk in chunks:
        data=chunk.encode("utf-8")
        out.extend(("%d:"%len(data)).encode("ascii")+data+b",")
    return bytes(out)

def must_reject(fn, subject):
    try:
        fn(subject)
    except (TypeError, ValueError):
        return
    raise AssertionError("invalid input accepted")

for i in range(128):
    value=sample(i)
    wire=codec.encode_Contact(value)
    assert wire==oracle(value)
    assert codec.decode_Contact(wire)==value
    print(f"{i},{wire.hex()}")
valid=codec.encode_Contact(sample(4))
for wire in (valid[:-1],valid+b"x",b"01:a,1:0,0:,1:0,",b"1:\xff,1:0,0:,1:0,",
             b"1:a,2:00,0:,1:0,",b"1:a,10:2147483648,0:,1:0,"):
    must_reject(codec.decode_Contact,wire)
must_reject(codec.encode_Contact,{**sample(0),"other":1})
must_reject(codec.encode_Contact,{**sample(0),"level":True})
assert codec.decode_Address(codec.encode_Address({"town":"a"*4096,"postal":0}))=={"town":"a"*4096,"postal":0}
must_reject(codec.encode_Address,{"town":"a"*4097,"postal":0})
