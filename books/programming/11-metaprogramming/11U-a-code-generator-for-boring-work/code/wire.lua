local M = {}
local max_payload, max_nat = 4096, 2147483647
local max_wire = 32*(max_payload+6)

function M.record(value, fields)
  assert(type(value)=="table" and getmetatable(value)==nil,"record required")
  local permitted = {}
  for _,key in ipairs(fields) do
    assert(value[key]~=nil,"missing field")
    permitted[key]=true
  end
  for key in pairs(value) do assert(permitted[key],"unexpected field") end
end

function M.input_bytes(data)
  assert(type(data)=="string" and #data<=max_wire,"invalid wire input")
  return data
end

local function pack(raw)
  assert(#raw<=max_payload,"field too long")
  return tostring(#raw)..":"..raw..","
end

local function natural(raw,maximum)
  assert(#raw<=10 and raw:match("^[0-9]+$") and (#raw==1 or raw:sub(1,1)~="0"),
         "noncanonical natural")
  local n = math.tointeger(tonumber(raw))
  assert(n and n<=maximum,"natural out of range")
  return n
end

local function read(data,offset)
  local i = data:sub(offset,offset+4):find(":",1,true)
  assert(i,"missing length separator")
  local sep = offset+i-1
  local n = natural(data:sub(offset,sep-1),max_payload)
  local stop = sep+1+n
  assert(data:sub(stop,stop)==",","truncated field or missing terminator")
  return data:sub(sep+1,stop-1),stop+1
end

function M.put_text(s)
  assert(type(s)=="string" and utf8.len(s),"UTF-8 text required")
  return pack(s)
end

function M.put_nat(n)
  assert(math.type(n)=="integer" and n>=0 and n<=max_nat,"bounded natural required")
  return pack(tostring(n))
end

function M.get_text(data,offset)
  local raw,rest=read(data,offset)
  assert(utf8.len(raw),"invalid UTF-8")
  return raw,rest
end

function M.get_nat(data,offset)
  local raw,rest=read(data,offset)
  return natural(raw,max_nat),rest
end

function M.check_end(data,offset)
  assert(offset==#data+1,"trailing bytes")
end
return M
