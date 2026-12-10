#import "../../src/template.typ": mufi-doc

#show: mufi-doc.with(
  title: "Collections and Numerical Types",
  subtitle: "Vectors, matrices, ranges, and dictionaries",
  document-id: "MUFI-LANG-005",
  version: "0.1.0",
  status: "Draft",
  category: "Language Semantics",
  abstract: [
    This draft defines construction, mutation, iteration, and shape rules
    for Mufi's core collections. It records implementation-specific behavior
    that needs a language decision before it becomes a compatibility guarantee.
  ],
)

#outline(title: [Contents], depth: 2)

= Scope

The source baseline is MufiZ revision
`11697cc0c1131171057828b54541d79dc994e961`. This document describes float
vectors, matrices and matrix rows, integer ranges, dictionaries, and pairs.
MUFI-LANG-001 defines scalar values, equality, and the general indexing
operations. MUFI-LANG-002 defines binding and constness, MUFI-LANG-003 defines
`foreach`, and MUFI-LANG-004 defines literal and indexing syntax.

This draft does not cover the full standard library, tensors, symbolic
expressions, or complex-number arithmetic. Each example is independent.
Comments give the expected output or runtime error for the baseline.

= Construction and storage

#table(
  columns: (1fr, 1.25fr, 2.5fr),
  inset: 5pt,
  table.header([*Kind*], [*Example*], [*Meaning*]),
  [Float vector], [`[1, 2]`, `{1, 2}`], [An ordered sequence of floating-point elements. The two literal forms create the same kind of value.],
  [Matrix], [`[[1, 2], [3, 4]]`], [A rectangular array of floating-point elements. The literal lists rows in source order.],
  [Integer range], [`1..3`, `1..=3`], [Ascending integer positions with an exclusive or inclusive upper endpoint.],
  [Dictionary], [`#{name: 1}`], [A mutable mapping from string keys to values. An identifier key uses its spelling as the key.],
  [Pair], [`"name" => 1`], [Two positions, with the key at index zero and the value at index one.],
)

Vector and matrix literals evaluate element expressions in source order.
The baseline converts integer and float results to floating-point elements
and stores `0.0` for other values. A matrix literal with rows of different
lengths produces a compile error. A replacement element assigned through
indexing requires an integer or float and rejects other values with a
runtime error. The different coercion rules for construction and mutation
remain open.

Assignment copies the value held by a binding. For a mutable collection,
the copied value refers to the same object. A `const` binding constrains
rebinding under the proposed rules in MUFI-LANG-002. Collection mutation
through that binding follows the collection's operations.

= Float vectors

== Indexing, writes, and slices

Vector indices are integers starting at zero. A negative index counts
from the end, and an index still outside the vector after normalization
is an error. A read returns a float. An indexed write converts the value
for storage and yields the original value of the right-hand expression.

A vector slice takes two integer element indices, including both endpoints.
Negative slice bounds count from the end. The result owns its elements,
so modifying the source does not modify the slice.

```mufi
var values = [4, false, 8];
var alias = values;
var copy = values[0:1];
alias[0] = 7;
print values[0] == 7.0; // true
print values[1] == 0.0; // true
print copy[0] == 4.0;   // true
print (alias[-1] = 9) == 9; // true
print values[2] == 9.0; // true
```

```mufi
var v = [1, 2];
v[0] = false; // runtime error
```

== Arithmetic

Two vectors use element-by-element `+`, `-`, `*`, and `/`. The baseline
zips the shared prefix and returns a new vector with the length of the
shorter operand. A scalar integer or float can also participate element
by element with either operand order. Subtraction and division retain
the left and right order. These operators do not mutate the operands.

```mufi
var a = [2, 4, 8];
var b = [10, 20];
var sum = a + b;
print sum == [12, 24];      // true
print (10 - b) == [0, -10]; // true
```

The baseline vector-to-vector division helper processes groups of four
elements with floating-point division. Its remainder loop stores zero
when a divisor is zero. The result can therefore depend on the position
of a zero divisor. This is an implementation discrepancy, not a
conformance rule.

```mufi
var a = [4, 4, 4, 4, 4];
var b = [0, 0, 0, 0, 0];
var q = a / b;
print q[0] > 0.0;  // true at the baseline
print q[4] == 0.0; // true at the baseline
```

= Matrices and row views

A matrix position is identified by its zero-based row and column.
`matrix[row]` returns a row view that refers to the original matrix.
`matrix[row][column]` and `matrix[row, column]` read the same element.
Each axis accepts a negative index counted from its own end. A write
through the row view updates the source matrix and requires a primitive
numeric value.

A two-axis slice uses an inclusive start and an exclusive end for each
axis. Both intervals must be nonempty and within bounds after normalizing
negative indices. Unlike a row view, the resulting matrix is a copy.

```mufi
var a = [[1, 2], [3, 4]];
var row = a[0];
var copy = a[0:1, 0:2];
row[-1] = 7;
print a[0, 1] == 7.0;    // true
print copy[0, 1] == 2.0; // true
```

