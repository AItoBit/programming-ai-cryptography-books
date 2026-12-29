import VersoManual

open Verso.Genre Manual

#doc (Manual) "A Classifier You Can Check by Hand" =>
%%%
authors := ["AItoBit"]
%%%

37U · Draft edition. Train an eight-point binary classifier in Python and NumPy. Work out its first update by hand, check its gradient against the loss, and then predict five points that were kept out of training.

# A score becomes a decision

Suppose a device yields two readings and you want a simple yes-or-no decision. Use a weighted sum of the readings and add an intercept. The result is a score. A positive score predicts class 1, a negative score predicts class 0, and this book assigns a tie to class 1. An intercept allows the dividing line to move away from the origin.

For a point with coordinates x and y, write the augmented row u = (x, y, 1). Put the two weights and the intercept in w. The score z is their dot product. In NumPy the eight training rows make an 8-by-3 matrix X, and X @ w makes an eight-element vector of scores. A label is an observed outcome. A score is a number used to predict that outcome.

Put a sigmoid on the score to get p = 1 / (1 + exp(−z)). At zero, p is one half. Since exp increases, p is at least one half precisely when z is nonnegative. During training the sigmoid lets nearby weights change the loss smoothly. At prediction time the sign of z alone implements the chosen threshold.

## The eight training rows

Here is the entire training set. The last column is the label. Positive examples are reflections of negative examples through the origin. This arrangement makes the first update easy to audit. The intercept is still part of the model.

```
 x    y    label
-2   -1      0
-1   -2      0
-2    1      0
-1    0      0
 2    1      1
 1    2      1
 2   -1      1
 1    0      1
```

# Derive the first update

For label 1 the negative log-likelihood is −log(p). For label 0 it is −log(1 − p). Substitute the sigmoid. In the first case this gives log(1 + exp(−z)), and in the second case it gives log(1 + exp(z)). Let s = 1 − 2 times the label, so the argument of the exponential is t = s times z. Both cases are now log(1 + exp(t)). We minimize the mean of these eight losses.

The derivative with respect to t is exp(t) / (1 + exp(t)), which equals the sigmoid of t. The derivative of t with respect to a coordinate of w is the corresponding coordinate of u multiplied by s. The chain rule therefore gives the gradient contribution s times sigmoid(t) times u. Summing the contributions and dividing by eight gives the batch gradient. Taking X transposed times the vector of signed sigmoid values implements the sum, including the intercept coordinate.

## Exercise 1 · Compute the update at zero

Begin with zero weights and learning rate one. Compute the mean loss, all three gradient coordinates and the weights after one update.

All scores are zero, so all losses are log(2) and each sigmoid is one half. Sum the augmented negative rows and subtract the augmented positive rows. The result is (−12, −4, 0): each mirrored pair doubles the feature contribution and cancels the intercept contribution. Divide by sixteen to get (−3/4, −1/4, 0). Subtract it from the initial weights to get (3/4, 1/4, 0). The Python test computes these values from the CSV. Lean's originNumerator\_training checks the exact integer sum. The derivative argument above supplies the factor of one half at zero.

# Check the gradient without trusting it

A coordinate check perturbs just one weight. Evaluate the loss at w plus h times a coordinate vector and at w minus that vector, then divide the difference by 2h. This samples the implemented scalar objective. It can therefore reveal a sign, averaging or intercept bug in the analytical gradient. The objective and the analytical gradient still share the same data and model, so agreement alone cannot catch a wrongly labeled row.

A Taylor expansion about w in the chosen coordinate gives a linear term with opposite signs on the two sides and a quadratic term with the same sign. Subtraction cancels the quadratic term. If the third derivative is bounded near the point, the centered estimate differs from the derivative by at most a constant times h squared in exact arithmetic. Floating-point subtraction of nearby losses also loses precision. Making h arbitrarily small eventually makes the estimate worse.

## Exercise 2 · Check all coordinates off the origin

