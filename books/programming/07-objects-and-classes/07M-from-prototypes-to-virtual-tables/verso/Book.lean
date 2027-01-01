import VersoManual
open Verso.Genre Manual

#doc (Manual) "From Prototypes to Virtual Tables" =>
%%%
authors := ["AItoBit"]
%%%

# Who wins the call?

A receipt calculator adjusts a base amount and adds a surcharge. A derived
calculator doubles the amount and uses a different surcharge. A third class
inherits the derived behavior unchanged. If that third class explicitly asks
for the base surcharge, does it also stop doubling the amount?

The answer depends on distinguishing the starting point of method lookup from
the receiver of the eventual call. That distinction explains why a parent
method can see derived state and why rereading an apparent property can change
after an override. The laboratory runs the same scenario in JavaScript,
C++ and Objective-C, then proves the relevant lookup properties in Lean 4.

You should know classes or objects in at least one of the languages, read a
function pointer declaration, and be comfortable compiling a single source file.
You can run the JavaScript implementation first to understand the trace,
then use the C++ and Objective-C versions to inspect what each compiler emitted.

# The receiver and the lookup start

The teaching example uses two operations. The base adjustment returns its
input. The derived adjustment doubles it. Base cost calls adjustment and
adds one. Derived cost also calls adjustment, then adds ten. A leaf inherits
the derived behavior. A sibling inherits base behavior directly.

For input 3, a call on the base object resolves Cost in Base. Adjustment also
resolves in Base. The total is 4. The child and leaf find Cost and Adjustment
in Child, and both get 16. The sibling finds both operations in Base, yielding 4. These four rows record the owner of the detected body, the receiver label,
and the resulting integer. This owner is a label emitted by the actual method,
so the trace checks more than the arithmetic coincidence of a return value.

A parent call starts the Cost lookup at Base while retaining Leaf as its
receiver. Base provides the outer body. When that body calls Adjustment it uses
Leaf as the receiver and ordinary dispatch begins again. It finds Child's
adjustment. The result is 7. Treating the receiver as a fresh Base object in the
parent call would give 4, which is an observable error.

# Prototype delegation in JavaScript

The JavaScript program constructs `base` and `child` as ordinary objects,
uses `Object.create(child)` to make the leaf, and gives the sibling a direct
link to base. Leaf never acquires its own Cost property. A lookup checks the
current object, then follows its prototype chain until a matching property is
found or it reaches the end. With ordinary data descriptors and no proxies,
that process is the one formalized in this book. The program uses
`Reflect.get` to retrieve the function and `Reflect.apply` to pass the original
receiver explicitly.

Those steps expose a bug that a convenient call form can hide. If you write
`const f = leaf.cost` and call `f(3)` as a plain function, the receipt's receiver
is not carried by the binding of `f`. In this module, method bodies are strict,
so a function that needs `this.adjust` fails without a receiver. The laboratory
does not bind the returned function to the owner of the property. Its owner
determines the body, and the caller supplies the receiver.

The expression `super.cost` inside the child's `parentCost` method derives
its lookup start from that method's home object. It passes the current
`this` to the resulting method invocation. Replacing just `child.cost`
leaves the earlier leaf intact and causes the next lookup on leaf to select
the new function. Base's own property is untouched. The fixture tests a
missing selector before attempting to call it.

# C++ virtual calls and a typed teaching table

The C++ implementation declares virtual `adjust` and `cost` methods in Base.
Child overrides both. The free function `dispatch` accepts a reference to
Base and sends a virtual call to the actual object. Static overload selection
fixes the meaning of the signature. The dynamic type controls which override
implements the virtual call. Ordinary single inheritance is enough for the
example. Multiple inheritance, adjustments to the object pointer, and
covariant return thunks are separate ABI cases.

Qualification is the explicit way to select the parent body here.
`Base::cost(x)` in Child's `parent_cost` bypasses virtual dispatch for that
outer call only. The call to `adjust` inside Base still uses virtual dispatch.
This explains the Leaf's result of 7 without introducing a second object.

