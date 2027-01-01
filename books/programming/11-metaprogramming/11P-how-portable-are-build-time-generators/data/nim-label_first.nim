import macros, strutils
proc putId(n: int): string =
  if n < 0 or n > 65535: raise newException(ValueError, "id range")
  result = $chr(n div 256) & $chr(n mod 256)
proc putText(s: string): string =
  if s.len > 16: raise newException(ValueError, "label width")
  for c in s:
    if ord(c) > 127: raise newException(ValueError, "label ASCII")
  result = $chr(s.len) & s

macro serializer(spec: static[string]): untyped =
  let expression = case spec
    of "id:u16,label:text": "putId(id) & putText(label)"
    of "label:text,id:u16": "putText(label) & putId(id)"
    else:
      error("unsupported schema")
      ""
  result = parseStmt("proc encode(id: int; label: string): string =\n  " & expression)

serializer("label:text,id:u16")

proc mustReject(n:int, s:string) =
  var rejected = false
  try: discard encode(n,s)
  except ValueError: rejected = true
  doAssert rejected

echo "build=1"
for n in [0,1,255,256,65535]:
  for s in ["","A","Hello,:","zz"]:
    var hex = ""
    for c in encode(n,s): hex.add(toHex(ord(c),2).toLowerAscii)
    echo n, ",", s.len, ",", hex
mustReject(-1,"A")
mustReject(65536,"A")
mustReject(0,"abcdefghijklmnopq")
mustReject(1,"é")