== Shape rules

#table(
  columns: (1fr, 2.1fr, 2fr),
  inset: 5pt,
  table.header([*Operation*], [*Operands*], [*Result*]),
  [`A + B`, `A - B`], [Two matrices with the same shape.], [Elementwise sum or difference with that shape.],
  [`A * B`], [Columns of `A` equal rows of `B`.], [Matrix product with the rows of `A` and columns of `B`.],
  [`A .* B`, `A ./ B`, `A .^ B`], [Two matrices with the same shape.], [Elementwise product, division, or power with that shape. Division rejects a zero divisor element.],
  [Matrix and scalar `+`, `-`, `*`, `^`], [One matrix and one primitive number.], [Apply the operation element by element, keeping operand order for subtraction and power.],
)

A matrix arithmetic result is a new matrix. Ordinary matrix `/` is
outside the supported matrix arithmetic forms here. The elementwise
`./` operator is distinct from ordinary scalar or vector division.
This draft describes elementwise power and matrix-scalar power without
defining ordinary `^` for two matrices.

```mufi
var a = [[1, 2], [3, 4]];
var b = [[2, 0], [1, 2]];
var product = a * b;
var pointwise = a .* b;
print product[0, 0] == 4.0;   // true
print pointwise[0, 0] == 2.0; // true
```

```mufi
var a = [[1, 2]];
var b = [[1], [2]];
print a + b; // runtime error
```

```mufi
var a = [[2, 4]];
var b = [[1, 0]];
print a ./ b; // runtime error
```

= Integer ranges and pairs

For endpoints `start` and `end`, an exclusive range includes integers
from `start` up to but excluding `end`. An inclusive range also includes
`end`. Endpoints must be integers. When the first possible position is
above the last, the range is empty. A descending endpoint does not
reverse iteration.

Index `i` selects `start + i` when `i` is within the range length.
Negative or out-of-bounds indices use the absence value, which is
integer zero at the baseline. The length helper also returns zero when
either endpoint is outside minus one million through one million, or
the computed length exceeds one million. These implementation guards
need a language-level limit or diagnostic.

```mufi
var r = 3..=5;
print r[1]; // 4
print r[-1]; // 0 at the baseline
foreach (entry in 4..2) { print 99; }
print 6; // 6
```

A pair exposes positions `0` and `1` and has length two. The key and value
can be arbitrary values. Other indices are errors, and the indexed write
handler has no pair case. A pair can still contain references to mutable
objects.

= Dictionaries

Dictionary literals install entries in source order. If a key occurs
more than once, the later value replaces the earlier one. A lookup or
indexed write takes a string or an integer. Integers use their decimal
string spelling, so `table[0]` and `table["0"]` address the same entry.
A missing key uses the absence value, currently integer zero.

```mufi
var table = #{name: 1, name: 2, "0": 5};
var alias = table;
alias[0] = 7;
print table["name"];    // 2
print table["0"];       // 7
print table["missing"]; // 0 at the baseline
```

= Iteration

The compiler translates `foreach` into a length check and integer index
lookup on each iteration. Vector, range, and pair iteration follows
increasing positions. A string yields one-byte strings. The compiler
does not use the dictionary's key iterator for this form. It uses the
entry count as the bound and probes keys `"0"`, `"1"`, and so on, regardless
of the keys actually present.

```mufi
var table = #{"1": 8, other: 9};
foreach (entry in table) { print entry; } // 0, 8 at the baseline
```

The VM length instruction used by `foreach` rejects matrices. Use
explicit row and column indices for traversal in this draft. This rule
concerns the language's `foreach` lowering and does not specify library
operations.

```mufi
var m = [[1, 2]];
foreach (entry in m) { print entry; } // runtime error
```

= Open conformance cases

- Decide whether vector arithmetic requires equal lengths or retains the
  shared-prefix rule. Specify a uniform zero-divisor policy for vector
  division and test full processing groups and remainders.
- Decide whether numeric collection literals should reject nonnumeric
  elements as indexed writes already do. Verify literal sizes, empty
  dimensions, and the effective row-count and element-count limits.
- Define dictionary traversal and matrix iteration before treating their
  current `foreach` outcomes as a compatibility contract.
- Set range size and endpoint limits explicitly. Align missing index and
  key results with the language's absence-value contract.

= Implementation references

#let source = "https://github.com/Mufi-Lang/MufiZ/blob/11697cc0c1131171057828b54541d79dc994e961/"
- #link(source + "src/compiler.zig")[Literal syntax and foreach lowering]
- #link(source + "src/vm.zig")[Construction, indexing, slicing, and arithmetic dispatch]
- #link(source + "src/objects/fvec.zig")[Vector arithmetic and slices]
- #link(source + "src/objects/matrix.zig")[Matrix shape rules]
- #link(source + "src/objects/matrix_row.zig")[Matrix row views]
- #link(source + "src/objects/range.zig")[Range lengths and bounds]
- #link(source + "src/objects/hash_table.zig")[Dictionary insertion and lookup]
