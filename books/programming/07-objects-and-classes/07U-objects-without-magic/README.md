# 07U · Objects Without Magic

The catalog calls for Java and C#. Both implementations provide an interactive
command stream for drawing rectangles and ellipses, selecting and moving the
topmost shape, undoing edits, and rendering the scene as SVG.

| Artifact | Path |
|---|---|
| PDF | [pdf/07U.pdf](pdf/07U.pdf) |
| Verso and generated HTML | [verso/](verso/) |
| Java source | [code/java/Editor.java](code/java/Editor.java) |
| C# source | [code/csharp/Program.cs](code/csharp/Program.cs) |
| Formal model | [lean/Drawing.lean](lean/Drawing.lean) |
| Runnable script and golden result | [data/](data/) |
| Recorded builds and tests | [evidence/](evidence/) |

The Java build uses `javac --release 21` and runs the result on Java 21.
The C# project selects language version 12 and SDK 8.0.419 with no package
feeds. The formal library uses Lean 4.19.0. For both compiled implementations
and the cross-version protocol tests, run `bash code/check.sh` and
`(cd lean && lake build)`. The harness optionally accepts `JAVAC`, `JAVA`
and `DOTNET` executable paths. It uses Python 3's standard library.

The Lean library covers the editor's mathematical state, hit tests and
selected invariants. Runtime conformance is checked against rational
geometry and the SVG document model.
