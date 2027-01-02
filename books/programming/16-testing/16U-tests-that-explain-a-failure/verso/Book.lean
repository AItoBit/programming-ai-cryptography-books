import VersoManual
open Verso.Genre Manual

#doc (Manual) "Tests That Explain a Failure" =>
%%%
authors := ["AItoBit"]
%%%

# Read the temperature that fails

A converter claims that zero degrees Celsius is 32 degrees Fahrenheit. It gets that case right. Is its multiplier correct? Any multiplier gives the same result at zero if the offset is 32. To test the scale, you need an input with a nonzero displacement. If the offset itself is wrong, zero is the clearest witness. This book builds an exact temperature converter and tests it with cases chosen to explain two different failures. You need basic Python, integer arithmetic and an understanding of fractions. The laboratory introduces pytest as a way to name and reproduce a row that disagrees with the contract.

The conversion covers Celsius, Fahrenheit and kelvins as readings on the ordinary temperature scales in this project. Inputs are integers, exact decimal text or fractions. There are no binary floating-point inputs. Temperatures below zero kelvins are outside the input contract. Unknown scales, invalid numerals and zero denominators fail explicitly. Returning a fraction preserves all the available information. Display rounding, when wanted by a caller, is a separate operation.

# Derive the mapping before writing tests

For a Celsius reading c, the kelvin reading is c plus 273.15. The Fahrenheit reading is nine fifths of c plus 32. For a Fahrenheit reading f, subtract 32 from f before scaling by five ninths to obtain Celsius. The number to be added or subtracted depends on the direction. A rule that drops the offset can still pass a difference-only test, because subtracting two outputs cancels that offset.

Use an internal coordinate equal to nine hundred times the kelvin reading. The Celsius encoder multiplies its input by 900 and adds 245835. The Fahrenheit encoder multiplies its input by 500 and adds 229835. The Kelvin encoder multiplies by 900 with zero offset. For any encoder, subtract its offset and divide by its slope to recover its reading. Under this coordinate, valid inputs have nonnegative encoded values. The Python implementation applies the source encoder and the target inverse once. Three encoders give all nine source-target pairs with one shared formula.

For an input expressed with numerator n and positive denominator d, write the internal coordinate as an integer numerator over d. The source encoder gives its slope times n plus its offset times d. The inverse subtracts the target offset times d from that numerator. It sets the new denominator to the target slope times d. The denominator stays positive. The implementation reduces the result with Fraction, which represents the same rational value. The model uses an unreduced pair, since rational equality does not require a unique representation in this proof.

# Establish independent examples

Use anchors where a result is easy to compute independently. Freezing water here denotes the zero-Celsius numerical anchor, corresponding to 32 Fahrenheit and 273.15 kelvins. At 100 Celsius the Fahrenheit value is 212. At negative 40, the Celsius and Fahrenheit readings agree. At zero kelvins, the Celsius value is negative 273.15. These anchors are direct applications of scale definitions for numeric conversion and need no measurement or physical experiment.

One degree Celsius maps to 32 plus nine fifths, or 169 fifths Fahrenheit. This result is preferable to a printed decimal with an arbitrary tolerance. The converter accepts a fraction such as one third Celsius and produces 163 fifths Fahrenheit. The small hand calculation uses one third times nine fifths, which is three fifths, before adding 32. Easy anchors also reveal a shifted or inverted conversion and provide readable row IDs. Keeping those expected values in a fixture enables us to review the tests separately from the implementation.

An identity and a round trip add a different sort of evidence. Converting from a scale to itself preserves the reading. A Celsius reading converted to Fahrenheit and back is unchanged. A direct Celsius-to-Fahrenheit conversion also agrees with the route through Kelvin. Two accidentally paired inverses can cancel one another's mistakes, so a round trip alone cannot establish absolute anchors. Use the anchors and the consistency tests together.

# Make the failure tell a story

In the scale mutation, the Celsius-to-Fahrenheit slope is two instead of nine fifths. At zero the predicted value is still 32. At one, the expected value is 169 fifths and the mutated value is 34. The difference is one fifth of a degree. In the offset mutation the slope remains correct and the intercept becomes 33. Now zero alone produces one degree of error. Neither mutant is active in ordinary executions of the converter.