GCC 14.2.0 on the observed x86-64 target emitted a vptr load and an indirect
call at slot offset 24 in the separately visible `dispatch` helper. The
receipt is returned through a hidden result location in that emitted
function. The byte offset depends on the target ABI and this exact class
layout. Source code that adds a virtual or changes the return ABI can change
the assembly. An optimizer may also devirtualize calls at a site where the
dynamic type is known. The presence of an indirect call in the visible
helper does not prove that every call site uses it.

For the replacement exercise, the program builds a small table of typed
function pointers and changes one entry in the child table. This is an
explicitly owned runtime structure and a second C++ dispatch mechanism.
Native C++ objects retain their original compiler-defined virtual methods.
The teaching table lets us compare replacement semantics without requiring
the native ABI to have an operation for replacing a class method at runtime.

# Objective-C selectors and replacement

The Objective-C program uses a root class and the GNU runtime without
Foundation. Square-bracket message expressions send selectors such as
`cost:` to the receiver. Clang 17 generated calls to
`objc_msg_lookup` and `objc_msg_lookup_super` on the observed GNU target.
On different Objective-C runtimes, the entry points can differ. Apple's
runtime guide explains the concepts of messaging and forwarding, while the
GNU-specific documentation defines the API used by this program.

In a regular send, the object's class starts method resolution. A superclass
send starts with the superclass of the method's lexical class and preserves
the original object. The program uses `class_getInstanceMethod` for the
missing selector case and records a clean miss without exercising runtime
forwarding or recovery. Nil receivers and dynamic method resolution lie
outside the experiment.

To replace the existing Child Cost, the program obtains the registered
implementation and method type from an Objective-C class that implements the
same signature. It passes that runtime-provided implementation to
`class_replaceMethod`. It never calls a function through a mismatched pointer
type. The next send on the already-created Leaf finds the replacement body.
The typed method operates on the shared base interface and calls Adjustment
through the actual receiver. Base still returns 4. No conclusion is drawn for
concurrent replacement or differences in cache invalidation beyond this
observed before-and-after trace.

# A proof of nearest definition

The Lean model represents a lookup path as a list of finite-context method
maps. A map from a selector to an optional body says either that it provides
that selector or that resolution should continue. In [`DispatchStudy.lookup`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L3),
an empty list has no matching method. On a nonempty list, inspect its first
map and recur on the tail only if that map misses. Termination follows from
the shorter list at each recursive call.

[`DispatchStudy.firstDefinition`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L15) has an explicit presence premise and returns
the body from the first map. [`DispatchStudy.inheritMissing`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L20) uses the matching
absence premise and reduces the lookup to the tail. Together they justify
every step of the worked leaf trace. Replacing a slot in the first map shadows
all later definitions of that selector by [`DispatchStudy.replacementShadows`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L25).
Under a distinct-selector premise, [`DispatchStudy.unrelatedSelector`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L31) proves
that applying the same replacement leaves lookup of the other selector
unchanged. The proof reduces to testing equality of the two selector keys.

