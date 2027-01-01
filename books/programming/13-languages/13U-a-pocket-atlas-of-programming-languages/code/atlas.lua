local allowed = {bytes=true, points=true, breaks=true, digits=true, present=true}
if #arg ~= 1 or not allowed[arg[1]] then
  io.stderr:write("usage error\n")
  os.exit(64)
end
local data = assert(io.read("*a"))
local cmd = arg[1]
if cmd == "bytes" then
  print(#data)
elseif cmd == "points" then
  print(assert(utf8.len(data)))
elseif cmd == "breaks" then
  local _, n = data:gsub("\n", "")
  print(n)
elseif cmd == "digits" then
  local _, n = data:gsub("[0-9]", "")
  print(n)
else
  os.exit(#data == 0 and 1 or 0)
end
