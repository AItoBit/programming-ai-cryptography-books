import argparse
import re
from pathlib import Path

TYPE = re.compile(r"[A-Z][A-Za-z0-9]{0,31}")
FIELD = re.compile(r"[a-z][a-z0-9_]{0,31}")

def schema(text):
    definitions = {}
    for line in text.splitlines():
        items = line.split()
        if not 2 <= len(items) <= 9:
            raise ValueError("one to eight fields required")
        record, *columns = items
        if not TYPE.fullmatch(record) or record in definitions:
            raise ValueError("invalid or duplicate record name")
        fields = {}
        for spec in columns:
            name, typ = spec.split(":")
            if not FIELD.fullmatch(name) or name in fields:
                raise ValueError("invalid or duplicate field")
            if typ not in ("nat","text") and typ not in definitions:
                raise ValueError("forward, recursive or unknown type")
            fields[name] = typ
        definitions[record] = tuple(fields.items())
    if not 1 <= len(definitions) <= 16:
        raise ValueError("one to sixteen record types required")
    # Earlier-only dependencies prevent recursion. Bound expanded fields too:
    expanded = {"nat":1,"text":1}
    depth = {"nat":0,"text":0}
    for typ,fields in definitions.items():
        expanded[typ] = sum(expanded[t] for _,t in fields)
        depth[typ] = 1+max(depth[t] for _,t in fields)
        if expanded[typ]>32 or depth[typ]>4:
            raise ValueError("expanded schema limit exceeded")
    return definitions

def python_source(defs):
    lines=["# Generated from the record schema.","import wire", ""]
    for record, fields in defs.items():
        lines += [f"def encode_{record}(value):",
                  f"    wire.record(value, {tuple(k for k,_ in fields)!r})"]
        parts = [f"{'wire.put_'+t if t in ('text','nat') else 'encode_'+t}(value[{k!r}])" for k,t in fields]
        lines += ["    return b''.join((", *[f"        {part}," for part in parts],
                  "    ))","",f"def read_{record}(data, offset):","    value = {}"]
        for k,t in fields:
            reader = "wire.get_"+t if t in ("text","nat") else "read_"+t
            lines.append(f"    value[{k!r}], offset = {reader}(data, offset)")
        lines += ["    return value, offset","",f"def decode_{record}(data):",
                  f"    value, offset = read_{record}(wire.input_bytes(data), 0)",
                  "    wire.end(data, offset)","    return value",""]
    return "\n".join(lines) + "\n"

def lua_source(defs):
    lines=["-- Generated from the record schema.",'local wire = require("wire")',"local M = {}", ""]
    for record, fields in defs.items():
        keys = ",".join(repr(k) for k,_ in fields)
        lines += [f"function M.encode_{record}(value)",f"  wire.record(value, {{{keys}}})"]
        parts = [f"{'wire.put_'+t if t in ('text','nat') else 'M.encode_'+t}(value[{k!r}])" for k,t in fields]
        lines += ["  return table.concat({",*[f"    {part}," for part in parts],
                  "  })","end","",f"function M.read_{record}(data, offset)","  local value = {}"]
        for k,t in fields:
            reader = "wire.get_"+t if t in ("text","nat") else "M.read_"+t
            lines.append(f"  value[{k!r}], offset = {reader}(data, offset)")
        lines += ["  return value, offset","end","",f"function M.decode_{record}(data)",
                  f"  local value, offset = M.read_{record}(wire.input_bytes(data), 1)",
                  "  wire.check_end(data, offset)","  return value","end",""]
    return "\n".join([*lines,"return M",""])

def main():
    cli=argparse.ArgumentParser()
    cli.add_argument("schema",type=Path)
    cli.add_argument("directory",type=Path)
    args=cli.parse_args()
    definitions=schema(args.schema.read_text(encoding="ascii"))
    args.directory.mkdir()
    (args.directory/"codec.py").write_text(python_source(definitions),encoding="ascii")
    (args.directory/"codec.lua").write_text(lua_source(definitions),encoding="ascii")

if __name__=="__main__":
    main()
