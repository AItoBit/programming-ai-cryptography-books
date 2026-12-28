# Build the Verso edition

Use Elan with Lean 4.25.0. From this directory, resolve dependencies and
apply the included compatibility patch to the Verso 4.25.0 HTML renderer.

```bash
lake update
git -C .lake/packages/verso apply ../../../verso-4.25-html.patch
lake build MatrixBook:literate
lake exe verso-html .lake/build/literate html
```

The patch only affects the HTML renderer. It selects Verso's public rendering
instances for the literate genre and disambiguates its name map. Apply it
once per clean checkout.

Open `html/MatrixBook/index.html` in a browser. The same entry point is in the preview ZIP.
