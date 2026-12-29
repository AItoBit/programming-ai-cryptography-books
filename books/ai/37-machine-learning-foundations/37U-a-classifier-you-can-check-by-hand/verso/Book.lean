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

All scores are zero, so all losses are log(2) and each sigmoid is one half. Sum the augmented negative rows and subtract the augmented positive rows. The result is (−12, −4, 0): each mirrored pair doubles the feature contribution and cancels the intercept contribution. Divide by sixteen to get (−3/4, −1/4, 0). Subtract it from the initial weights to get (3/4, 1/4, 0). The Python test computes these values from the CSV. Lean's originNumerator\_training checks the exact integer sum. The exact-real theorem meanLoss\_first\_gradient supplies the factor of one half at zero, and catalogue\_first\_update gives all three updated weights for the four mirror pairs.

# Check the gradient without trusting it

A coordinate check perturbs just one weight. Evaluate the loss at w plus h times a coordinate vector and at w minus that vector, then divide the difference by 2h. This samples the implemented scalar objective. It can therefore reveal a sign, averaging or intercept bug in the analytical gradient. The objective and the analytical gradient still share the same data and model, so agreement alone cannot catch a wrongly labeled row.

A Taylor expansion about w in the chosen coordinate gives a linear term with opposite signs on the two sides and a quadratic term with the same sign. Subtraction cancels the quadratic term. If the third derivative is bounded near the point, the centered estimate differs from the derivative by at most a constant times h squared in exact arithmetic. Floating-point subtraction of nearby losses also loses precision. Making h arbitrarily small eventually makes the estimate worse.

## Exercise 2 · Check all coordinates off the origin

Use h = 0.00001 at the origin and at (0.3, −0.2, 0.4). The latter point gives the intercept a nontrivial role. First calculate the two losses for each coordinate without using its analytical gradient. Then compare the estimates to the analytical values. The worked test checks all six coordinates with absolute tolerance 0.0000000002 and zero relative tolerance. The test uses float64. The Lean theorem quadratic\_centered proves exact cancellation for an integer quadratic control; center\_tendsto proves convergence of the exact-real centered quotient for every differentiable objective. catalogue\_step\_bound certifies the exact-real truncation error at this step. The binary64 tolerance is checked separately by the Python test.

## Separate truncation from numerical error

Write q for the sigmoid of the wrong margin. The loss has first derivative q with respect to that margin. Its second derivative is q(1 − q), and the third is q(1 − q)(1 − 2q). Since q lies between zero and one, q(1 − q) is at most 1/4 and the last factor has magnitude at most one. Along a weight coordinate, the margin is affine with signed slope a. Three applications of the chain rule multiply the third derivative by a cubed. Every slope in the eight training rows, including the intercept, has magnitude at most two. Averaging cannot raise the resulting bound of two on the third derivative.

For a differentiable scalar objective f, start with E(t), half the difference of f at x + t and x − t minus t times the derivative at x. Here E, its first derivative and its second derivative all vanish at zero. If the third derivative of f has magnitude at most M, the third derivative of E has that same bound. Apply the mean value estimate three times on the interval from zero to h. The successive uniform bounds at nonnegative arguments no larger than h are M h, M h squared, and M h cubed. Dividing by h gives the conservative bound M h squared for the centered derivative error. Substituting M = 2 and h = 1/100000 gives 2 times 10 to the power −10. No assumption on the base margins is needed.

Now suppose the evaluated plus and minus losses have absolute errors bounded by d plus and d minus. Their worst-case contribution to the derivative error is their sum divided by 2h. Add any error in reporting the quotient itself. Lean's centered\_with\_eval\_error proves this composition rule. It does not measure the two error budgets of the NumPy implementation. In the recorded binary64 run the maximum discrepancy among the three coordinates was approximately 6.19 times 10 to the power −12 at zero and 3.17 times 10 to the power −12 at the nonzero point.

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

At zero bias, a negative row and its reflected positive row have the same wrong margin. Their equal sigmoid factors contribute opposite intercept derivatives. This keeps the intercept at zero in exact arithmetic throughout full-batch training on these pairs. Lean checks the matching integer margins and cancellation for an arbitrary common integer factor. The exact-real optimizer fitPaired uses the two signed margins directly, and fitPaired\_zero\_bias proves the invariant for every iteration and every fixed learning rate.

