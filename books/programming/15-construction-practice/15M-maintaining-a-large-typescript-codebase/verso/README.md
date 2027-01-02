# Build the book

Use the Lean toolchain in this directory. Run `lake build manual` and
`lake exe manual` here. From the volume root, run
`python verso/portable.py verso/_out/html-single`,
`python pdf/build.py verso/_out/book.json`, and
`python pdf/check_formats.py verso/_out/book.json`.
The PDF exporter requires ReportLab and the parity check uses Poppler.