Use h = 0.00001 at the origin and at (0.3, −0.2, 0.4). The latter point gives the intercept a nontrivial role. First calculate the two losses for each coordinate without using its analytical gradient. Then compare the estimates to the analytical values. The worked test checks all six coordinates with absolute tolerance 0.0000000002 and zero relative tolerance. The test uses float64. The Lean theorem quadratic\_centered proves exact cancellation for an integer quadratic control; the Taylor argument and observed floating-point errors remain separate evidence.

# Test a decision rule on new points

The first update scores a point by (3x + y)/4. Multiplying by four preserves the sign and exposes an integer expression that can be verified exactly. The held-out set has five distinct coordinates, none of them in the training set. It is used for the final check and never for a gradient update.

## Exercise 3 · Predict the five labels by hand

Use the first update to evaluate the points below. Then run the forty-step procedure and compare its labels to the same held-out labels. The table gives the integer numerator used for the hand calculation.

```
 x    y    3x+y    prediction
-3    2     -7         0
-1    2     -1         0
 1   -2      1         1
 0    2      2         1
 3    1     10         1
```

At zero bias, a negative row and its reflected positive row have the same wrong margin. Their equal sigmoid factors contribute opposite intercept derivatives. This keeps the intercept at zero in exact arithmetic throughout full-batch training on these pairs. Lean checks the matching integer margins and cancellation for an arbitrary common integer factor. The real-valued gradient argument is given here in prose.

The first and last points are far from the dividing line. The middle pair is a stronger test of the relative feature weights. The companion test checks the five predictions at both step one and step forty. Lean's firstStep\_scores and firstStep\_predictions check the integer calculation; predict\_scale gives its sign-preservation rule for every positive integer scale, and predict\_zero checks the tie convention.

On the pinned NumPy run, training loss fell from 0.693147181 to 0.017061346 after forty updates at rate one. All five held-out labels agreed. Five designed examples show how a check works. They provide little evidence about accuracy on an unknown population. The training set is separable, so increasing a separating weight vector can continue reducing the training loss without a finite unregularized optimum.

# Keep the loss finite when scores are extreme

Computing log(1 + exp(t)) literally tries to form exp(t). For t = 1000 that overflows in float64 even though the answer is close to 1000. Compute the same mathematical function with NumPy's logaddexp(0, t). For the sigmoid use exp(−logaddexp(0, −t)). Its exponent is nonpositive. This formulation also keeps the intended signed margin visible in the implementation.

## Exercise 4 · Create a difficult check on purpose

Take examples (1, 0) with label 0 and (−1, 0) with label 1. Use weights (1000, 0, 0). Both predictions are wrong, and both wrong margins are positive 1000. Each example contributes essentially 1000 to the loss. The feature gradients add, and the intercept gradients cancel. The binary64 test returns loss 1000 and gradient (1, 0, 0). Lean's positive\_wrong\_margin proves the sign claim for every nonzero integer score with an incorrect prediction. Bounds for exp and floating-point accuracy of logaddexp are outside this Lean model.

# Reproduce the experiment

From the volume directory, install the pinned dependencies and run the four worked tests. You should see the origin gradient, the finite-difference estimate, the training loss and the five held-out scores.

```
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m unittest discover -s code -v
.venv/bin/python code/classifier.py
cd lean
lake build
lake env lean Classifier.lean
```

The [NumPy 2.2 logaddexp reference](https://numpy.org/doc/2.2/reference/generated/numpy.logaddexp.html) documents the primitive used for both stable formulas. The binary cross-entropy and gradient are derived from the Bernoulli likelihood above. The two CSV files are small constructed examples. Every reported score is reproducible from those files.

The Lean library proves exact arithmetic claims and the discrete sign rule. It does not identify binary64 values with real numbers or prove that the implementation, the transcendental derivatives and the optimizer are equivalent. The evidence files record which checks ran and the axioms reported by Lean.
