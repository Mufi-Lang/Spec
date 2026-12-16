#import "../../src/template.typ": mufi-doc, forest

#show: mufi-doc.with(
  title: "Mufi Language Guide",
  subtitle: "A hands-on book for new Mufi programmers",
  document-id: "MUFI-GUIDE-001",
  version: "0.4.0",
  status: "Draft",
  category: "Language Guides",
  document-type: "Language Guide",
  book-cover: true,
)

#show raw.where(lang: "mufi", block: true): it => block(breakable: false, it)

#let part(title, new-page: false) = context {
  if target() == "html" {
    html.elem("p", attrs: (class: "spec-category"), title)
  } else {
    if new-page { pagebreak(weak: true) }
    block(sticky: true, above: 18pt, below: 12pt, text(font: "Inter", size: 10pt, weight: "semibold", fill: forest, upper(title)))
  }
}

#let example-file(name, body) = context if target() == "html" {
  html.elem("div", attrs: (id: "example-file-" + name), body)
} else { body }

#let example-import(name, body) = context if target() == "html" {
  html.elem("div", attrs: ("data-example-import": name), body)
} else { body }

#heading(numbering: none, outlined: false)[Before you begin]

This guide assumes you have used a terminal. No prior Mufi experience is
required. Save each code block to its own file and run it with MufiZ 0.11.0.
The comments show what to expect. The two-file examples specify which
blocks belong together. Sections that discuss baseline behavior refer to
the interpreter used to check the examples.

The first part builds the skills needed to read an expression and trace a
program. The second puts those skills to work in functions, collections, and
a small stock report. The last part moves into several files, objects,
diagnostics, and a complete score report. Try the exercises before reading
the worked answers.

#outline(title: [Contents], depth: 1)

#part([Part I · Read and write small programs], new-page: true)

= Getting started

With `mufiz` available on your path, save this program as `hello.mufi`.

```mufi
print "Hello, Mufi!";
```

Run it from the terminal. It prints `Hello, Mufi!`.

```sh
mufiz -r hello.mufi
```

End simple statements with a semicolon. A line starting with `//` is a comment. See #link("MUFI-LANG-004.html")[Lexical Structure and Grammar] for source syntax.

== From source file to output

Create a directory for your experiments and run commands from that directory.
The `-r` flag takes a script path. If the file is elsewhere, pass its path
or change directories first. To check which interpreter you are using, run
`mufiz --version`. To explore one expression at a time, open `mufiz --repl`.
Use a script when you want to save and repeat an experiment.

A script executes its top-level statements in order. `print` evaluates an
expression before displaying its result. In the next example the first two
lines compute values and bind them to names. The last two lines compare the
computed result and print a message.

```mufi
var minutes = 5;
var seconds = minutes * 60;
print seconds == 300; // true
print "timer ready";   // timer ready
```

Try changing `minutes` to `8`. The same comparison now prints `false`,
because the multiplication is evaluated before the comparison.

= Values and expressions

Mufi distinguishes integers from floats. Arithmetic can widen an integer to a float, while equality distinguishes the two value types. A string and a number can be combined with `+` to produce a string.

```mufi
print 1 + 2;          // 3
print 1 == 1.0;       // false
print "Mufi" == "Mufi"; // true
```

See #link("MUFI-LANG-001.html")[Values and Operations] for conversions and the current behavior of `nil`.

== Read expressions in stages

Grouping controls the order of evaluation. Multiplication binds more tightly
than addition, and parentheses override that order. In `3 * (4 + 2)`, the
addition gives `6` before the multiplication gives `18`. You can replace a
subexpression with a named intermediate value to see where the result changes.

```mufi
print 3 * 4 + 2;   // 14
print 3 * (4 + 2); // 18
var average = (4 + 5) / 2;
print average == 4.5; // true
```

Division of integers returns a float. When two expressions look numerically
equal but `==` gives `false`, check whether one side is a float and the other
an integer. Use explicit conversion when your inputs are text.

```mufi
import types as conversion;
var rawCount = "12";
var count = conversion.int(rawCount);
print count + 1;     // 13
print count == 12.0; // false
```

== Choose a condition deliberately

