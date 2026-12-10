#import "../../src/template.typ": mufi-doc

#show: mufi-doc.with(
  title: "Mufi Values and Operations",
  subtitle: "Scalar values, comparisons, arithmetic, and collection access",
  document-id: "MUFI-LANG-001",
  version: "0.1.0",
  status: "Draft",
  category: "Language Semantics",
  abstract: [
    This draft defines observable results for common Mufi expressions and records
    implementation differences that need a language decision. It complements
    MUFI-VM-001, which describes instruction encoding and execution.
  ],
)

#outline(title: [Contents], depth: 2)

= Scope

The baseline is MufiZ revision `11697cc0c1131171057828b54541d79dc994e961`.
The rules below describe source expressions and successful results at that revision.
The nil rules state the proposed language behavior and identify the current
implementation difference. Section @open-decisions records unresolved conformance questions.
Unless an example is marked as an error, the comment after a `print` statement
gives the expected output. Read each code block as a separate program.

= Values and conversions

#table(
  columns: (1fr, 1fr, 3fr),
  inset: 5pt,
  table.header([*Kind*], [*Examples*], [*Baseline behavior*]),
  [Nil], [`nil`], [The proposed absence value. It is falsey when represented with the nil type. At the baseline revision the nil constructor returns integer zero.],
  [Boolean], [`true`, `false`], [Boolean values have their own type. Arithmetic does not treat them as integers.],
  [Integer], [`0`, `42`], [Signed 32-bit value. The behavior of out-of-range literals and results is open.],
  [Float], [`0.0`, `2.5`], [64-bit floating-point value. Integer operands can be widened to floats for arithmetic and ordering.],
  [String], [`"mufi"`], [An ordered sequence of bytes for equality, indexing, and slicing.],
)

Complex values, symbols, and aggregate types also exist. This draft covers
their behavior only where a rule explicitly names the type. In particular,
mixed numeric arithmetic does not imply mixed numeric equality.

= Truthiness and comparison

== Truthiness and short-circuit evaluation

The draft treats only `false` and `nil` as falsey. Zero and the empty string are
truthy. Unary `!` returns a Boolean indicating whether its operand is falsey.
The VM's predicate checks for actual nil-tagged values, but `Value.init_nil()`
currently returns integer zero. The `nil` literal and the missing-value paths
described below use that constructor. As a result, `!nil` evaluates to
`false` and `nil or "fallback"` yields `0` in the current implementation.

`a and b` evaluates `a` first and returns it if falsey. Otherwise it evaluates
and returns `b`. `a or b` evaluates `a` first and returns it if truthy.
Otherwise it evaluates and returns `b`. The skipped operand has no runtime
side effects.

```mufi
print !nil;              // false at the baseline revision
print !"";               // false
print 0 or 7;            // 0
print nil or "fallback"; // 0 at the baseline revision
print false and "skip";  // false
print true and "keep";   // keep
```

== Equality

`==` compares primitive values of the same type, including both components
of complex numbers. Two nil-tagged values compare equal, and same-type floating-point comparison
uses IEEE equality, so NaN does not equal itself and signed zeros compare equal.
An integer and a float compare unequal even when they denote the same number.
`!=` negates equality.

String equality compares contents. Pairs and linked lists compare their
components recursively. Float vectors compare their lengths and elements.
Ranges compare start, end, and endpoint inclusion. When exactly one operand is
a range and the other is an integer or float, MufiZ instead tests membership.
A finite float in the signed 32-bit range is truncated toward zero for that
check. MufiZ's equality fallback for object kinds without an implemented rule
returns false, including when both operands reference the same object.

```mufi
print 1 == 1.0;          // false
print 1 != 1.0;          // true
print "mufi" == "mufi";  // true
print (1..4) == 3;       // true
print (1..4) == 4;       // false
```

== Ordering

The ordinary numeric ordering operators accept integers and floats. They
compare using floating-point values, so `<` and `>` can compare an integer with
a float. Ordering with a nonnumeric operand produces a runtime type error.
The compiler lowers `a <= b` to `!(a > b)` and `a >= b` to `!(a < b)` on the
runtime path. The distinction matters for NaN, as described in @open-decisions.

```mufi
print 1 < 1.5;     // true
print 2 >= 2.0;    // true
```

= Arithmetic and errors

For in-range primitive numeric operands, binary `+`, `-`, and `*` preserve an
integer result when both operands are integers. A float operand produces a
float result. Division `/` produces a float even for two integer operands.
Unary `-` preserves the numeric operand's type. The `%` operator uses Zig
modulo semantics and preserves the integer type when both operands are
integers. With a positive divisor, a negative dividend still produces a
nonnegative remainder.

If either operand of `+` is a string, the VM converts both operands to strings
and concatenates them. This includes decimal formatting of integers and
the spellings `true`, `false`, and `nil`. Addition can also dispatch to other
supported types, including matrices, vectors, complex values, and symbols.

