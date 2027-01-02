import unittest

from py_base import RENDER_PREFIX
from py_rendered import TITLE

class FixtureTest(unittest.TestCase):
    def test_generated_module_uses_base_prefix(self):
        self.assertEqual(TITLE, RENDER_PREFIX + " report")