The first and last points are far from the dividing line. The middle pair is a stronger test of the relative feature weights. The companion test checks the five predictions at both step one and step forty. Lean's firstStep\_scores and firstStep\_predictions check the integer calculation; predict\_scale gives its sign-preservation rule for every positive integer scale, and predict\_zero checks the tie convention. The exact-real threshold theorem also verifies that the sigmoid threshold of one half is equivalent to a nonnegative score.

On the pinned NumPy run, training loss fell from 0.693147181 to 0.017061346 after forty updates at rate one. All five held-out labels agreed. Five designed examples show how a check works. They provide little evidence about accuracy on an unknown population. The training set is separable. When the wrong margin of a row is strictly negative, loss\_decreases\_along\_separator proves that scaling the weight vector by any factor greater than one reduces that row’s loss. This direction-of-scaling statement does not give a convergence rate for gradient descent.

# Keep the loss finite when scores are extreme

Computing log(1 + exp(t)) literally tries to form exp(t). For t = 1000 that overflows in float64 even though the answer is close to 1000. Compute the same mathematical function with NumPy's logaddexp(0, t). For the sigmoid use exp(−logaddexp(0, −t)). Its exponent is nonpositive. This formulation also keeps the intended signed margin visible in the implementation.

## Exercise 4 · Create a difficult check on purpose

Take examples (1, 0) with label 0 and (−1, 0) with label 1. Use weights (1000, 0, 0). Both predictions are wrong, and both wrong margins are positive 1000. Each example contributes essentially 1000 to the loss. The feature gradients add, and the intercept gradients cancel. The binary64 test returns loss 1000 and gradient (1, 0, 0). Lean's positive\_wrong\_margin proves the sign claim for every nonzero integer score with an incorrect prediction. The exact-real theorem extreme\_loss bounds softplus at t between t and t plus exp(−t). stableSigmoid proves the two sigmoid expressions agree over the reals. NumPy’s rounding at 1000 remains an observed result.

# Compare two implementations of the update

The array code forms the gradient from signed wrong margins. A scalar implementation can instead compute p from the original score z, subtract the observed label, and accumulate one row at a time. Both expressions describe the same real gradient. Their numerical agreement therefore tests indexing, averaging, labels, and repeated updates across genuinely different computation orders.

## Exercise 5 · Check the entire training trajectory

Implement the scalar recurrence with Decimal at 70 digits of working precision. Start both implementations at zero. Compare all three coordinates after each of the forty steps and use the scalar model to predict on the held-out set. Explain one claim this comparison supports and one claim it cannot settle.

The worked solution iterates over the CSV rows, adds one residual contribution at a time and divides the sum by eight. The test compares each NumPy vector with the high-precision vector at absolute tolerance 0.00000000000003. It also checks equality of the five predicted labels. These are observations on the supplied data and software versions. Lean's fitPaired is an exact-real recurrence and its zero-intercept invariant applies at every step. The Decimal test does not prove a uniform error bound for either implementation.

# Reproduce the experiment

From the volume directory, install the pinned dependencies and run the five worked tests. You should see the origin gradient, the finite-difference estimate, the training loss and the five held-out scores.

```
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m unittest discover -s code -v
.venv/bin/python code/classifier.py
cd lean
lake exe cache get
lake build
lake env lean Classifier.lean
lake env lean Analysis.lean
lake env lean FiniteDifference.lean
```

The [NumPy 2.2 logaddexp reference](https://numpy.org/doc/2.2/reference/generated/numpy.logaddexp.html) documents the primitive used for both stable formulas. The binary cross-entropy and gradient are derived from the Bernoulli likelihood above. The two CSV files are small constructed examples. Every reported score is reproducible from those files.

The Lean library contains exact integer checks, real derivative and limit theorems, and the real optimizer invariant for mirrored data. The finite-step truncation bound applies over the reals. The numerical error composition theorem requires budgets for the loss evaluations and the reported quotient. Justifying those particular binary64 budgets and relating the binary64 optimizer to the real recurrence remain open. The evidence files record the experimental checks and the axioms reported by Lean.
