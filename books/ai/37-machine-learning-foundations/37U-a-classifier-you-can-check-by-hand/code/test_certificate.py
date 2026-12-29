from decimal import Decimal
import unittest

from certify import certify_gradient_check, certify_training


class IntervalCertificate(unittest.TestCase):
    def test_all_training_steps_and_held_out_labels(self):
        bound, labels = certify_training()
        self.assertLess(bound, Decimal("3e-14"))
        self.assertEqual(labels, (0, 0, 1, 1, 1))

    def test_centered_gradient_against_exact_real_enclosure(self):
        finite, analytic, plus, minus = certify_gradient_check()
        self.assertLess(finite, Decimal("2e-10"))
        self.assertLess(analytic, Decimal("1e-14"))
        self.assertLess(max(plus, minus), Decimal("1e-15"))