```mufi
var whole = 2;
var fraction = 0.5;
print (whole + whole) == 4;      // true
print (whole + fraction) == 2.5; // true
print (whole / whole) == 1.0;    // true
print (whole / whole) == 1;      // false
print -5 % 3;                    // 1
print ("count: " + whole) == "count: 2"; // true
```

Most unsupported combinations fail with a runtime type error. Error
messages and process exit codes are outside this draft. For example, the
following program fails at subtraction because a string is not a supported
operand for this operation.

```mufi
var word = "two";
print word - 1; // runtime error
```

Bitwise operations require integer operands. Shifts require a count from
0 through 31. The element-wise matrix operators `.*`, `./`, and `.^` require two
matrices with identical dimensions. The element-wise division handler reports
a runtime error for a zero divisor element. This rule is specific to that
handler.

= Indexing and slicing

== Indexing

Indexing is zero-based for positional values. Positional indices must be
integers. When a collection supports negative indexing, it adds its length
once to the negative index before checking bounds.

#table(
  columns: (1fr, 1fr, 2.7fr),
  inset: 5pt,
  table.header([*Target*], [*Negative index*], [*Result and bounds behavior*]),
  [String], [Error], [A one-byte string. Out-of-bounds indices produce an error.],
  [Float vector], [From the end], [A float element. Out-of-bounds indices produce an error.],
  [Matrix], [From the end], [A row view. Indexing the row view returns a float and accepts negative column indices. Out-of-bounds positions produce an error.],
  [Pair], [Error], [Index 0 returns the key and index 1 returns the value. Other indices produce an error.],
  [Range], [Missing value], [An integer within the range. An out-of-bounds index uses the nil constructor and currently yields 0.],
  [Dictionary], [A key], [An integer key uses its decimal string spelling. A missing key uses the nil constructor and currently yields 0.],
)

Indexed writes are supported for float vectors, matrix row views, and
dictionaries. A successful assignment yields the original assigned value,
even if the collection stores a numeric conversion of it. A matrix row view
refers to the original matrix, so writing through it updates that matrix.

```mufi
var word = "mufi";
var values = {10, 20, 30};
var numbers = 3..6;
print word[0];           // m
print values[-1] == 30.0; // true
print numbers[3];        // 0 at the baseline revision
print word[-1];          // runtime error
```

== Slice endpoints

#table(
  columns: (1fr, 1fr, 2.2fr),
  inset: 5pt,
  table.header([*Target*], [*End bound*], [*Bounds*]),
  [String], [Exclusive], [Nonnegative bounds. The end may equal the byte length, and equal bounds yield an empty string.],
  [Float vector], [Inclusive], [Negative bounds count from the end. Both resolved bounds must identify elements, and equal bounds yield one element.],
  [Matrix], [Exclusive on both axes], [Negative bounds count from the end of the corresponding axis. Each end must exceed its start and can equal the axis length.],
)

MufiZ uses `target[start:end]` for strings and float vectors and
`matrix[row-start:row-end, col-start:col-end]` for two-dimensional matrix
slices. Bounds must be integers. The following two slices use the same
bounds and return different numbers of elements.

```mufi
var letters = "abcd";
var values = {10, 20, 30, 40};
var part = values[1:2];
print letters[1:2];      // b
print part[1] == 30.0;   // true
```

= Open decisions and conformance <open-decisions>

- *Nil representation.* Make the literal and missing-result paths return an actual nil value. Verify that those results are falsey and compare unequal to integer zero.
- *NaN ordering.* With runtime operands, the source compiler's negated strict
  comparisons make `<=` and `>=` true when the comparison is unordered.
  The constant folder uses direct ordered comparisons. Select a policy and
  test both literal and variable forms against it.
- *Exponentiation result type.* Constant folding returns a float for two integer
  operands, while the VM's primitive integer path converts the result back to
  an integer. Decide the intended type and behavior for negative exponents
  before requiring equivalence between folded and runtime evaluation.
- *Numeric boundaries.* Define overflow, out-of-range literals, and zero divisors
  for each operation. The primitive division path performs floating-point
  division without an explicit zero check. The modulo path calls Zig's modulo
  operation directly. Neither provides a uniform Mufi-level zero-divisor
  contract.
- *Collection consistency.* Decide whether vector slices should keep their
  inclusive end. Specify which bounds failures should return nil and which
  should raise errors. If equality keeps range membership as an exception,
  define behavior for nonfinite and out-of-range float operands.
- *Conformance cases.* Run examples with both literals and variables, compare
  value types as well as printed values, and test negative indices, empty slices,
  missing keys, and the first invalid index for each collection.

= Implementation references

#let source = "https://github.com/Mufi-Lang/MufiZ/blob/11697cc0c1131171057828b54541d79dc994e961/"
- #link(source + "src/value.zig")[Value representation and equality]
- #link(source + "src/vm.zig")[Truthiness, arithmetic, and collection access]
- #link(source + "src/compiler.zig")[Literal parsing, operator lowering, and constant folding]
- #link(source + "src/objects/range.zig")[Range membership and indexing]
- #link(source + "src/objects/fvec.zig")[Float vector slice endpoints]
