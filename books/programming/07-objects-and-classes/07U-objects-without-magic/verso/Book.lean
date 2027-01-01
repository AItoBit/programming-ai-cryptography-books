import VersoManual
open Verso.Genre Manual

#doc (Manual) "Objects Without Magic" =>
%%%
authors := ["AItoBit"]
%%%

# The editor starts with a gesture

A small drawing editor should let you drag to make a rectangle, switch
tools to make an ellipse, click the object you see on top, then move it
and undo the move. Each operation looks simple in isolation. The trouble
starts when rendering, selection and undo disagree about the identity or
position of an object. If the displayed ellipse is on top but clicking its
center selects the rectangle underneath, users encounter a contract
failure. A class hierarchy by itself cannot prevent it.

This book assumes basic Java or C#, the ability to run a shell command,
and familiarity with lists and functions. You will implement both language
versions of an editor whose behavior can be replayed from a text file.
The user interface is a command stream. The visual output is SVG. The
same program also serves as an interactive line-oriented editor, so a
graphical event toolkit is not required to reproduce a bug.

# Three different responsibilities

The editor has a tool, a scene, and an undo stack. The tool negotiates the
meaning of a gesture. A drawing tool turns two points into a shape. The
selection tool treats equal endpoints as a click and distinct endpoints
as a drag starting at the hit-tested object. The scene stores the ordered
shapes and the selection. The stack stores previous scenes after
committed edits.

The Java `Tool` and C# `ITool` interfaces each expose one operation,
`gesture`. A call site sends the same two points to whichever object is
currently selected as the tool. The Java implementation uses an enum
with two immutable draw-tool instances plus the selection object.
In C#, instances of a small construction class carry the choice
between rectangle and ellipse; a separate class implements selection.
Both have the same behavior at the command boundary.

A shape also has its own interface. It carries an immutable identifier
and bounding box, answers a hit test, can return a moved value, and
serializes itself as a visible element. The shared pipeline invokes
`hit` and `svg` on each shape through that common interface. It does not
need to identify the concrete shape before delegating. A drawing tool
constructs the shape and the scene owns it. Subsequent edits produce an
entire replacement scene reference.

An interface is a promise about which messages a caller may send. It is
not a proof that two implementations share a meaning. The geometry,
paint order and command transcript provide that separately.

# Geometry without a floating-point surprise

The command parser admits integer coordinates between −1000 and 1000.
A drag can go in either direction. Normalize the corners with minimum
and maximum, then require positive width and height. For a rectangle,
any point on or within its bounds is a hit.

An ellipse shares the bounding box. Its center and radii can be
half-integers, so keep the computation in doubled coordinates. Write
`w` and `h` for the box width and height. Define `dx` as twice the
horizontal distance from the left edge minus `w`. Define `dy` the same
way using the top edge and `h`. The point is in the ellipse exactly
when the following expression holds inside the box.

```
dx*dx*h*h + dy*dy*w*w <= w*w*h*h
```

The usual ellipse equation is a sum of two squared normalized offsets
bounded by one. Dividing the inequality above by the positive product
`w*w*h*h` gives that equation. Conversely, multiplying the standard
equation by that product yields the integer test. Since the values are
exact, Java and C# need no agreement on rounding near the boundary.

