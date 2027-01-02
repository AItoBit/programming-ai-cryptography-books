import VersoManual
open Verso.Genre Manual

#doc (Manual) "Testing Claims About Developer Productivity" =>
%%%
authors := ["AItoBit"]
%%%

# A change in the dashboard

Imagine sixty-four internal projects that run a standard benchmark of routine maintenance tasks every month. Some projects adopt a new development tool before the next benchmark. Their throughput goes up. The manager who sponsored the rollout points at the increase as evidence for the tool. Meanwhile, the teams with scheduled build upgrades were more likely to adopt it, and the upgrades also affect the outcome.

We can take this argument apart in a laboratory where both potential outcomes are recorded. You will compare a treated before-and-after average, an unmatched difference of changes, and an exact-stratum matching design. You will then conceal a cause of adoption and observe what the design loses. A third experiment removes comparison projects from one stratum and forces a decision about which population the estimate describes.

Familiarity with loops, R data frames, and arithmetic means is enough to start. You will inspect one hand-computable panel before the simulation. No project records or developer activity are used. The outcome is a synthetic throughput score. Team wellbeing, quality of shipped code, collaboration and effort are separate dimensions. Forsgren and colleagues' SPACE framework makes that distinction useful in practice. Even a valid causal estimate for one outcome would support a claim about that outcome and the study population.

# Define the outcome you want to recover

A project has a baseline score, an untreated change, and a treatment effect. Its potential follow-up score without adoption is baseline plus untreated change. With adoption the follow-up score is that sum plus the treatment effect. A project can contribute only the follow-up corresponding to its actual assignment in an observational study. We retain the unused potential outcome in the simulated project table for verification. The matcher reads tier, assignment, and baseline. Neither untreated follow-up nor the actual follow-up determines the pairs.

The average treatment effect on the treated is the mean difference between treated projects' two potential follow-up scores. Here every treated project has an effect of eight points. The truth for matched treated projects is therefore also eight. This makes it easy to compare bias between samples without implying that matched and unmatched projects in a field study would share a treatment effect. The matched estimand is attached to the retained population. If unrepresented projects benefit differently, imputing their effects from the matched population requires additional assumptions.

The simplest estimate averages each treated project's observed change. Insert the outcome definition into each summand. The result is the treated effect plus the untreated change. Even randomized assignment leaves the secular change in this estimator because there is no control outcome to subtract. The second estimator subtracts the controls' mean change from the treated mean. It will remove a common trend. Its remaining bias is the difference in average untreated changes between the two groups.

The matched estimator applies that same subtraction within each pair. It matches exactly on a prespecified tier and then takes the available control with the nearest baseline, breaking ties with the smallest project identifier. Each control is removed once matched. The algorithm walks treated projects by ascending identifier, so an early decision can affect later matches. Every pair contributes one change difference. If every pair has the same untreated trend within the pair, the differences average to the average effect of those treated projects. In applications the more usual assumption concerns equality in expectation, conditional on a credible set of pretreatment variables. Equality of observed baseline scores is compatible with very different trends.

# Work a small example

Consider project one in tier zero. Its baseline is ten and its follow-up is twenty. Two controls in tier zero have baselines twelve and eight and both change by three. Give the control with baseline eight identifier two and the other identifier three. Matching chooses identifier two. The treated change is ten, and subtracting three gives seven. The synthetic untreated follow-up for project one is thirteen, so the treatment effect is seven. A fourth project adopts in tier one, with baseline ten and follow-up twenty-one. A fifth project in tier two stays untreated, with both scores ten. Tier one has no eligible comparator. The fourth project stays in the treated before-and-after estimator and is dropped by the matcher.

Across the two treated projects the observed change is twenty-one points and the average is ten and a half. The three controls contribute six points of combined change, so their average is two. The unmatched difference of changes is eight and a half. In this fixture both treated projects have a known seven-point effect. Greedy matching reports seven for one matched project and retains one of two treated projects. Its controlled comparison is about project one. Reporting both retention and the estimate prevents an exact result on the retained projects from appearing to resolve the missing comparison in tier one.

Now keep a single pair at baseline five. Give the treated project follow-up twenty-two and its control follow-up eight. They are exact baseline matches. Suppose the treated project's untreated follow-up would be fourteen. Its effect is eight, but the matched difference is fourteen. The extra six points are the difference between untreated trends of nine and three. An arbitrarily small baseline distance cannot detect that bias.

# Explain the design as code

