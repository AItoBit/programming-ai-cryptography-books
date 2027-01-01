import io
from pathlib import Path
import random
import unittest

from machine import MachineError, assemble, decode, image, read_image, run, step, write_trace

ROOT = Path(__file__).resolve().parents[1]
VALUES = [3, 1, 4, 1, 5]


def program(name):
    return assemble((ROOT/"code"/(name+".asm")).read_text())


class MachineTests(unittest.TestCase):
    def test_all_registers_at_every_step(self):
        result = io.StringIO()
        words = program("sum5")
        self.assertEqual(words, [0x0000, 0x0420, 0x0805, 0x1d00, 0x2300,
                                 0x3401, 0x4800, 0x5803, 0x7000])
        self.assertEqual(read_image(image(words)), words)
        write_trace(result, run(words, dict(enumerate(VALUES, 32))))
        self.assertEqual(result.getvalue(), (ROOT/"data"/"expected_hand.csv").read_text())

    def test_exercises(self):
        self.assertEqual(run(program("wrap"))[-1].regs, (0, 65535, 0, 0))
        states = run(program("store_sum"), dict(enumerate(VALUES, 32)))
        self.assertEqual(states[-1].mem[37], 14)
        self.assertEqual(states[-1].mem[36], 5)
        self.assertNotIn(37, states[0].mem)
        with self.assertRaisesRegex(MachineError, "fuel exhausted"):
            run(program("fuel"), fuel=12)

    def test_invalid_inputs_and_execution_states(self):
        for word in (0x8000, 0x7001, 0x4001, 0x2001, -1, 65536):
            with self.subTest(word=word), self.assertRaises(MachineError):
                decode(word)
        for text in ("x: halt\nx: halt", "addi r1, -513", "addi r1, 512",
                     "movi r0, 1024", "jnz r0, nowhere", "jnz r0, 4", "add r9, r0"):
            with self.subTest(text=text), self.assertRaises(MachineError):
                assemble(text)
        for raw in (b"", b"\x70", b"\0"*2050):
            with self.assertRaises(MachineError):
                read_image(raw)
        with self.assertRaisesRegex(MachineError, "fetch outside"):
            run([0x0000])
        with self.assertRaisesRegex(MachineError, "fit in a word"):
            run([0x7000], {-1: 4})
        halted = run([0x7000])[-1]
        with self.assertRaisesRegex(MachineError, "already halted"):
            step([0x7000], halted)

    def test_every_word_has_exactly_one_status(self):
        expected = 4*1024*3 + 16*3 + 4 + 1
        valid = 0
        for word in range(65536):
            try:
                decode(word)
            except MachineError:
                continue
            valid += 1
        self.assertEqual(valid, expected)

    def test_seeded_reference_vectors(self):
        rng = random.Random(20270101)
        cases = [[0]*5, [65535]*5] + [[rng.randrange(65536) for _ in range(5)] for _ in range(200)]
        for values in cases:
            expected = sum(values) % 65536
            states = run(program("sum5"), dict(enumerate(values, 32)))
            self.assertEqual(states[-1].regs, (expected, 37, 0, values[-1]))
            self.assertEqual(len(states), 30)


if __name__ == "__main__":
    unittest.main()