Comparisons yield booleans. Numeric zero and the empty string are truthy, so
use a comparison such as `count > 0` when you mean “a positive count.”
`and` and `or` may return an operand rather than a boolean. Their right side
runs only when needed. This can guard an operation that would fail on some
inputs.

```mufi
var count = 0;
var passed = count > 0 and 12 / count > 2;
print passed; // false
print false or 7; // 7
```

The right side of `and` is skipped here. Prefer explicit comparisons over
testing for `nil` in this build. Its nil constructor currently produces
integer zero, which does not behave like the proposed absence value.

= Bindings and scope

Use `var` for a binding you plan to reassign and `const` for a binding you initialize once. A block can declare a local with the same name as an outer binding. The outer binding becomes visible again when the block ends.

```mufi
var count = 2;
{
  const count = 10;
  print count; // 10
}
count = count + 1;
print count; // 3
```

The current compiler checks ordinary local constants. Global and captured constants have enforcement gaps described in #link("MUFI-LANG-002.html")[Bindings, Scope, and Closures].

== Trace a value through assignments

A declaration introduces a binding. Assignment updates an existing binding.
In `remaining = remaining - 1`, the right side reads the old value before
the left side stores the new one. Print before and after a statement to
check which value changed.

```mufi
var remaining = 3;
print remaining; // 3
remaining = remaining - 1;
print remaining; // 2
{
  var remaining = 10;
  remaining = remaining - 1;
  print remaining; // 9
}
print remaining; // 2
```

The two declarations spelled `remaining` create distinct storage. Removing
`var` from the inner block would update the outer binding. Prefer full
assignment in tutorials for this release, since the current compiler can
mishandle compound assignment such as `+=`.

= Control flow

Use `if` to select a branch, `while` to loop on a condition, and `foreach` to read successive entries of an indexable collection. The range in this example includes both endpoints.

```mufi
foreach (entry in 1..=4) {
  if (entry % 2 == 0) {
    print entry; // prints 2, then 4
  }
}
```

See #link("MUFI-LANG-003.html")[Functions and Control Flow] for loop targets, early exits, and return rules.

== Select among several outcomes

Order conditions from the most restrictive rule to the broadest. Here a
failing score would also be below `80`, so the first branch must check the
lower cutoff. Use `else` for the remaining cases.

```mufi
var score = 72;
if (score < 50) {
  print "retry";
} else if (score < 80) {
  print "pass"; // pass
} else {
  print "distinction";
}
```

== Choose a loop

Use `while` when the condition determines how often to repeat. Change the
state used by that condition so the loop can finish. Use `for` when an index
has a clear start, condition, and update. Use `foreach` when you want each
value from a vector or range.

```mufi
var balance = 7;
var rounds = 0;
while (balance >= 3) {
  balance = balance - 3;
  rounds = rounds + 1;
}
print rounds;  // 2
print balance; // 1
```

The states are `7`, `4`, and `1`. The third condition check fails, so
there is no third subtraction.

```mufi
var sum = 0;
for (var i = 0; i < 5; i = i + 1) {
  if (i == 2) continue;
  if (i == 4) break;
  sum = sum + i;
}
print sum; // 4
```

The sum includes `0`, `1`, and `3`. The `continue` at `2` skips the
addition and continues at the loop update. The `break` at `4` leaves the
loop. The loop initializer's local `i` belongs to the loop scope.

== Exercises

*A. Trace changing state.* Starting from `balance = 10`, predict the
number of subtractions and the remainder when the loop subtracts three
until the balance is less than three. Then run the program.

*B. Sum a selection.* Adapt the `for` example to sum the odd values below
`10`. Keep the upper bound exclusive and test whether `i % 2 == 1`.
Look for the worked answers after the final project.

#part[Part II · Work with state and data]

= Functions and closures

Declare a function with `fun`, list its parameters, and use `return` to send a value to the caller. A nested function can retain a local from its enclosing call. Each call to `makeCounter` below creates a separate counter.

```mufi
fun makeCounter(start) {
  var count = start;
  fun next() {
    count = count + 1;
    return count;
  }
  return next;
}
var first = makeCounter(10);
var second = makeCounter(20);
print first();  // 11
print first();  // 12
print second(); // 21
```

