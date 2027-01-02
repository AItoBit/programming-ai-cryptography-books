"""Test the shell examples and relative links in the Markdown project README."""
from pathlib import Path
import re
import shlex
import subprocess
import sys

root = Path(sys.argv[1]).resolve()
readme = (root / "README.md").read_text()
for link in re.findall(r"\[[^\]]+\]\(([^)]+)\)", readme):
    assert (root / link).is_file(), link
lines = readme.splitlines()
commands = 0
for i, line in enumerate(lines):
    if line.startswith("    python "):
        invocation = shlex.split(line.strip())
        output = subprocess.check_output([sys.executable, *invocation[1:]], cwd=root, text=True)
        assert output.strip() == lines[i + 1].strip()
        commands += 1
assert commands in (1, 2)
print(f"Verified {commands} executable Markdown examples and their repository links.")
