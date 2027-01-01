"""Install NVIDIA CUDA 12.8.1 redistribution components in a fresh directory."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile

root = "https://developer.download.nvidia.com/compute/cuda/redist/"
destination = Path(sys.argv[1])
destination.mkdir(parents=True, exist_ok=False)
with tempfile.TemporaryDirectory() as local:
    manifest = Path(local) / "manifest.json"
    def fetch(url, output):
        subprocess.run(["curl", "-fsSL", "--retry", "3", url, "-o", str(output)], check=True)
    fetch(root + "redistrib_12.8.1.json", manifest)
    entries = json.loads(manifest.read_text())
    assert entries["cuda_nvcc"]["version"] == "12.8.93"
    required = ["cuda_nvcc", "cuda_cudart", "cuda_cccl"]
    for optional in ("cuda_crt", "libnvvm"):
        if optional in entries:
            required.append(optional)
    for name in required:
        spec = entries[name]["linux-x86_64"]
        artifact = Path(local) / (name + ".tar.xz")
        fetch(root + spec["relative_path"], artifact)
        with artifact.open("rb") as fp:
            digest = hashlib.file_digest(fp, "sha256").hexdigest()
        if digest != spec["sha256"]:
            raise RuntimeError(f"checksum mismatch for {name}")
        print(f"{name} {entries[name]['version']} {digest}", flush=True)
        subprocess.run(["tar", "-xJf", str(artifact), "--strip-components=1",
                        "-C", str(destination)], check=True)
