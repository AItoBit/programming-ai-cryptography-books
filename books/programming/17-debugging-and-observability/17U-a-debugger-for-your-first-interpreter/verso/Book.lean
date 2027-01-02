import VersoManual
open Verso.Genre Manual

#doc (Manual) "A Debugger for Your First Interpreter" =>
%%%
authors := ["AItoBit"]
%%%

# Find the missing contribution

The sum from one to three is six. Our recursive interpreter sometimes reports four. Both the caller and the recursive child had valid inputs. The useful question is which suspended addition never ran. This book builds a tiny interpreter and debugger around that question. You need a working knowledge of Python lists and function calls. Everything needed to see the failure fits into the four instructions of this machine.

Define sum of zero as zero. For a positive integer n, calculate the sum for n minus one, then add n. A frame stores its argument n, a program counter and the value most recently computed by that frame. The machine holds the frames in a list from oldest to newest. The newest frame's instruction is the next one to execute. Frames that called a child remain suspended in the list so their work can resume when the child returns.

# Separate the instructions from the controls

The base instruction decides whether to return the zero value or to advance to the call. The call advances the current frame's counter to add before pushing a fresh child with argument one smaller. It advances first because a returning child should resume the pending addition instead of making the same call again. Add combines the child's result with the frame's own argument. Return removes one frame and passes its value to the caller if one exists. When the stack becomes empty, the returned value becomes the machine result.

An ordinary call increases the frame count by one. An ordinary return decreases it by one. Base and add leave the frame count alone. While descending, each child receives a strictly smaller natural number. That guarantees progress to the base case. While unwinding, each return removes a frame and each resumed frame takes only an add and a return. This gives a stronger debugging check than simply comparing a final value. The trace can identify the first step that violates the expected stack change.

A breakpoint is a pair consisting of an argument and an instruction name. Running checks for a breakpoint before executing the instruction. A stopped instruction therefore remains pending. A single step deliberately executes that instruction regardless of breakpoints. Stack inspection copies the frame fields into an ordinary list. It does not give the debugger a mutable alias to the machine frames. Continue after stepping to avoid immediately stopping again at the same state.

# Reconstruct the wrong return

Start with n equal to three and stop before adding in the frame whose argument is two. By then, zero has returned zero and one has added one. The top frame has argument two, its counter points to add and its incoming value is one. The bottom frame has argument three with an unfinished addition. Advancing one step computes three in the current frame. Its return feeds three to the final frame, which adds three and returns six.

Now enable the deliberate wrong-return switch. On the return from the frame for one, the interpreter wrongly discards its caller, the frame for two, before forwarding the value. The trace records the stack of arguments three, two, one before that step. It records only three after the step. The skipped frame would have added two. The last frame thus receives one and produces four. The desired breakpoint at argument two is never reached. Both the missing stop and the two-frame decrease are evidence about where the computation diverged.

To debug a fresh failure, record the same input and compare trace entries until the first unmatched normal transition. A slow but effective method is to inspect the entire stack at each event. After finding an unexpected pop, look above it for the call that created the discarded frame. This backward walk identifies the outstanding work without assuming that the final returned value reveals which frame disappeared.

# Use a mathematical continuation

At the start of the unwind phase, pending additions can be represented by a list of natural numbers. The function called unwind in the proof library takes this list and the current child result. The empty list returns that result. Otherwise the function adds the head and processes the remaining list. The declaration `unwind_append` states that processing a concatenated list gives the same result as first processing one segment and then the other.

The statement `saved_caller_contributes` isolates the amount added by a preserved frame. For an empty list of later frames it follows directly from addition. For a nonempty list, the first later addition can be commuted past the contribution of the saved frame. The induction hypothesis moves that contribution across the remaining list. Positivity then gives `positive_caller_matters`: dropping a positive frame strictly lowers the result. The concrete witness `traced_outputs` contrasts unwinding with frames two and three against unwinding with only frame three. These claims assume exact natural-number addition and model only the pending additions. The executed trace separately checks program counters, breakpoints and delivery of child results.

# Account for the cost of observation

The run takes four actions for each positive argument and two at zero. The Lean statements `trace_growth` and `zero_case` express the counting rule, and the tests compare it against observed traces for arguments zero through forty. The frame stack requires linear memory in the input argument. A recorder that stores two whole stacks at every instruction can retain quadratically many frame records. The examples intentionally choose small inputs. A streaming debugger that records just the changed frame and emits a periodic snapshot could reduce that cost. It would need separate replay tests to show that reconstructed states match the full snapshots.

A trace is evidence for the selected program and recording mode. The single faulty variant isolates a missing return continuation. Other defects can produce the same final number. For example, a wrong subtraction in an add handler could also lower the result. The first structurally invalid return in the present trace distinguishes these explanations for this run.

# Exercises

**Stop before the addition.** For input three, predict the argument, next operation and value in the frame for two when the debugger stops before add. Advance by one instruction and record the new value.

**Explain a missing stop.** Set the same breakpoint with the wrong return enabled. Identify the transition that removes two frames and reconstruct the output.

**Check the smallest input.** Explain which instructions run for zero and what happens if the user asks to step again after the result.

# Worked solutions

**Stop before the addition.** The top frame has argument two and incoming value one, and add is still pending. After one step it contains three. The native breakpoint test asserts the entire stack and value. Lean statement `stopped_add` checks the exact arithmetic for that single continuation.

**Explain a missing stop.** When one returns, both one and its caller two disappear. The value one is passed directly to the frame for three. That frame adds three and returns four. The native fault test verifies the surrounding stacks, and `traced_outputs` checks both the intended and shortened sequences of additions.

**Check the smallest input.** Base advances directly to return, which produces zero. The trace has two entries and no call. A further step raises a halted-state exception. The Python tests check that control behavior and `zero_case` checks the count and mathematical base result.

# Make a falsifiable prediction

Could a small trace that stores only changes recover the same first bad transition as full snapshots? Define a corpus containing skipped returns, wrong resume counters and bad addition values. Freeze a replay algorithm and compare all reconstructed states against full traces on held-out input depths. One mismatch after a correctly replayed prefix refutes equivalence on that corpus. A measured reduction in records stored would quantify one memory benefit without proving a speedup. The present laboratory records full stacks and therefore supplies the reference behavior for that proposed comparison.

Run `bash code/check.sh` to reproduce the tests and both traces. The [Python debugger framework reference](https://docs.python.org/3.12/library/bdb.html) documents the familiar breakpoint and stepping concepts. This interpreter implements those controls directly on its own four instructions.
