"""Exercise capture plumbing with stand-ins. Does not run GPU benchmarks."""
import contextlib
import hashlib
import io
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from collect_run import collect


def py(code):
    return [sys.executable, "-c", code]


class Capture(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.metadata = py("print('fake metadata')")
        self.cuda = py("import sys; print('fake cuda ' + sys.argv[1])")
        self.triton = py("import sys; print('fake triton ' + sys.argv[1])")
        self.validator = py("import sys; from pathlib import Path; "
                            "assert Path(sys.argv[1]).read_text() == 'fake cuda run1\\n'; "
                            "assert Path(sys.argv[2]).read_text() == 'fake triton run1\\n'")

    def run_capture(self, triton=None, validator=None, run_id="run1"):
        return collect(self.root, run_id, self.metadata, self.cuda,
                       triton or self.triton, validator or self.validator)

    def test_completion_and_checksums(self):
        path = self.run_capture()
        self.assertEqual(path, self.root / "run1")
        checksums = (path / "SHA256SUMS").read_text().splitlines()
        self.assertEqual(len(checksums), 4)
        for line in checksums:
            expected, name = line.split("  ")
            self.assertEqual(hashlib.sha256((path / name).read_bytes()).hexdigest(), expected)
        with self.assertRaises(FileExistsError):
            self.run_capture()
        with self.assertRaises(ValueError):
            self.run_capture(run_id="../unsafe")

    def test_failures_keep_incomplete_capture(self):
        for arguments in ({"triton": py("raise SystemExit(2)")},
                          {"validator": py("raise SystemExit(2)")}):
            with contextlib.redirect_stderr(io.StringIO()):
                with self.assertRaises(subprocess.CalledProcessError):
                    self.run_capture(**arguments)
            self.assertFalse((self.root / "run1").exists())
        self.assertEqual(len(list(self.root.glob(".run1-partial-*"))), 2)
