"""Check the host oracle with four controlled faults in isolated copies."""
from pathlib import Path
import os
import subprocess
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[1]
src = (root / "code/copy.cuh").read_text()
trace = (root / "code/trace.cpp").read_text()
tests = [
    ("accept equal column", "c >= cols", "c > cols", "guard mismatch"),
    ("conjunction", "r >= rows || c >= cols", "r >= rows && c >= cols", "guard mismatch"),
    ("wrong stride", "r * cols + c", "r * rows + c", "address mismatch"),
    ("shifted tile", "16ULL * bx", "15ULL * bx", "address mismatch"),
]
for name, original, changed, expected in tests:
    if src.count(original) != 1:
        raise RuntimeError(f"source change requires reviewing {name}")
    with TemporaryDirectory() as tmp:
        path = Path(tmp)
        (path / "copy.cuh").write_text(src.replace(original, changed))
        # Catch the test failure so the negative run cannot leave a core dump.
        (path / "trace.cpp").write_text(trace.replace("int main() {", "int run_test() {")
            .rstrip()[:-1] + """
    return 0;
}
int main() {
    try { return run_test(); }
    catch (const std::runtime_error& e) { std::cerr << e.what(); return 2; }
}
""")
        subprocess.run([os.environ.get("CXX", "g++"), "-std=c++17", "-O2",
                        "trace.cpp", "-o", "probe"], cwd=tmp, check=True)
        result = subprocess.run([str(path / "probe")], cwd=root,
                                capture_output=True, text=True)
        if result.returncode != 2 or result.stderr != expected:
            raise RuntimeError(f"{name} produced {result.returncode} {result.stderr}")
        print(f"{name}: detected ({expected})")
