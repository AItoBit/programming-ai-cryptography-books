-- Generated from the record schema.
local wire = require("wire")
local M = {}

function M.encode_Address(value)
  wire.record(value, {'town','postal'})
  return table.concat({
    wire.put_text(value['town']),
    wire.put_nat(value['postal']),
  })
end

function M.read_Address(data, offset)
  local value = {}
  value['town'], offset = wire.get_text(data, offset)
  value['postal'], offset = wire.get_nat(data, offset)
  return value, offset
end

function M.decode_Address(data)
  local value, offset = M.read_Address(wire.input_bytes(data), 1)
  wire.check_end(data, offset)
  return value
end

function M.encode_Contact(value)
  wire.record(value, {'name','level','address'})
  return table.concat({
    wire.put_text(value['name']),
    wire.put_nat(value['level']),
    M.encode_Address(value['address']),
  })
end

function M.read_Contact(data, offset)
  local value = {}
  value['name'], offset = wire.get_text(data, offset)
  value['level'], offset = wire.get_nat(data, offset)
  value['address'], offset = M.read_Address(data, offset)
  return value, offset
end

function M.decode_Contact(data)
  local value, offset = M.read_Contact(wire.input_bytes(data), 1)
  wire.check_end(data, offset)
  return value
end

return M
