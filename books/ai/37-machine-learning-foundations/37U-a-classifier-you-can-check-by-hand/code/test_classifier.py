import unittest
import numpy as np
from classifier import centered_gradient, fit, load, loss_and_gradient, predict


class LogisticExercises(unittest.TestCase):
    def setUp(self):
        self.x, self.y = load("train.csv")

    def test_origin_by_hand(self):
        loss, gradient = loss_and_gradient(self.x, self.y, np.zeros(3))
        self.assertAlmostEqual(loss, np.log(2))
        np.testing.assert_array_equal(gradient, [-0.75, -0.25, 0])

    def test_finite_differences_off_origin(self):
        for weights in (np.zeros(3), np.array([0.3, -0.2, 0.4])):
            _, exact = loss_and_gradient(self.x, self.y, weights)
            np.testing.assert_allclose(centered_gradient(self.x, self.y, weights),
                                       exact, atol=2e-10, rtol=0)

    def test_held_out_and_tie_rule(self):
        held_x, held_y = load("test.csv")
        self.assertTrue(set(map(tuple, self.x)).isdisjoint(map(tuple, held_x)))
        np.testing.assert_array_equal(predict(held_x, fit(self.x, self.y, steps=1)),
                                      held_y)
        np.testing.assert_array_equal(predict(held_x, fit(self.x, self.y)), held_y)
        self.assertEqual(predict(np.array([[0, 0, 1]]), np.zeros(3))[0], 1)

    def test_extreme_wrong_predictions_have_finite_loss(self):
        x = np.array([[1, 0, 1], [-1, 0, 1]])
        loss, gradient = loss_and_gradient(x, np.array([0, 1]), np.array([1000, 0, 0]))
        self.assertEqual(loss, 1000)
        np.testing.assert_array_equal(gradient, [1, 0, 0])


if __name__ == "__main__":
    unittest.main()