Inside a valid box, each doubled offset has absolute value at most 2,000.
The proof [`DrawingEditor.doubledOffsetBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L211) uses the fact that the point
lies between the box endpoints. With the width and height bounded as
well, [`DrawingEditor.ellipseIntermediateFits`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L215) bounds the sum of products
by 32,000,000,000,000, below the positive range of a signed 64-bit integer.
The code tests the box before evaluating the polynomial and widens the
integer operands. To serialize a half-integer such as −0.5, preserve the
sign separately before formatting its magnitude.

# One order for painting and another for searching

The scene list is stored in painter's order, back to front. The renderer
walks the list forward and emits a rect or ellipse element for each shape.
SVG draws later entries over earlier entries. The renderer adds a
selection outline to the matching ID. The outline is decorative.
Picking follows the filled geometry, inclusive of its boundary. It does
not use the stroke outside the fill.

Picking walks the same list in reverse and returns the first hit. In the
Lean specification [`DrawingEditor.pick`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L47) the recursion first checks the
suffix of the list and consults its head only if that suffix misses.
[`DrawingEditor.pickedMember`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L54) proves that a successful pick names an
actual hit in the scene. In [`DrawingEditor.pickTop`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L72), append a shape at the
frontmost position and assume it hits the point. Induction over the
background list then proves that the frontmost shape is returned. This
ties the definition of picking to the renderer's order. It does not need
any statement about the purity of the browser.

A drag beginning in empty space changes nothing. A click in empty space
clears selection but does not modify paint order or create undo history.
Moving a shape changes its bounds and selection while preserving the
position of its identifier in the list. That is
[`DrawingEditor.movePreservesPaintOrder`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L85). Translating adds the same
quantity to opposite edges, so subtracting those edges yields the same
width and height. [`DrawingEditor.shiftKeepsSize`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L161) proves the two
differences explicitly.

# Undo belongs to the document

The undo command should reverse the last document mutation. In this
editor, changing tools and clicking to select are not document mutations.
Drawing or moving a shape first validates the new geometry, records the
current scene, and then replaces the visible scene. Undo pops a stored
scene. It restores the geometry and the selection recorded for that
particular edit. It does not roll back the active tool.

This is a snapshot design. The list is copied at a mutation boundary, and
individual immutable shapes can be shared. If a move changes a mutable
object that is also referenced by an old scene, the undo stack can
quietly lose its ability to recover the old geometry. That is why the
model exposes a shape's replacement operation rather than letting the tool
mutate its coordinate fields.

[`DrawingEditor.undoCommit`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L119) proves that undo immediately after a scene
commit recovers the old state, with the same tool and next ID when the
commit itself does not change them. Drawing consumes a new ID.
[`DrawingEditor.undoKeepsToolAndId`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L124) then explains why undoing a draw cannot
make its ID available again. The precondition of
[`DrawingEditor.freshIdFree`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L168) states that every existing ID is below the
supply, and [`DrawingEditor.freshAppendPreservesBound`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L176) shows that appending
the shape and advancing the supply preserves that invariant. The native
counter rejects an overflow rather than allowing reuse. The abstract
counter is an unbounded natural number.

Selection and rendering are linear in the number of shapes in the worst
case. Rendering needs one pass to determine the view box and one to emit
elements plus time for string output. A mutation copies a list of references
and thus takes linear time and extra storage. An undo pop is constant time
before the next render. If `u` snapshots have scene sizes `n_i`, retained
list slots can reach the sum of those sizes, despite structural sharing of
individual shapes. For a first editor this is easy to check. For a large
one, persistent vectors or inverse edits can reduce storage at the cost of
a different proof obligation.

# Commands to reproduce the drawing

The command protocol accepts `tool rect`, `tool ellipse`, or
`tool select`. Use `drag x1 y1 x2 y2` to send the active tool a gesture.
`state` prints the number of objects and the selected identifier, or
a hyphen if none. `svg` prints the drawing. `undo` is a no-op on an
empty stack. A line starting with a hash is a comment. The protocol
rejects malformed commands with line number and exit status 2. The
validity check occurs before an invalid shape can enter either scene
or history.

```
bash code/check.sh
cd lean && lake build
```

To work with one language independently, from the volume root run either
set of commands. The script in `data/drawing.txt` contains both state and
SVG commands. If you want a standalone SVG file, feed a script with just
one `svg` command and no `state` commands.

```
javac --release 21 -d /tmp/drawing-java code/java/Editor.java
java -cp /tmp/drawing-java Editor < data/drawing.txt
(cd code/csharp && dotnet build -c Release)
dotnet code/csharp/bin/Release/net8.0/Editor.dll < data/drawing.txt
```

# Laboratory and solutions

## Exercise 1 · Pick through an overlapping bounding box

Draw a rectangle from (8,8) to (0,0) and then an ellipse from (2,2) to (8,8).
Switch to select and click (2,2) and (5,5). Which IDs should those clicks
select?

**Solution.** The reversed rectangle drag normalizes to the same bounds as
a drag starting at (0,0). The first click is at the corner of the ellipse's
box. Its doubled offsets both have magnitude 6, so after normalization
the two squared terms sum to 2 and it misses the ellipse. That point lies
inside the rectangle, ID 1. The second click lies at the ellipse center,
so the topmost shape, ID 2, is selected. This fixture is run through the
native tool interface in both languages. [`DrawingEditor.exerciseOverlap`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L194)
checks the exact IDs for the mathematical model.

## Exercise 2 · Move and undo a shape

Starting with those two shapes and the ellipse selected, drag from (5,5)
to (6,7) under the select tool and render the scene. Undo once and render
again. What is the center of the ellipse and what is the render order?

**Solution.** Add (1,2) to both bounding corners. The center moves from
(5,5) to (6,7). The renderer still outputs rectangle 1 before ellipse 2.
Undo brings back center (5,5) and the selected ellipse. The handwritten
SVG transcript gives both centers and the expected view boxes. The checker
compiles Java and C#, runs the same command script, and compares both
transcripts byte for byte. [`DrawingEditor.exerciseMoveAndUndo`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L198) checks the
order and the restored scene after this worked gesture.

## Exercise 3 · Make a new edit after undoing

Undo the move and then both creations. Make an ellipse from (−4,−3) to
(1,2) and render it. Show why the renderer must handle negative
half-integers. Finally try a zero-width box and a move that would place
a shape beyond 1000.

**Solution.** The new object is ID 3 because the ID supply did not roll
back. The center is (−1.5,−0.5) and both radii are 2.5. These doubled
coordinates are the values in [`DrawingEditor.exerciseOddCenter`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L224).
[`DrawingEditor.exerciseNewBranch`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L203) checks the new ID after undo.
[`DrawingEditor.exerciseRejected`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07U-objects-without-magic/lean/Drawing.lean#L207) checks degenerate or out-of-bounds
draws mathematically. The native negative cases also exercise invalid
tokens and an actual movement beyond 1000. They check that the process
reports failure without emitting any new scene. Their source is
`code/verify.py`, and the successful branch's SVG is in
`data/drawing.expected.txt`.

# Correspondence and further measurement

The recorded run compiled Java with Temurin 25.0.5.1 targeting Java 21, and
executed it with OpenJDK 21.0.13.1. It compiled C# 12 with .NET SDK 8.0.419.
The two builds agreed on the exact golden transcript and eight rejected
inputs. Four deterministic randomized traces contributed 384 state
observations and 388 SVG snapshots. The independent Python model uses
rational division for ellipses, comparing geometry and XML element order
against both native outputs. It does not reuse their integer
cross-multiplication. The kernel proofs and tests cover distinct claims.
There is no formal proof about the parsers, string templating, browser
rasterization or compiler correctness.

One measurable next question is whether persistent snapshots reduce peak
live storage while preserving the ordinary editing latency. Build two
editors obeying the same protocol, replay fixed sequences dominated by
moves on drawings of increasing size, and measure wall-clock latency and
allocations on each runtime. The hypothesis that snapshots are the main
cause of growth fails if renderer allocations dominate or if measured
memory does not follow retained list size. Include repeated tests with
rendering disabled and measure after an equal number of committed
mutations to separate those effects.

# References

[Java Language Specification, Java SE 21, Interfaces](https://docs.oracle.com/javase/specs/jls/se21/html/jls-9.html)
covers interface contracts and sealed interfaces.
[Java SE 21 ArrayDeque](https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/util/ArrayDeque.html)
documents the stack implementation used by Java.

[C# interface reference](https://learn.microsoft.com/en-us/dotnet/csharp/language-reference/keywords/interface)
and the [C# records reference](https://learn.microsoft.com/en-us/dotnet/csharp/fundamentals/types/records)
describe member contracts and value-based equality. The executable project
pins C# 12 and a fixed .NET SDK.

[SVG 2, Basic Shapes](https://www.w3.org/TR/SVG2/shapes.html)
defines rectangle and ellipse geometry. The
[SVG 2 rendering model](https://www.w3.org/TR/SVG2/render.html)
describes the painter's model used for the emitted order.
