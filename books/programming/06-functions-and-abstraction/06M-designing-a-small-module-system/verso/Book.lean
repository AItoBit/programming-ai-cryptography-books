import VersoManual
open Verso.Genre Manual
#doc (Manual) "Designing a Small Module System" =>
%%%
authors := ["AItoBit"]
%%%

06M · Design an abstract rectangle interface and implement it with two representations in OCaml and Standard ML. Use the same observable laws to judge both.

# Can a client tell how a rectangle is stored?

A geometry client wants to construct rectangles, measure area and test containment. One implementation stores two opposing corners. Another stores an origin, a width and a height. The client should not have to change when storage changes. The first question is what the interface promises. The second is how to test the promise without smuggling a representation assumption into the client.

We use axis-aligned rectangles on a bounded integer plane. A rectangle is the half-open region from its lower x and y included to its upper x and y excluded. Endpoints between minus one million and one million are allowed. A constructor accepts ordered bounds and rejects reversed or out-of-range endpoints. Zero width or height is allowed and has area zero. Intersections return only positive-area regions. Translation may reject a displacement or a resulting coordinate outside the domain. Readers should know functions, tuples and sum types such as option. The project introduces abstract types and parameterized modules.

# Chapter 1 · Write the promise in a signature

The public signature has an abstract type t. A client cannot fabricate t with a tuple or a record. Instead it calls make and handles an optional result. The projection bounds gives the normalized public coordinates. Area, containment, translation and intersection then operate on values obtained through the interface. OCaml exposes the contract through an interface file and module ascription. Standard ML uses signatures and opaque ascription. A common client functor can be written against the signature without knowing the private types.

Inside the package a second representation signature asks only for packing and unpacking canonical bounds. The operations functor uses those conversions to implement the public laws. The corners implementation keeps the tuple. The extent implementation stores the lower corner and computes dimensions by subtraction. Unpacking adds the widths back. The functor then hides the representation again. This design avoids duplicating formulas, while the independent Python oracle still checks their actual semantics. The shared operations are deliberate. Two representations with wholly shared code could otherwise agree on the same mistaken bounds convention.

Lean's [`extentRoundTrip`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L40) and [`boundsRoundTrip`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L45) prove that these two mathematical encodings cancel. Both proofs reduce to adding a difference or subtracting the original lower bound. [`modelEquivalence`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L63) shows that area and point containment see the same coordinates after the representation round trip. [`representationIntersection`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L98) applies the round trip to both operands and preserves the overlap result. The proofs concern the normalized coordinate model. The runtime module compilers enforce abstraction and the independent replay checks the actual executable outputs.

## Lab 1 · Try to bypass a constructor

Given the tuple zero, zero, three, two, call area on it through the public Corners module. Compare that result with calling make first and then calling area on success.

Solution. The tuple is not of type Corners.t, so both negative clients fail to compile. The constructor accepts the ordered coordinates and yields an abstract rectangle whose area is six. The positive fixtures exercise the same bounds through both representations and the invalid sources deliberately try to pass a bare tuple. [`exampleGeometry`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L70) computes the area in Lean. The compile diagnostics test the module boundary directly rather than relying on translation or intersection to expose a forged shape.

# Chapter 2 · Use half-open boundaries consistently

Membership tests each coordinate against both bounds. Include the lower endpoint and exclude the upper endpoint. This makes adjacent rectangles meet without assigning an edge point to both. It also makes every rectangle with a zero extent empty under point containment. Area is the product of the nonnegative widths. At the stated coordinate limits it can reach four trillion, so the OCaml implementation returns an Int64 and the Standard ML implementation uses IntInf. Endpoint subtraction and translation fit machine integers after the declared input checks.

Intersection computes the maximum of both lower bounds and the minimum of their upper bounds. When either resulting lower bound is at or above its upper bound, the intersection is empty. The model proof [`intersectionCommutative`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L60) uses the commutativity of maximum and minimum. [`incompatibleEdges`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L91) proves that if the first rectangle's right edge is at or before the second one's left edge, their intersection is empty, with no need to reason about y. [`validArea`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L81) proves that successful construction yields a nonnegative mathematical area.

## Lab 2 · Distinguish overlap from contact