The enclosing function has returned before either counter is called.
The nested function retains its captured binding. Calling `first()`
again changes the same binding, while `second()` starts from its own copy
of the factory's local state.

== Passing arguments and returning results

Give each function one responsibility. Arguments are evaluated in order
and passed into local parameter bindings. A caller can store the result
or use it directly in a larger expression.

```mufi
fun totalWithFee(quantity, price) {
  return quantity * price + 2;
}
var bill = totalWithFee(3, 4);
print bill; // 14
print totalWithFee(1, 4) > 5; // true
```

Calls to ordinary functions require exactly the declared number of
arguments. Check the callee and its parameter list when the runtime reports
an argument-count mismatch.

== Use early returns to handle boundary cases

Place a boundary check before the calculation it protects. The next
function takes the total and count separately. Returning from its first
branch skips the division, and every normal path returns a value.

```mufi
fun averageOrZero(total, count) {
  if (count == 0) return 0.0;
  return total / count;
}
print averageOrZero(0, 0) == 0.0;  // true
print averageOrZero(15, 4) == 3.75; // true
```

== Exercise

*C. Preserve a boundary.* Write `clampLow(value, floor)` so it returns
`floor` when the input is smaller and returns the input otherwise.
Try an input below, equal to, and above the floor.

If a function reaches its closing brace without an explicit return, it
uses the default absence value. That value currently appears as zero.
Return explicitly when the caller needs a meaningful result.

= Collections

== Vectors and ranges

A vector stores floating-point elements, even when you write integer
literals. Its first position is zero. Use `-1` for the last element and
two bounds for a slice. Vector slices include both bounds and have their
own storage.

```mufi
var scores = [10, 20, 30, 40];
var middle = scores[1:2];
scores[1] = 99;
print scores[-1] == 40.0; // true
print middle[0] == 20.0; // true
print middle[1] == 30.0; // true
```

Ranges are useful when the loop needs positions rather than values.
The range `0..3` visits `0`, `1`, and `2`. Use `..=` only when the last
endpoint should be visited too.

```mufi
var samples = [2, 4, 8];
var total = 0;
foreach (position in 0..3) {
  total = total + samples[position];
}
print total == 14.0; // true
```

== Dictionaries and matrices

Use a dictionary when you want to look up values by name. The literal
`#{...}` introduces a dictionary, and text in brackets selects a key.
Use a matrix when the data has rows and columns. Matrix indices start at
zero on both axes.

```mufi
var settings = #{width: 4, height: 3};
settings["width"] = 5;
print settings["width"] * settings["height"]; // 15
var matrix = [[1, 2], [3, 4]];
print matrix[1, 0] == 3.0; // true
```

A missing dictionary key uses the absence value, which is currently
represented as integer zero in the baseline. A matrix row obtained through
`matrix[row]` is a view into the matrix. See
#link("MUFI-LANG-005.html")[Collections and Numerical Types] for mutation,
iteration, and arithmetic shape rules.

== Distinguish copies from shared objects

Giving a vector a second name does not copy its elements. A write
through either name reaches the same object. A slice creates a new
vector, so it is useful when you want to retain an independent part of
the data.

```mufi
var original = [2, 4, 6];
var same = original;
var independent = original[0:2];
same[0] = 8;
print original[0] == 8.0;    // true
print independent[0] == 2.0; // true
```

Strings use different slice rules. A string slice's end is exclusive,
whereas both ends of the vector slice are included. The following code
checks the contents rather than relying on the interpreter's display
format.

```mufi
var word = "mufi";
print word[1:3] == "uf"; // true
var data = [1, 2, 3, 4];
print data[1:3] == [2, 3, 4]; // true
```

= Workshop: write a stock report

A small store keeps parallel vectors of stock counts and reorder levels.
We want the number of products to reorder and the number of units needed.
This workshop combines boolean decisions, loops, a function, and a dictionary.
It also shows how an implementation can make a boundary obvious to the
caller.

== Work out one case by hand

Use stock counts `[3, 10, 2]` and reorder levels `[5, 8, 4]`. At position
zero, stock is two below the level. At position one, the stock already
exceeds the level. The last position needs two units. The expected report
has two products to reorder and four units to buy.

