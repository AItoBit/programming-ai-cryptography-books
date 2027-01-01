# Generated from the record schema.
import wire

def encode_Address(value):
    wire.record(value, ('town', 'postal'))
    return b''.join((
        wire.put_text(value['town']),
        wire.put_nat(value['postal']),
    ))

def read_Address(data, offset):
    value = {}
    value['town'], offset = wire.get_text(data, offset)
    value['postal'], offset = wire.get_nat(data, offset)
    return value, offset

def decode_Address(data):
    value, offset = read_Address(wire.input_bytes(data), 0)
    wire.end(data, offset)
    return value

def encode_Contact(value):
    wire.record(value, ('name', 'level', 'address'))
    return b''.join((
        wire.put_text(value['name']),
        wire.put_nat(value['level']),
        encode_Address(value['address']),
    ))

def read_Contact(data, offset):
    value = {}
    value['name'], offset = wire.get_text(data, offset)
    value['level'], offset = wire.get_nat(data, offset)
    value['address'], offset = read_Address(data, offset)
    return value, offset

def decode_Contact(data):
    value, offset = read_Contact(wire.input_bytes(data), 0)
    wire.end(data, offset)
    return value