A simulated panel has four tiers with sixteen projects per tier. Higher tiers have a higher expected baseline and a higher untreated trend. The tier may be thought of as a prespecified combination of factors such as project scale and planned upgrades. Adopt exactly two, four, six, or eight projects in the successive tiers. For the observed-confounding design, draw a ranking independent of the baseline and trend perturbations in the model. Select the first projects in the tier ranking. Use the same ranking rule in both implementations. The combination of higher uptake and higher untreated trend confounds an unadjusted comparison.

In the hidden-trend design, half of each tier has unrecorded readiness and receives twelve additional points of untreated trend. Select these projects first, with the ranking breaking ties. The matcher still sees the same labels and outcomes as ordinary inputs, but it has no access to readiness. The third design instead adopts all sixteen projects in the highest tier and uses the original assignment mechanism in other tiers. It gives an overlap failure we can see before examining follow-up scores.

The portable random stream uses multiplication by 16807 modulo 2147483647 from the seed. Python uses exact integers. R uses ordinary doubles in this calculation, and the largest integer product stays below the exact-integer range of that representation. The generator provides reproducible synthetic draws. It is not an assertion about independent samples from a real population. The engineered hidden priority and treatment quotas guarantee the design differences independently of small random variations.

Naive means require one pass over the projects. Stratification builds buckets in linear time. The greedy rule scans the eligible controls for each treated project and removes the chosen row. It uses quadratic worst-case time and linear auxiliary space within a panel. A sorted structure keyed by baseline could search both neighbors in less time, but removal and tie order must preserve the reference trace, and coincident baselines must remain distinct by identifier. A global minimum-distance matching can improve the total baseline distance. It changes the algorithm and can select different counterfactuals, so it needs its own comparison.

# Formalize the central claim

The [Lean library](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/lean/MatchedDesign.lean) defines a project with integer baseline, untreated trend, and effect. `change_decomposition` expands the observed change into trend and effect. `pair_bias` assumes the comparison project's effect is zero and states that a pair difference equals the treated effect plus the trend imbalance. `equal_trend_identifies` adds equality of trends and cancels the remaining term. Finally `equal_trend_sum` requires those two conditions for every member of a list of pairs. Its induction splits the sum into the head and tail, uses the pair claim at the head, and applies induction to the tail. Dividing these equal sums by the same positive pair count yields equality of means. An empty pair set has equal totals of zero and leaves the mean undefined.

The Lean function `choose` filters by tier, traverses eligible controls, and retains the closest baseline, preferring the smaller identifier on equal distances. `no_support` assumes the filter gives an empty list and proves the selection is absent. The fixture theorems check the actual small decisions and effects. Runtime tests and independent Python and R comparisons check the administration of the declining set of available controls and generation of the panels. The proofs do not certify that a real measure of readiness is absent or sufficient, and there is no verified compiler relation from Lean to R or Python.

# Reproduce and audit the experiment

From the volume directory use `bash code/check.sh`. The [Python implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/code/study.py) saves all potential-outcome rows, stable pairing identifiers and distances, and exact integer summaries. The [R implementation](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/code/study.R) independently constructs the panels and matches on the same information. It checks all exact aggregate fields against Python before computing means and percentile intervals. The [runtime log](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/evidence/runtime.log) shows the actual language versions, test outcomes, and comparison. To reproduce only one stage, run `python3 code/study.py data`, then `Rscript --vanilla code/study.R`. Both languages are required by the project fiche.

Inspect the [panel table](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/data/panels.csv), [pair audit](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/data/pairs.csv), [independent R aggregates](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/data/r-summary.csv), and [bias summaries](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/data/bias.csv). IDs are unique within a panel. The use of the potential untreated score is confined to the diagnostic truth calculation. In the synthetic table you can verify that subtracting it from the post score gives eight for each treated project. Run `lake build` in the Lean directory for the named theorem and axiom checks. The Verso project's toolchain and dependencies are pinned in its source directory.

We use forty independent seed indices per design, with the same indices across design variants. Each seed yields one panel and one bias for each estimator. Bias here is estimate minus mean potential-outcome effect for the estimand in question. The matched interval resamples whole panels, draws forty bias values per replicate, and recomputes the mean for three thousand replicates. Use ordinary type-seven quantiles for its endpoints. Resampling projects individually would break the assignment quotas and scramble the matching dependence. The interval describes Monte Carlo variation under this generator. It cannot justify inference about observed organizations or address unknown confounding there.

# Results and competing explanations

hidden: retained fraction 1.000. Mean bias was +25.05 points for the treated before-and-after estimator, +12.42 for the unmatched difference of changes, and +10.16 for matching. The 95 percent percentile interval for mean matching bias was +9.89 to +10.43 points. Mean paired absolute baseline distance was 2.02 points.

