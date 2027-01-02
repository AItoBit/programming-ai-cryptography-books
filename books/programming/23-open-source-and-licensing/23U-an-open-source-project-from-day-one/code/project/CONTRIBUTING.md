# Contributing to FairShare

Clone this repository into a fresh directory and record the base revision with
git rev-parse HEAD. Run python -B -m unittest discover -v before changing code.

For a first contribution, add the optional nonnegative offset described in the
book. Keep existing calls compatible. Add a regression for an offset near the
last seat and one for a rejected negative offset. Update the examples. Review
git diff, use git add for the intended files, commit, and inspect git show HEAD.

A maintainer should review the diff and rerun the tests in an independent checkout
before accepting the change. Do not include outputs or editor state in the commit.
