#import "../../src/template.typ": mufi-doc

#show: mufi-doc.with(
  title: "Bindings, Scope, and Closures",
  subtitle: "Declaration, name resolution, and captured state",
  document-id: "MUFI-LANG-002",
  version: "0.1.0",
  status: "Draft",
  category: "Language Semantics",
  abstract: [
    This draft describes how declarations create bindings, how lexical scopes
    resolve names, and how closures retain shared state. It records current
    MufiZ differences where a proposed rule is not yet enforced.
  ],
)

#outline(title: [Contents], depth: 2)

= Scope

The source baseline is MufiZ revision
`11697cc0c1131171057828b54541d79dc994e961`. This document addresses ordinary
`var`, `const`, and named function declarations. Module visibility, class
member lookup, and loop control-flow rules belong to separate specifications.

The draft distinguishes proposed language rules from baseline behavior where
they differ. Run each example independently. Comments give the expected
output or compilation result at the baseline.

= Declarations and assignment

A binding associates a name with a storage location. `var` creates a mutable
binding. An initializer is evaluated before the binding is initialized.
A `var` without an initializer uses the default absence value. At the baseline,
this path uses MufiZ's nil constructor, which returns integer zero
(see MUFI-LANG-001).

`const` requires an initializer. Its proposed contract prohibits replacing the
bound value for the rest of the binding's lifetime. The contract allows
mutating an object through an immutable binding if the object supports the
operation. Index assignment on a float vector is one example.

```mufi
var pending;
print pending; // 0 at the baseline
const values = {1, 2};
values[0] = 3;
print values[0] == 3.0; // true
```

Assignment to a mutable binding evaluates the right-hand expression, stores
its value in the selected binding, and yields that value. A bare assignment
statement discards the result.

```mufi
var a = 1;
var b = 2;
print (a = b + 3); // 5
print a;           // 5
```

MufiZ rejects assignment to an ordinary local constant during compilation.
Indexed writes use the object operation rather than replacing the binding.

```mufi
{
  const limit = 3;
  limit = 4; // compile error
}
```

== Global bindings

An ordinary declaration at script scope creates a global binding. A function
can resolve a global name when there is no matching local or captured name.
Project globals generally use direct storage slots. Some built-in names
instead use name-based lookup. The two paths have different checks in the
baseline.

The name-based assignment handler checks the constant table, while the
direct-slot assignment handler writes the slot without that check. The
baseline therefore allows the following reassignment. This is a divergence
from the proposed `const` contract.

```mufi
const limit = 3;
limit = 4;
print limit; // 4 at the baseline
```

A read of an unknown ordinary identifier can allocate a global slot during
compilation. The baseline reads its default value instead of diagnosing an
undefined name in the example below. This draft proposes an undefined-name
error when a global name is unavailable at the point of access. Forward
references and redeclarations at script scope need a separate decision.

```mufi
print unboundName; // 0 at the baseline
```

== Compound writes

The proposed result of `a += b` is the addition of the value read from `a`
and the result of evaluating `b`, written back to the same binding. The
compiler currently checks the previous parser token after parsing the right
operand, which can omit the arithmetic operation. Treat plain assignment and
compound assignment as separate conformance cases.

```mufi
{
  var total = 4;
  total += 2;
  print total; // 2 at the baseline
}
```

= Lexical scope and name resolution

A braced statement block introduces a local scope. A function has its own
parameter and local bindings. Local name resolution searches the innermost
matching binding first, then the enclosing lexical scopes, then falls back
to global lookup. The call site's local names do not affect the called
function's lookup.

Within one local scope, a second declaration of the same name is a compile
error. A declaration in a nested scope can shadow an outer binding. The
outer binding remains accessible after the inner scope ends. Inside a new
local's initializer, the compiler finds that local and rejects the read
because initialization has not completed. An outer binding of the same name
does not serve as a fallback.

```mufi
var choice = 1;
{
  var choice = 2;
  print choice; // 2
}
print choice; // 1
```

```mufi
{
  var choice = 1;
  { var choice = choice; } // compile error
}
```

```mufi
{
  var choice = 1;
  const choice = 2; // compile error
}
```

= Closures and captured state

A function captures a binding when its body uses a local declared in an
enclosing function or scope. A closure retains access to the binding, so
a write through one closure can be observed by another closure that captured
the same binding. Closures created in separate activations of the enclosing
function have distinct bindings.

The following factory returns a dictionary of two closures. The first call
changes the captured local in the first counter. The second counter keeps
its own value.

```mufi
fun counter(start) {
  var value = start;
  fun bump() {
    value = value + 1;
    return value;
  }
  fun read() { return value; }
  return #{bump: bump, read: read};
}
var first = counter(10);
var second = counter(40);
print first["bump"](); // 11
print first["read"](); // 11
print second["read"](); // 40
```

== Lifetime and forwarding

While the declaring scope is active, a captured binding can refer to its
live stack slot. Normal block exit closes a captured local before removing
its slot. Function return closes captured locals in the returning frame.
Closing preserves the current value in storage owned by the upvalue and
redirects all closures that share it. The lexical name stops being visible
outside its declaring scope, while the captured binding remains accessible
through those closures.

```mufi
var saved;
{
  var value = 7;
  fun read() { return value; }
  saved = read;
}
print saved(); // 7
```

A nested function can also use a binding declared several functions outward.
Each intervening closure forwards the reference to the same upvalue.

```mufi
fun outer() {
  var value = 3;
  fun middle() {
    fun read() { return value; }
    return read;
  }
  return middle();
}
var read = outer();
print read(); // 3
```

Constness belongs to the binding, including when it is captured, under the
proposed contract. The baseline compiler checks only direct locals for
constant assignment. The upvalue setter writes through its reference without
a const check. Captured constants therefore need dedicated conformance
coverage.

= Open conformance cases

#table(
  columns: (1fr, 2.6fr),
  inset: 5pt,
  table.header([*Case*], [*Conformance target*]),
  [Global availability], [Decide the rules for forward references and redeclaration. An unavailable name should produce a diagnostic at access.],
  [Constant writes], [Reject rebinding constants through local, global, and upvalue paths. Allow mutation supported by the bound object.],
  [Compound writes], [Test each compound operator on locals, globals, and captures. Compare the stored value and the assignment expression's result.],
  [Capture encoding], [Test multiple direct and forwarded captures, including equal numeric indices in different descriptor kinds. The current deduplication check does not consistently compare both the descriptor index and its locality.],
  [Scope exits], [Close captures and remove exited locals on normal block exit, return, and loop jumps. Baseline `break` and `continue` emit jumps without explicit cleanup of deeper scopes at the jump site. Test both exits with escaping closures before relying on the rule.],
)

MUFI-VM-001 describes the capture descriptors and the bytecode used to access
and close upvalues. See MUFI-LANG-001 for the nil discrepancy and the value
operations used in assignments.

= Implementation references

#let source = "https://github.com/Mufi-Lang/MufiZ/blob/11697cc0c1131171057828b54541d79dc994e961/"
- #link(source + "src/compiler.zig")[Declarations, lexical resolution, assignment lowering, and scope exits]
- #link(source + "src/vm.zig")[Global storage, closure creation, and open and closed upvalues]
- #link(source + "src/objects/upvalue.zig")[Upvalue representation]
- #link(source + "src/value.zig")[Default-value construction]