no overlap: retained fraction 0.429. Mean bias was +14.47 points for the treated before-and-after estimator, +7.05 for the unmatched difference of changes, and +0.26 for matching. The 95 percent percentile interval for mean matching bias was +0.01 to +0.51 points. Mean paired absolute baseline distance was 1.21 points.

observed: retained fraction 1.000. Mean bias was +13.10 points for the treated before-and-after estimator, +3.77 for the unmatched difference of changes, and +0.11 for matching. The 95 percent percentile interval for mean matching bias was -0.09 to +0.31 points. Mean paired absolute baseline distance was 1.81 points.

Read the observed-confounding result as a conditional design check. The model supplies the relevant tier and leaves a control pool in each tier. Within-tier matching can reduce bias relative to a global comparison because both groups then use the matched treated distribution of tiers. Residual bias from random variation does not demonstrate a causal failure. Compare its magnitude with the hidden-trend design, where the program deliberately puts untreated change inside the assignment mechanism. That is direct counterevidence to the claim that good baseline matches establish comparable trends.

For the no-overlap design, report the lost stratum and retain the same number of matches in the other tiers. The retained fraction is twelve of twenty-eight. The equal effects used here mask how much an unmatched stratum could change the target. Setting only tier-three effects to twenty in that design would move the full treated target from eight to about fourteen point nine, while the matched target would stay eight. The difference follows by weighting sixteen effects of twenty and twelve effects of eight. This is a calculated sensitivity example, with exact effects and weights taken from the stated model rather than a new execution.

A falsifiable extension is that halving the hidden readiness effect will approximately halve the mean matched bias with the same assignments and base panel draws. Vary only the hidden trend increment in the follow-up equations. Match pairs again without inspecting the outcomes. If the pairing changes, a follow-up value has leaked into matching or into seed generation. Compare bias curves before changing any matching criterion. In a real study, pretreatment repeated outcomes might offer a negative-control trend comparison, but a visible pretrend imbalance signals risk more reliably than a quiet comparison proves identification.

# Exercises and verified solutions

## Attempt the designs

Exercise one. Reproduce the equidistant match in the five-project example. Calculate each of the three estimates and say which two require follow-up controls.

Exercise two. Recover how many treated units lack a counterpart in the same tier in the no-overlap design. Decide whether deleting the missing stratum changes the population targeted by the matched comparison.

Exercise three. Let the two-project, equal-baseline example have the stated follow-ups and untreated outcome. Calculate the matched effect, the true effect, and the bias. Decide which identification hypothesis fails.

## Solution to the matching exercise

The two tier-zero controls are at distance two. Identifier two wins the tie. The treated before-after mean of ten and a half needs no comparison project. The unmatched comparison subtracts the control mean two, yielding eight and a half. The matched comparison subtracts the winning control's change three from the treated change ten, yielding seven for project one. Lean checks the selected identifier with `tie_solution` and the pair estimate with `simple_solution`. The [Python tests](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/22-software-engineering-process/22D-testing-claims-about-developer-productivity/code/test_study.py) and the R checks assert the exact sums and counts.

## Solution to the overlap exercise

The first three tiers retain two, four, and six treated projects. Sixteen tier-three projects have no eligible control, leaving twelve of twenty-eight. The matched target is the mean causal effect on the twelve retained projects, even though the simulation draws the same causal effect for the excluded sixteen. In the small fixture, `overlap_solution` proves the absent match. `no_support` establishes the selection behavior for all empty eligible lists. Both executable implementations check the larger retained count.

## Solution to the hidden-trend exercise

The treated change is seventeen and the control change three, yielding fourteen. The effect is twenty-two minus fourteen, or eight. The resulting bias is six. The missing condition is equal untreated trend, since the hidden change raises the treated trend from three to nine. Lean's `hidden_solution` evaluates the case and `pair_bias` explains the source of the discrepancy. The two language implementations reproduce the exact estimate and truth in their exercise checks.

# Sources

Rosenbaum, P. R. and Rubin, D. B. (1983), The Central Role of the Propensity Score in Observational Studies for Causal Effects, Biometrika 70(1), 41–55. [Author archive record](https://dash.harvard.edu/entities/publication/73120378-852d-6bd4-e053-0100007fdf3b). This laboratory uses exact tiers rather than estimating a propensity score. The paper explains why matching balances observed covariates under the stated assignment conditions.

Forsgren, N., Storey, M.-A., Maddila, C., Zimmermann, T., Houck, B., and Butler, J. (2021), The SPACE of Developer Productivity, ACM Queue 19(1). [ACM Queue article](https://queue.acm.org/detail.cfm?id=3454124).

R stats manual, [Sample quantiles](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/quantile.html). The runtime log records the exact R version used for the type-seven interval endpoints.