The probe order is zero, one, negative one, two, negative two, ten and negative ten. It prioritizes low absolute magnitude and a positive value before a negative value of the same magnitude. First failure means the earliest element of this finite order. It makes no claim about the smallest real-valued input, and a different ordering can give a different witness for the scale mutation. The report preserves every comparison, so you can check that every earlier row in the order passed.

A pytest parameter supplies each case with a readable ID. The failure message gives its input, source and destination scales, expected result and observed result. The harness first runs the correct suite. Then it explicitly selects each mutant and reruns the relevant ordinary assertion. An exit code that indicates failure and the named comparison both have to appear. A missing test, a deselection or a configuration error does not count as detecting the mutant. This is a laboratory with intentionally failing runs, so the correct suite and the two diagnostic runs are stored separately.

# Prove the coordinate rules

The definitions in `lean/Temperature.lean` operate on rational pairs with integer components. `denominator_positive` takes a positive input denominator and concludes that the result has a positive denominator. It uses the three fixed positive slopes. In `identity_formula`, using the same scale cancels the equal offset terms while multiplying both numerator and denominator by the same slope.

To see why `encode_after_conversion` holds, encode the result using the target encoder. The target slope multiplies the numerator from the inverse. The target offset, multiplied by the new denominator, adds back exactly the term that the inverse removed. What remains is the original encoded numerator times the target slope, with the original denominator also scaled by that factor. This gives an invariant for comparing paths through different units. It is an equality for exact rational coordinates, independent of the way their strings are printed.

The selection procedure skips the head of a probe list when the expected and mutated observations agree. It terminates because each step consumes one probe. `skip_agreement` states the omitted head's exact condition. The exercise lemmas compute the first failure in the finite order. The audit concerns the model's rules and numerical witnesses. Separate tests run the Python conversion, rational parser and pytest runner.

In arithmetic-operation terms a conversion uses a constant number of rational operations. Their cost still depends on the bit lengths of numerators and denominators, including the reduction step. Searching m probes uses at most m pairs of evaluations. The test count indicates coverage of these cases and does not estimate the chance that any possible mistake will be detected.

# Run the laboratory and solve the exercises

Run `bash code/check.sh`. Find the table of exact outputs in `data/conversions.csv`. The mutation CSV and two pytest transcripts are produced under `evidence`. The transcripts show the same assertion under the mutated choice and help explain why a specific change matters.

**Find the neutral input.** Explain why zero cannot expose the seeded multiplier and find the first scale failure. **Solution.** Both multipliers give zero before the offset at zero. At one, 169 fifths differs from 34. `scale_solution` proves this comparison and the finite first witness. The solution script computes both values and the named pytest run checks the expected difference.

**Isolate the intercept.** Find the first offset failure and explain its direction. **Solution.** The mutation adds one to every valid Celsius-to-Fahrenheit output. At zero that changes 32 to 33. `offset_solution` gives the concrete outputs with a common denominator and returns zero as the first witness. The report reproduces the precise failed assertion.

**Reverse an anchor.** Convert 32 Fahrenheit to Celsius with the formula and the command-line interface. **Solution.** Subtracting 32 gives zero and multiplying by five ninths leaves zero. The inverse coordinate identity is consistent with this anchor. `freezing_solution` records the exact zero numerator and the table and CLI execute the reverse mapping.

**Validate the boundary.** Decide whether negative 273.15 Celsius and negative 273.16 Celsius are accepted. **Solution.** The former maps to zero kelvins and is accepted. The latter is one hundredth of a kelvin below the minimum and is rejected. `absolute_zero_solution` verifies the physical guard in the model, and the pytest fixture and invalid-input assertion exercise both application paths.

# Ask which tests survive the next change

Would a small anchor suite plus a property for converting through Kelvin detect independent inverse errors and inconsistent treatment of negative inputs? Define a held-out set of mutations that alter signs, slopes, offsets and validation boundaries. Compare a pure round-trip suite with a suite that adds exact anchors under the same test budget. Count distinct mutants detected and note equivalent changes whose output is identical by construction. One surviving non-equivalent mutant refutes the claim that the suite covers that mutation class. The outcomes here involve just the two declared seeds.

The [NIST temperature guide](https://www.nist.gov/pml/owm/si-units-temperature) provides the scale relations. The [Python fractions reference](https://docs.python.org/3.12/library/fractions.html) and [pytest parametrization guide](https://docs.pytest.org/en/7.4.x/how-to/parametrize.html) explain the two implementation mechanisms. The repository retains the versions executed, proof hypotheses and observed diagnostics.
