local codec = require("codec")
local function sample(i)
  return {name=i%3==0 and ("x\0:"..i..",") or ("Zoë-"..i.."🙂"),
    level=i%2~=0 and i or 2147483647,
    address={town=i%2~=0 and "Zürich" or "",postal=i*17}}
end
local function hex(blob)
  return (blob:gsub(".",function(c) return ("%02x"):format(c:byte()) end))
end
for i=0,127 do
  local value=sample(i)
  local wire=codec.encode_Contact(value)
  local decoded=codec.decode_Contact(wire)
  assert(decoded.name==value.name and decoded.level==value.level)
  assert(decoded.address.town==value.address.town and decoded.address.postal==value.address.postal)
  assert(codec.encode_Contact(decoded)==wire)
  print(i..","..hex(wire))
end
local valid=codec.encode_Contact(sample(4))
for _,wire in ipairs({valid:sub(1,-2),valid.."x","01:a,1:0,0:,1:0,","1:\255,1:0,0:,1:0,",
    "1:a,2:00,0:,1:0,","1:a,10:2147483648,0:,1:0,"}) do
  assert(not pcall(codec.decode_Contact,wire))
end
local extra=sample(0)
extra.other=1
assert(not pcall(codec.encode_Contact,extra))
local invalid=sample(0)
invalid.level=true
assert(not pcall(codec.encode_Contact,invalid))
local wide=string.rep("a",4096)
assert(codec.decode_Address(codec.encode_Address({town=wide,postal=0})).town==wide)
assert(not pcall(codec.encode_Address,{town=wide.."a",postal=0}))