Use the rectangle from zero, zero to three, two. First intersect it with a rectangle from two, one to four, four. Then intersect it with a rectangle that starts at x equal to three and runs through y equal to two. Is the point three, one in the first rectangle?

Solution. The first overlap is two, one to three, two with positive area. The second only touches the right edge, so the intersection is empty. The point on the excluded right boundary is not contained, whereas the lower corner is. The consecutive golden inputs test overlapping and merely touching rectangles. [`exampleGeometry`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L70) and [`exampleBoundary`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L74) prove the corresponding concrete observations. If a client changes to closed rectangles, it must change both the membership rule and the contract for contact.

# Chapter 3 · Cancel translations in the differences

Translation adds the same displacement to each x bound and likewise to y. This preserves widths and heights. Returning an optional rectangle lets the module reject outputs outside its declared coordinate domain without inventing a wrapping or clipping behavior. In the Lean model the algebraic translate is defined over all integers. [`areaTranslation`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L50) proves that its result has the same area. Here the runtime law uses the theorem only after translation succeeds. [`containmentTranslation`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L56) states that translating the query point by the same displacement preserves containment under that mathematical model.

Shared test clients accept a candidate only if both constructors succeed, then query bounds, area, a point, translation, and overlap. For a valid input they also check symmetry by swapping the operands, and compare area after every successful translation. The fixtures deliberately present lower edges, upper edges, empty dimensions and invalid bounds. An executable oracle computes the expected public observation from the input integers alone.

## Lab 3 · Move a rectangle near the edge of the domain

Translate the rectangle covering the full allowed coordinate range by one in x. Does the width formula change? Does the checked program return a rectangle? Try reversing two constructor corners as a different invalid case.

Solution. Both x bounds would increase by one, leaving the difference unchanged in the mathematical formula. The translated upper coordinate exceeds the public domain, so the checked operation returns no result. Reversal instead fails construction immediately. The edge and reversed cases appear as distinct fixtures. [`exampleInvalid`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L78) checks both failures via the mathematical constructor. [`areaTranslation`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L50) explains why a successful translation inside the domain cannot change the measured area.

## Lab 4 · Design a client that does not depend on private types

Write an operation that prints the overlap regardless of whether the rectangle module stores corners or extents. What observation would detect a representation leak even if printed bounds still agree?

Solution. Parameterize the operation over the public signature, call intersect, and print the optional bounds rather than pattern matching on t. An invalid client that calls area on a bare tuple detects a representation leak at compile time. A client that matches directly on a width-height record would likewise depend on a private representation. [`representationIntersection`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/06-functions-and-abstraction/06M-designing-a-small-module-system/lean/Geometry.lean#L98) proves that converting both mathematical arguments through the other encoding preserves the result. The executable drivers instantiate the same client separately over both abstract modules and assert exact equality of their output.

# Reproduce the evidence and test a stronger claim

The corpus has 306 records, including six named boundary scenarios and 300 generated coordinate sets. Both implementations of each language agree with the Python oracle on every observation. Each compiler rejects its separate representation-leak example. The build script compiles the interface separately in OCaml and loads the signature before the concrete definitions in Standard ML. The proof audit records the closed theorems and base axioms. There is no proof that the two language compilers implement all module semantics correctly.

Each shape operation uses a fixed number of coordinate comparisons and arithmetic operations in this bounded domain, so its abstract cost is constant per rectangle. Materializing or printing a collection of rectangle observations adds work proportional to the collection size. The tests do not measure allocation or runtime optimization of the utilities. A follow-up experiment can generalize the oracle to oriented rectangles and test whether the four-coordinate contract can express supported transformations. The first rotation producing a shape that cannot be represented by axis-aligned bounds without losing containment refutes a claim that the current interface handles arbitrary rotation. That evidence would motivate a revised signature and new laws before any benchmark.

# Primary references

[OCaml 4.13 module examples](https://ocaml.org/manual/4.13/moduleexamples.html) describes signatures and functors. [The Definition of Standard ML, Revised](https://mitpress.mit.edu/9780262631815/the-definition-of-standard-ml/) is the language definition for structures, signatures and abstraction. [Standard ML Basis Library](https://smlfamily.github.io/Basis/) specifies the integer and text interfaces used here. [Lean 4.19.0 Language Reference](https://lean-lang.org/doc/reference/4.19.0/) documents the proofs and modeling tools.