A loop needs to know how many positions it can safely visit. Pass the number
of paired records explicitly. Keep the function's two totals separate
because a product can need more than one unit.

```mufi
fun reorderReport(stock, levels, count) {
  var products = 0;
  var units = 0.0;
  for (var i = 0; i < count; i = i + 1) {
    var missing = levels[i] - stock[i];
    if (missing > 0) {
      products = products + 1;
      units = units + missing;
    }
  }
  return #{products: products, units: units};
}

var report = reorderReport([3, 10, 2], [5, 8, 4], 3);
print report["products"];          // 2
print report["units"] == 4.0;      // true

var empty = reorderReport([], [], 0);
print empty["products"];           // 0
print empty["units"] == 0.0;       // true
```

== Check the boundary

The zero-record input skips the loop, so it checks the initial totals and
the return path. A count greater than either vector's length causes an
out-of-bounds error. The caller therefore needs to supply a valid count.
A later version could use `collections.len` to check both vector lengths
before entering the loop. See the #link("MUFI-STD-001.html")[library reference]
for the compatibility flag needed by that function on the baseline.

== Exercise

*D. Test a zero shortage.* Add equal stock and reorder levels at one position.
Predict whether that position should increase either total, then verify the
program. Try an input where every product already has enough stock.


#part[Part III · Build a program in pieces]

= Modules

== Importing a library

Import a named module and use qualified calls so the origin of each function
is clear. Here the `math` module supplies a square root. Compare its result
with a float because mixed integer and float equality is type-sensitive.

```mufi
import math;
var side = math.sqrt(81);
print side == 9.0; // true
```

See #link("MUFI-STD-001.html")[Standard Library Reference] for module
availability and flags needed by the documented executable.

== A two-file project

Save the first block as `totals.mufi` and the second as `main.mufi` beside it.
`pub` marks the function that the second file explicitly imports. The
helper inside the source file is called by the exported function.

#example-file("totals.mufi")[
```mufi
fun fee() { return 2; }
pub fun price(quantity, unitPrice) {
  return quantity * unitPrice + fee();
}
```
]

#example-import("totals.mufi")[
```mufi
from "totals.mufi" import price;
print price(3, 5); // 17
```
]

Run `mufiz -r main.mufi`. MufiZ resolves the quoted path relative to the
importing file first. The pinned implementation's visibility and repeated
initialization behavior are detailed in #link("MUFI-LANG-006.html")[Modules and Imports].

= Classes and objects

A class groups fields and methods. Its `init` method sets up an instance,
and `self` names that instance inside a method. Calling the class constructs
an object, while calling a method acts on that particular object.

```mufi
class Tally {
  init(start) { self.count = start; }
  add(amount) {
    self.count = self.count + amount;
    return self.count;
  }
}
var first = Tally(3);
var second = Tally(10);
print first.add(2); // 5
print second.count; // 10
```

Choose a class when related data and operations should stay together.
The closure counter earlier in the guide is another way to keep state.
A closure captures lexical bindings, while this example stores state
as an instance field.

== Return values from methods

A method can read fields without mutating them. Use such a method
to hide how a result is calculated. In this example `area` reads two fields
and returns their product.

```mufi
class Rectangle {
  init(width, height) {
    self.width = width;
    self.height = height;
  }
  area() { return self.width * self.height; }
}
var page = Rectangle(4, 6);
print page.area(); // 24
```

When a method reads the wrong result, start by printing each field or
checking which instance was passed to the call.

= Diagnosing a program

Start with the first diagnostic and check the line it identifies. For a
syntax error, inspect delimiters and semicolons. For a runtime error,
check the values passed into the operation. Reduce the program to a
small example before adding the surrounding code back.

This program parses, then fails because the two-element vector has no
element at index two. Try changing the index to one to read its last
element.

```mufi
var values = [2, 4];
print values[2]; // runtime error
```

If an expression surprises you, print the intermediate values and split
it into separate assignments. Compare the result with the relevant
specification, especially where the draft records a difference between
intended and baseline behavior.

== Separate parsing errors from runtime errors

