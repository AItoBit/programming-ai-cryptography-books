MAX_PAYLOAD = 4096
MAX_WIRE = 32 * (MAX_PAYLOAD + 6)
MAX_NAT = (1 << 31) - 1

def record(value, fields):
    if type(value) is not dict or set(value) != set(fields):
        raise ValueError("wrong record fields")

def input_bytes(data):
    if type(data) is not bytes or len(data)>MAX_WIRE:
        raise ValueError("invalid wire input")
    return data

def pack(payload):
    if len(payload)>MAX_PAYLOAD:
        raise ValueError("field too long")
    return str(len(payload)).encode("ascii")+b":"+payload+b","

def read(data, offset):
    sep=data.find(b":",offset,offset+5)
    prefix=data[offset:sep] if sep!=-1 else b""
    length=natural(prefix,MAX_PAYLOAD)
    start=sep+1
    stop=start+length
    if stop>=len(data) or data[stop]!=44:
        raise ValueError("truncated field or missing terminator")
    return data[start:stop],stop+1

def natural(raw, maximum):
    if not raw.isdigit() or len(raw)>10 or (len(raw)>1 and raw[0]==48):
        raise ValueError("noncanonical natural")
    n=int(raw)
    if n>maximum:
        raise ValueError("natural out of range")
    return n

def put_text(s):
    if type(s) is not str:
        raise ValueError("text required")
    return pack(s.encode("utf-8"))

def put_nat(n):
    if type(n) is not int or not 0<=n<=MAX_NAT:
        raise ValueError("bounded natural required")
    return pack(str(n).encode("ascii"))

def get_text(data, offset):
    raw, rest=read(data,offset)
    return raw.decode("utf-8"),rest

def get_nat(data, offset):
    raw, rest=read(data,offset)
    return natural(raw,MAX_NAT),rest

def end(data, offset):
    if offset!=len(data):
        raise ValueError("trailing bytes")
