"""Emit and compile LLVM 17 opaque-pointer IR for the partition experiment."""
from pathlib import Path
import subprocess


def symbol(node):
    return "@node_" + node


def declaration(node):
    return f"declare dso_local i64 {symbol(node)}(i64)"


def node_definition(node, spec, ids, traced):
    name = node["name"]
    instructions = [
        f"define dso_local i64 {symbol(name)}(i64 %input) {{",
        "entry:",
        f"  %weighted = mul i64 %input, {node['factor']}",
        f"  %base = add i64 %weighted, {node['offset']}",
    ]
    last = "%base"
    for i, child in enumerate(node["callees"]):
        if traced:
            instructions.append(f"  call void @track(i64 {ids[name]}, i64 {ids[child]})")
        instructions += [
            f"  %value{i} = call i64 {symbol(child)}(i64 %input)",
            f"  %combined{i} = xor i64 {last}, %value{i}",
        ]
        last = f"%combined{i}"
    instructions += [f"  ret i64 {last}", "}"]
    return "\n".join(instructions)


def modules(spec, first, traced=False):
    names = [node["name"] for node in spec["nodes"]]
    ids = {name: i for i, name in enumerate(names)}
    layout = (set(first), set(names) - set(first))
    if any(len(group) != len(names) // 2 for group in layout) or any(n not in ids for n in first):
        raise ValueError("partition must contain two complete balanced modules")
    result = {}
    for i, group in enumerate(layout):
        definitions = [node for node in spec["nodes"] if node["name"] in group]
        others = sorted({child for node in definitions for child in node["callees"] if child not in group})
        text = [declaration(child) for child in others]
        if traced:
            text.append("declare dso_local void @track(i64, i64)")
        text += [node_definition(node, spec, ids, traced) for node in definitions]
        result[f"module{i+1}"] = "\n\n".join(text) + "\n"
    result["driver"] = driver(spec["roots"], len(names), traced)
    return result


def driver(roots, nodes, traced):
    text = [declaration(root) for root in roots]
    if traced:
        text.append(f"""
@counts = internal global [{nodes*nodes} x i64] zeroinitializer
define dso_local void @track(i64 %from, i64 %to) {{
  %row = mul i64 %from, {nodes}
  %index = add i64 %row, %to
  %cell = getelementptr [{nodes*nodes} x i64], ptr @counts, i64 0, i64 %index
  %old = load i64, ptr %cell
  %new = add i64 %old, 1
  store i64 %new, ptr %cell
  ret void
}}
define dso_local i64 @count(i64 %index) {{
  %cell = getelementptr [{nodes*nodes} x i64], ptr @counts, i64 0, i64 %index
  %value = load i64, ptr %cell
  ret i64 %value
}}""")
    text.append("""
define dso_local i64 @work(i64 %size, i64 %seed, i64 %mode) {
entry:
  br label %body
body:
  %i = phi i64 [0, %entry], [%next, %join]
  %total = phi i64 [0, %entry], [%sum, %join]
  %finished = icmp eq i64 %i, %size
  br i1 %finished, label %done, label %dispatch
dispatch:
  %mixed = icmp eq i64 %mode, 3
  %variant = urem i64 %i, 3
  %root = select i1 %mixed, i64 %variant, i64 %mode
  %triple = mul i64 %i, 3
  %input = add i64 %triple, %seed
  switch i64 %root, label %bad [ i64 0, label %root0
                                i64 1, label %root1
                                i64 2, label %root2 ]""")
    for i, root in enumerate(roots):
        text.append(f"root{i}:\n  %answer{i} = call i64 {symbol(root)}(i64 %input)\n  br label %join")
    incoming = ", ".join(f"[%answer{i}, %root{i}]" for i in range(len(roots)))
    text.append(f"""join:
  %answer = phi i64 {incoming}
  %sum = add i64 %total, %answer
  %next = add i64 %i, 1
  br label %body
bad:
  unreachable
done:
  ret i64 %total
}}""")
    return "\n\n".join(text) + "\n"


class Build:
    def __init__(self, clang, directory):
        self.clang = clang
        self.directory = Path(directory)
        self.directory.mkdir(parents=True, exist_ok=True)
        self.previous = {}

    def update(self, sources, output="engine.so"):
        changed = []
        for name, contents in sources.items():
            if self.previous.get(name) == contents:
                continue
            source = self.directory / f"{name}.ll"
            source.write_text(contents)
            subprocess.run([self.clang, "-O2", "-Werror", "-Wno-override-module",
                            "-fPIC", "-x", "ir", "-c", str(source),
                            "-o", str(self.directory / f"{name}.o")], check=True)
            self.previous[name] = contents
            changed.append(name)
        library = self.directory / output
        if changed or not library.exists():
            subprocess.run([self.clang, "-shared", "-Wl,--no-undefined",
                            *(str(self.directory / f"{name}.o") for name in sources),
                            "-o", str(library)], check=True)
        return library, changed