In the abstract cost interpreter, you pass both the lookup chain and the
actual receiver chain. A body reached through the shorter parent chain
still evaluates its internal adjustment against the full receiver chain.
[`DispatchStudy.exerciseParent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L76) proves the resulting formula for every natural
number input. The native fixture supplies a small signed input whose
intermediate arithmetic fits in each native language. The Lean domain does
not establish a C++ or Objective-C signed-overflow policy or JavaScript
accuracy for integers outside its exact range.

# Costs and what the trace can tell you

Let the height of the abstract lookup chain be `h` and assume each map lookup
takes constant time. The model uses at most `h` queries and stops at the first
match. A precomputed fixed table can look up a known valid numeric slot in
constant time. Constructing and maintaining the table has a separate cost.
Real JavaScript engines may cache hot property lookups, Objective-C
runtimes may cache selectors, and optimizing C++ compilers may remove a
virtual call. A label in the trace establishes the method owner for those
inputs. It does not measure cache hits, latency, or cost at a polymorphic site.

The executable checks use the same fixed CSV as an oracle across all three
toolchains. The independent expected rows come from the hand calculation
above. The Lean checks additionally derive the fixture values from the
lookup rules and prove the parent and replacement formulas for all natural
inputs. Exact numerical agreement does not verify a native runtime
implementation or an optimizing compiler.

# Laboratories

## Exercise 1 · Resolve and draw the inheritance path

For input 3, predict the owners and totals for Base, Child, Leaf and Sibling.
Which path is traversed when a method is absent? Try the missing method
without allowing the runtime to crash or forward into unrelated code.

**Hint.** Leaf has no definitions of its own. Child changes both operations.

**Solution.** The owners are Base, Child, Child and Base, with totals 4,
16, 16 and 4. An absent method searches the permitted parent chain to the
end. [`DispatchStudy.exerciseOwners`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L70) and [`DispatchStudy.exerciseMissing`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L79)
check these statements. The complete JavaScript program checks callability,
the C++ teaching table uses an empty slot, and the Objective-C program
queries method presence. Native C++ has no generic named-send mechanism
for calling an arbitrary undeclared method.

## Exercise 2 · Find the two owners in a parent send

Predict both owners of the call on Leaf that starts Cost resolution at Base.
Would a test expecting only the outer owner catch a replaced receiver?

**Hint.** Trace the nested call to Adjustment separately.

**Solution.** Base is the outer owner, but Child performs adjustment. Input
3 becomes 6 before adding 1. The trace checks the owner and the value 7.
If the implementation changed the receiver to Base, it would still return
the outer owner Base but only the value 4. The executable implementations use
`super`, a qualified base call and a superclass message, respectively.
[`DispatchStudy.exerciseParent`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L76) proves the formula for any natural input.

## Exercise 3 · Install a replacement without changing Base

Predict the value for a preexisting Leaf when Child Cost now adds 100.
Then predict Base's result and say which part of the experiment can be
performed with native C++ virtual calls.

**Solution.** The leaf dispatches to the replacement, then ordinary receiver
lookup doubles 3 and obtains 106. The base object still obtains 4. JavaScript
and Objective-C actually change the method stored for Child. C++ implements
the operation in its separate owned table and keeps Base's table unchanged.
[`DispatchStudy.exerciseReplacement`](https://github.com/AItoBit/programming-ai-cryptography-books/blob/main/books/programming/07-objects-and-classes/07M-from-prototypes-to-virtual-tables/lean/Dispatch.lean#L83) proves both abstract formulas.
All three runnable sources expose the before and after rows.

```
bash code/check.sh
cd lean && lake build
```

# Evidence and an experiment that could fail

The observed versions are Node.js 24.24.0, GCC 14.2.0, Clang 17.0.0 using GNU
libobjc 14.2.0-19, and Lean 4.19.0. The exact eight rows, compiler output
excerpts and runtime package checksums are included. The tests ran natively
on Linux x86-64. No performance measurement is inferred from the assembly.

One falsifiable question is whether frequent prototype replacement widens
the latency distribution of a call site whose receiver population stays
fixed. Compare stable and repeatedly replaced methods at equal call counts
and warmup, record engine optimization and deoptimization diagnostics, and
repeat across fresh processes. If latency and code state remain the same
under replacement, the proposed invalidation effect is unsupported for that
engine and workload. Distinguish a genuine cache effect from changed code
shape, allocation, or a warmup policy that starts timing different phases.

# References

[ECMA-262, 15th edition, OrdinaryGet](https://262.ecma-international.org/15.0/#sec-ordinaryget)
defines ordinary prototype lookup and receiver forwarding, and
[SuperProperty](https://262.ecma-international.org/15.0/#sec-super-keyword)
specifies how parent property access finds its base.

[C++ working draft N4861, virtual functions](https://timsong-cpp.github.io/cppwp/n4861/class.virtual)
gives the override rules. The [Itanium C++ ABI, virtual table layout](https://itanium-cxx-abi.github.io/cxx-abi/abi.html#vtable)
describes the implementation family used by the GCC experiment.

[GNU Objective-C runtime API](https://gcc.gnu.org/onlinedocs/gcc/GNU-Objective-C-runtime-API.html)
documents the GNU runtime. Apple's
[Objective-C Runtime Programming Guide, Messaging](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/ObjCRuntimeGuide/Articles/ocrtHowMessagingWorks.html)
describes the general selector and messaging concepts.
