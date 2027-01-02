import VersoManual
open Verso.Genre Manual

#doc (Manual) "Do Mutation Scores Travel Across Projects?" =>
%%%
authors := ["AItoBit"]
%%%

# Say what the denominator counts

A team can run four tests on a calendar package or four tests on a text package. Each package has a mutation score. Can the team use the larger number to decide which test suite is better? The answer depends on what each mutator changes, how many cases were sampled, which changes can be detected at all and how many operations are in the denominator. This book treats each of those choices as an explicit part of the experiment.

You need Java methods, simple Python collections, and the meaning of a median. We implement two small, unrelated libraries using independent public contracts. Java evaluates the programs and their deliberately seeded changes. Python generates cases and verifies expected outputs. R computes summaries for fixed budget prefixes. Lean proves the two mathematical equivalence claims and a property of increasing an already selected test prefix. The libraries are intentionally synthetic so that every change and every comparison can be inspected.

# Match each family to an independent oracle

The calendar family exposes Gregorian leap-year status, days in a month and the one-based day of the year. Use eight years that include century years divisible by 100 but not 400, together with a century divisible by 400, ordinary leap years and an ordinary common year. For every month, test its length and use the first and last day for ordinal calculations. Python uses its calendar and date APIs rather than borrowing any Java implementation.

The text family exposes the number of equal-character runs, the longest run and the number of occurrences of lower-case a. Enumerate all strings over a and b up to length four, including empty input. A run is a maximal consecutive block of the same character. For the string abbb, there are two runs and the longest has length three. The independent Python reference groups adjacent equal characters and counts the chosen letter directly. This domain is large enough to include leading, trailing and repeated letter cases without treating language-specific Unicode behavior as part of the experiment.

The calendar core enables only leap-year status, and the text core enables only run count. Each extended version enables all three operations in its family. Size is defined as the number of enabled operations. The laboratory changes that proxy and the corresponding mutation inventory together. Larger production projects differ in many other ways, including coupling, lines of code and test infrastructure. The observed changes in score are conditional on this experimental definition.

# Construct identifiable changes

For calendar leap years, the century mutant applies the divisible-by-four rule without the century correction. A year such as 1900 exposes it, while 2000 does not. A second leap mutant permutes the order of two pure Boolean predicates. It returns the same Boolean for all inputs. The separate month mutant gives April 31 days. The ordinal mutant accidentally starts counting at zero. They affect different operations by construction, since the month and ordinal functions use the unchanged helpers where necessary.

For text, the run-count mutant forgets the first run. The empty string still produces zero and the string a changes from one to zero. The equivalent mutant adds zero to the correct count. In the longest-run method, the mutation forgets to commit the last run. A string ending in a long run such as abbb distinguishes it. The final mutant stops the letter-count scan before the last character. It disagrees on aba and can agree whenever the last character is b.

A case kills a mutant when the observed output differs from the expected baseline. Before computing these differences, compare every Java baseline with the independent reference. This is essential because a discrepancy in the original would otherwise be misclassified as a successful detection. Keep per-case outcomes and mutant names so that another reader can trace a score back to its observations.

# Vary budget, size and equivalent changes

For each family and size, construct a stable case list and shuffle it with four predeclared seeds. Use nested prefixes of one, four and sixteen cases, capped at the corpus size, and then the full corpus. A prefix that detects a mutant still detects it when later tests are added. The number of additional kills may depend on case order and on which operations appear in the prefix. Record the actual number of selected cases rather than recording sixteen for a core calendar corpus with only eight cases.

Report two scores. The raw score divides detected changes by every eligible change. The adjusted score excludes only the changes whose equivalence has been established for this project. With the full core suites each family detects its one distinct defect out of two changes. The extended suites detect three distinct defects out of four changes. Thus the raw fractions at the full budget are one half and three quarters even though both adjusted scores reach one. The apparent improvement in raw score can arise merely from distributing an unchanged equivalent mutation across a larger inventory.

The R summary reports minima, medians and maxima over the four case orders for each family, size and budget. The range quantifies sensitivity to this chosen order perturbation. It is not a sampling interval for real projects. Different budgets can favor a defect caught by a frequent simple case over another that requires a special calendar year or a specific trailing character. A measured rank in a single prefix is consequently a limited observation.

# Establish the mathematical claims

In `lean/Mutation.lean`, `calendar_equivalent` uses commutativity of conjunction. Each predicate is pure and terminates, so evaluation order does not introduce another observation under the declared model. `text_equivalent` applies the additive identity to a run count. Counts in the native test are bounded by small string lengths and none can overflow. Mutants that merely survive a finite run are not thereby equivalent. Our denominator adjustment applies only to these separately proved changes.

The proposition `nested_budget` views a mutant's outcome as a Boolean list. If an early list contains a detection, concatenating any later list leaves that occurrence in place. The proof uses the fact that a disjunction over concatenated lists is the disjunction of their separate scans. It requires the same mutant and unchanged prefix. Replacing a budget with an independently reordered sample does not satisfy that hypothesis. This model does not verify the Java compiler, the reference implementations or R's CSV reader. The actual cross-language checks and the analysis script address those parts experimentally.

A single calendar call uses at most twelve month steps. Text operations take linear time in string length. Evaluation of n cases across m mutants costs n times m program calls, plus baseline and reference evaluation. Once the kill table exists, measuring a prefix can reuse it without rerunning the programs. That separation prevents an analysis of budget from adding unequal perturbations to execution.

# Exercises

**Find the distinguishing date.** Compare the original and century mutant on 1900 and 2000. Give the mathematical reason for both outcomes and inspect the matching Java evidence.

**Find the smallest distinguishing string.** Compare the empty input and a one-character input for the missing-first-run change. Explain why the empty case is necessary but insufficient as a regression test.

**Recompute the full-budget scores.** Give the raw and adjusted scores for the core and the extended variants. Explain which extra hypothesis permits the adjusted denominator.

# Worked solutions

**Find the distinguishing date.** The year 1900 is divisible by four and one hundred but not four hundred, so only the wrong version calls it a leap year. The year 2000 meets the four-hundred exception, so the original and mutant agree. The Python oracle, Java calls and `century_witness` establish these results at their stated levels.

**Find the smallest distinguishing string.** The empty string has no first run, so both methods return zero. A one-character string has one run and no transitions. The faulty result is zero. The selected inputs run through Python and Java, and `text_witness` proves the two tiny cases for the abstract run-count model. Zero characters is the only smaller length.

**Recompute the full-budget scores.** The core raw score is one half, while the extended raw score is three quarters. Excluding the one proved equivalent change in each inventory yields one in both cases. `finite_score` compares the two raw fractions by multiplying by the positive denominators. The Python budget script and R report verify the observed numerators and denominators.

# Formulate a portability test

Freeze a larger cohort of libraries and a common technique for selecting mutation operators. Use separate teams to review equivalence and select workloads. Compare the distribution of family rankings at equal actual test budgets, holding the size proxy and mutation family fixed where possible. Explicitly report surviving changes whose equivalence is undecided. A reproducible ranking reversal after such matching would refute a claim that the scores travel unchanged across those libraries. The four-case-order analysis in this chapter isolates reasons a reversal can occur. It does not estimate how often it happens elsewhere.

Rebuild the project with `bash code/check.sh`. Inspect the CSVs to connect the hand examples, the mutation inventory and the R summary. The primary reference by Just and coauthors studies how mutants relate to real faults. That study motivates careful scope and labelling. This project makes a smaller comparison of the sensitivity of a score to the conditions under which it was observed.