Fix the first parser error before interpreting any later messages. For
example, a missing semicolon can make the next line look like part of the
previous statement. When a program already parses, print the actual inputs
to the failing function. Check types, bounds, and argument counts separately.

A function named `discount` below takes two arguments. The call supplies one,
so the interpreter reports the mismatch before entering the function.

```mufi
fun discount(price, amount) { return price - amount; }
print discount(10); // runtime error
```

Supply both arguments, such as `discount(10, 2)`, to get `8`.

= Project: summarize a score report

Build a two-file program that counts qualifying scores, computes an average,
and returns both values to the calling script. Keeping the computation in a
separate file lets you test it with different input vectors.

== Write the computation

Save this as `report.mufi`. The function processes scores once. It updates
`total` on every iteration and `passed` only when a score reaches the
cutoff. Keep a separate count so the program can handle an empty input
without dividing by zero.

#example-file("report.mufi")[
```mufi
pub fun summarize(scores, cutoff) {
  var count = 0;
  var total = 0.0;
  var passed = 0;
  foreach (score in scores) {
    count = count + 1;
    total = total + score;
    if (score >= cutoff) passed = passed + 1;
  }
  var average = 0.0;
  if (count > 0) average = total / count;
  return #{count: count, passed: passed, average: average};
}
```
]

The returned dictionary names each result. That keeps the caller independent
of the order in which the function computes the values.

== Call it and check the output

Save the following as `main.mufi` alongside `report.mufi` and run
`mufiz -r main.mufi`.

#example-import("report.mufi")[
```mufi
from "report.mufi" import summarize;
var summary = summarize([60, 75, 90], 70);
print summary["count"];           // 3
print summary["passed"];          // 2
print summary["average"] == 75.0; // true

var empty = summarize([], 70);
print empty["count"];           // 0
print empty["passed"];          // 0
print empty["average"] == 0.0; // true
```
]

The first call adds `60 + 75 + 90` and divides `225` by three.
Only `75` and `90` meet the cutoff. The second call never enters the loop.
Checking both inputs verifies that the result has the same fields even
when there are no scores.

== Extend the report

- Add a count of scores below the cutoff. The two counts should sum to
  the number of inputs. For the first input the new count should be `1`.
- Run the report with the cutoff set to `75`. It should still count two
  passing scores because the comparison is inclusive.
- Add a highest-score field. Decide what the field means for an empty
  vector before choosing an initial value.

When you need a library operation for your next program, start with the
#link("MUFI-STD-001.html")[Standard Library Reference]. For exact operator,
scope, or import behavior, use the linked language specifications.

#part([Appendix], new-page: true)

= Worked answers

== A. Trace changing state

The balances are `10`, `7`, `4`, and `1`. The condition is true before
each of the first three subtractions and false after the third.
The loop performs three subtractions and leaves a remainder of one.

== B. Sum a selection

Every even input gives a remainder of zero and skips the addition.
With the exclusive bound, the last tested value is nine.

```mufi
var oddTotal = 0;
for (var i = 0; i < 10; i = i + 1) {
  if (i % 2 == 1) oddTotal = oddTotal + i;
}
print oddTotal; // 25
```

== C. Preserve a boundary

The first return runs only below the floor. At and above the floor,
return the original value.

```mufi
fun clampLow(value, floor) {
  if (value < floor) return floor;
  return value;
}
print clampLow(2, 5); // 5
print clampLow(5, 5); // 5
print clampLow(8, 5); // 8
```

== D. Test a zero shortage

When stock equals the reorder level, the difference is zero. The
condition uses `missing > 0`, so equality changes neither total.
For stock `[5, 10]` and levels `[5, 8]`, both totals are zero.

= Glossary

- *Binding.* A name and the storage location it refers to.
- *Scope.* The region of a program in which a binding can be found by its name.
- *Closure.* A function value that retains access to bindings from enclosing scopes.
- *Mutation.* A change to an object, such as replacing one vector element.
- *Alias.* Another way to refer to the same object, or a name chosen for an imported module.
- *Short-circuit evaluation.* Skipping a right operand when the left operand already determines the result.
- *Export.* A declaration that a source file makes available for import.
