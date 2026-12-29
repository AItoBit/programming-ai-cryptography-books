"""Control-flow tests only. No simulated record is a GPU measurement."""
from pathlib import Path
import tempfile
import subprocess
import json
import unittest
from unittest.mock import patch
from validate_gpu import STAGES, validate

class Checks(unittest.TestCase):
    def test_first_failure(self):
        for stage in STAGES:
            with self.subTest(stage=stage), tempfile.TemporaryDirectory() as tmp:
                path=Path(tmp,"run")
                def simulate(cmd,**kw):
                    if cmd[0]=="git": raise FileNotFoundError()
                    log=kw["stdout"]
                    if Path(log.name).stem==stage:
                        print("cudaMalloc" if stage=="correctness" else "test failure",file=log)
                        raise subprocess.CalledProcessError(3,cmd)
                with patch("validate_gpu.subprocess.run",side_effect=simulate):
                    with self.assertRaisesRegex(RuntimeError,stage):
                        validate(path,"sm_80")
                d=json.loads((path/"status.json").read_text())
                self.assertEqual(d["first_failure"],stage)
                self.assertEqual(d["stages"][stage],"failed")
                for later in STAGES[STAGES.index(stage)+1:]:
                    self.assertFalse((path/(later+".log")).exists())
                    self.assertEqual(d["stages"][later],"not run")
                with self.assertRaises(FileExistsError):
                    validate(path,"sm_80")

    def test_replay_disagreement(self):
        def simulate(cmd,**kw):
            if cmd[0]=="git": raise FileNotFoundError()
            if Path(kw["stdout"].name).stem=="replay":
                print("unexpected",file=kw["stdout"])
        with tempfile.TemporaryDirectory() as tmp, patch(
                "validate_gpu.subprocess.run",side_effect=simulate):
            with self.assertRaisesRegex(RuntimeError,"summaries differ"):
                validate(Path(tmp,"run"),"sm_80")
