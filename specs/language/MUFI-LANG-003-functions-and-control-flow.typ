#import "../../src/template.typ": mufi-doc

#show: mufi-doc.with(
  title: "Functions and Control Flow",
  subtitle: "Calls, returns, branching, and iteration",
  document-id: "MUFI-LANG-003",
  version: "0.1.0",
  status: "Draft",
  category: "Language Semantics",
  abstract: [
    This draft specifies the order in which Mufi evaluates calls and conditions,
    selects branches, and enters or leaves loops. It records where the current
    implementation diverges from the proposed return and scope-exit rules.
  ],
)

#outline(title: [Contents], depth: 2)

= Scope

The source baseline is MufiZ revision
`11697cc0c1131171057828b54541d79dc994e961`. The draft covers ordinary function
calls, conditionals, switch statements, and loops. MUFI-LANG-001 defines
truthiness and value operations. MUFI-LANG-002 defines lexical binding and
capture lifetime. MUFI-VM-001 describes the corresponding instructions.

Run each example independently. Comments state the expected output or error.
Examples marked “at the baseline” show a known implementation difference.

= Functions and calls

== Evaluation and parameter binding

A declaration of the form `fun name(a, b) { ... }` creates a named callable.
A call evaluates the callee expression first and then evaluates each argument
from left to right. The function receives the resulting values in parameter
order. Assigning a parameter replaces that local binding. Operations on a
mutable object received as an argument can affect the object seen by the
caller.

```mufi
fun combine(a, b) { return a * 10 + b; }
fun select() { print 0; return combine; }
fun trace(value) { print value; return value; }
print select()(trace(1), trace(2)); // 0, 1, 2, 12
```

An ordinary Mufi function requires exactly as many arguments as it declares
parameters. The compiler limits a function to 255 parameters and a call to
255 arguments. A wrong argument count or a noncallable value produces a
runtime error. The VM checks ordinary closure arity after evaluating the
arguments. Native callables and classes can have their own invocation rules.

```mufi
fun choose(value) { return value; }
print choose(); // runtime error
```

== Return and default result

`return expression;` evaluates the expression once and sends its value to
the caller. The return exits the current function, including any blocks or
loops active within it. Captured locals retain their values as described in
MUFI-LANG-002. A top-level return is a compile error.

In an ordinary function, `return;` and reaching the closing brace both
use the default absence value. The baseline uses the nil constructor for
both paths, so both currently return integer zero. Class initializers
follow a separate rule.

```mufi
fun explicit() { return; }
fun implicit() {}
print explicit(); // 0 at the baseline
print implicit(); // 0 at the baseline
```

```mufi
return 2; // compile error
```

== Tail calls

A call in return position must deliver its result to the original caller.
The compiler can replace a terminal call with a tail call, and the VM can
reuse the current frame for a closure callee. The VM closes that frame's
captured bindings before replacing its locals. The language rules here do
not promise frame reuse or unbounded recursion.

The current compiler recognizes a candidate by inspecting the final
two bytes of the return expression. It then omits the ordinary return
instruction. For non-closure callees, the VM falls back to regular call
dispatch without completing the caller's return. In this example, the
next statement runs even though it follows a return.

```mufi
fun callNative() {
  return assert(1, 1);
  return 9;
}
print callNative(); // 9 at the baseline
```

= Branches

== Conditions and short-circuit evaluation

An `if` evaluates its condition once and executes the selected statement.
An optional `else` runs on a falsey condition. The conditional expression
`condition ? yes : no` evaluates only the selected alternative and yields its
value.

Conditions use the same truthiness rules as `!`, `and`, and `or`.
Numeric zero and empty strings are truthy. In the draft, nil is falsey.
The baseline nil constructor returns integer zero, which is truthy.
`and` and `or` short-circuit and return one of their operand values, as
specified in MUFI-LANG-001.

```mufi
fun trace(value) { print value; return value; }
if (0) { print 1; } else { print 2; }
print false ? trace(3) : trace(4); // 1, 4, 4
```

== Switch statements

A switch evaluates its subject once. For ordinary value cases, it tests
equality in source order and runs the body of the first matching case.
A selected body exits the switch on normal completion. A final `_ =>`
clause supplies a default for unmatched values. With no matching case
and no default, execution continues after the switch.

Numeric range cases use an inclusive lower bound. The upper bound is
exclusive for `..` and inclusive for `..=`. This draft covers a final default
clause and ordinary case bodies. Placement of an earlier default and the
compiler's special conditional branch syntax inside a case remain open.

```mufi
var value = 3;
switch (value) {
  case 1..3 => { print 10; }
  case 3..=4 => { print 20; } // 20
  _ => { print 30; }
}
print 40; // 40
```

= Loops and scope exits

#table(
  columns: (1fr, 2.2fr, 2fr),
  inset: 5pt,
  table.header([*Loop*], [*Iteration rule*], [*Continue target*]),
  [`while (condition)`], [Test the condition before each iteration.], [The next condition test.],
  [`for (init; test; step)`], [Run the initializer once, test before each iteration, then run the step after each completed body. An omitted test leaves the loop unconditional.], [The step, or the next condition test if there is no step.],
  [`foreach (entry in collection)`], [Evaluate the collection once and use increasing indices starting at zero. Recheck the collection length before each iteration and assign the next indexed value to the loop binding.], [Advance the index, then recheck the length.],
)

A `for` initializer declared with `var` belongs to the loop scope and lasts
through the test, body, and step. The body can introduce a nested scope.
The baseline `foreach` implementation reuses the loop binding each
iteration. A value must support both the length and indexing operations
used by this lowering. Mutation can change what later iterations see.

Within a loop, `break` exits the innermost loop without taking its step.
`continue` skips the rest of the body and resumes at the target above.
A normal loop exit removes its locals. The proposed rule also requires
closing captured bindings and removing locals for every nested scope exited
by a jump. The baseline emits loop jumps without explicit cleanup of
deeper body scopes at the jump site. The examples below do not create deeper
locals that would need cleanup.

```mufi
var i = 0;
while (i < 4) {
  i = i + 1;
  if (i == 2) continue;
  if (i == 4) break;
  print i; // 1, 3
}
```

```mufi
for (var i = 0; i < 4; i = i + 1) {
  if (i == 1) continue;
  if (i == 3) break;
  print i; // 0, 2
}
```

```mufi
fun entries() { print 0; return 1..=4; }
foreach (entry in entries()) {
  if (entry == 2) continue;
  if (entry == 4) break;
  print entry; // 1, 3 after the initial 0
}
```

= Open conformance cases

- *Call evaluation.* Verify side effects when the callee is noncallable or the
  argument count is wrong, as well as successful calls.
- *Return equivalence.* Verify that returning an ordinary call and returning
  the same result through a local have the same observable effect. Cover
  closures, native functions, and other callable kinds. Check instruction
  boundaries before applying a tail-call rewrite.
- *Switch boundaries.* Test unmatched input with and without a default,
  overlapping cases, both range endpoints, and interaction with enclosing loops.
- *Loop cleanup.* Exercise nested `break` and `continue` with live locals and
  escaping closures. Also test closures created across successive `for`
  and `foreach` iterations, where capture identity matters.

= Implementation references

#let source = "https://github.com/Mufi-Lang/MufiZ/blob/11697cc0c1131171057828b54541d79dc994e961/"
- #link(source + "src/compiler.zig")[Function declarations, argument order, return lowering, and branch targets]
- #link(source + "src/vm.zig")[Call dispatch, arity, truthiness, tail calls, and frame return]
- #link(source + "src/value.zig")[Default absence value]
