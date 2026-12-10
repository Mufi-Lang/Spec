#import "../../src/template.typ": mufi-doc

#show: mufi-doc.with(
  title: "Lexical Structure and Grammar",
  subtitle: "Source tokens, declarations, and expression parsing",
  document-id: "MUFI-LANG-004",
  version: "0.1.0",
  status: "Draft",
  category: "Language Semantics",
  abstract: [
    This draft describes how Mufi source text becomes tokens and how those
    tokens form declarations, statements, and expressions. It records the
    current parser's precedence and spelling rules for writers and implementers.
  ],
)

#outline(title: [Contents], depth: 2)

= Scope and notation

The source baseline is MufiZ revision
`11697cc0c1131171057828b54541d79dc994e961`. This reference describes the
implemented core syntax. The grammar omits experimental forms identified
in @open-syntax, and a syntactically valid program can still fail semantic
checks or evaluation.

The grammar uses quoted text for terminals, square brackets for optional
parts, braces for repetition, and vertical bars for alternatives. An
unquoted name refers to a token class or production. Each Mufi example
is a separate program. Comments identify the expected output or error.

= Tokens

== Whitespace, comments, and identifiers

Space, horizontal tab, carriage return, and line feed separate tokens.
Line feed advances the source line count. A newline does not insert a
semicolon. `//` starts a comment that runs to the next line feed or the
end of file. Block comments begin with `/#` and end with `#/` and can nest.
The scanner reports unterminated block comments through its diagnostic
manager.

An identifier starts with an ASCII letter or underscore and may continue
with ASCII letters, digits, or underscores. Identifiers are case-sensitive
and compared by their spelling. A keyword is recognized only when the
entire identifier candidate matches its spelling. For example, `foreach` is
a keyword and `foreach_count` is an identifier.

```mufi
var Value = 6; /# outer /# nested #/ still inside #/
var value = 2; // line comment
print Value + value; // 8
```

== Reserved words

```text
and      as       band     bnot     bor      break    bxor
case     class    const    continue each     else     end
false    for      foreach  from     fun      if       import
in       item     let      nil      or       print    pub
return   self     shl      shr      super    switch   sym
true     var      while
```

Reservation is a scanner rule. For example, the compiler has no ordinary
`let` or `each` statement, and a `foreach` variable cannot be named `item`.
The word `end` has special meaning in subscripts. The underscore is an
identifier by itself and is interpreted as a default marker in a switch.

```mufi
var item = 1; // compile error
```

== Numeric and string literals

A decimal integer is one or more digits. A float has digits on both sides
of a decimal point. A leading minus is a separate unary operator. A dot
after digits is part of the number only when the next byte is a digit,
so `1..=3` splits into an integer, a range operator, and an integer.
Exponent notation like `1e3`, base prefixes, and digit separators have no
numeric token forms in this scanner.

A contiguous `i` suffix makes an imaginary token, as in `3i` or `3.5i`.
The scanner also accepts a contiguous real part, sign, and imaginary
part as one token, as in `1+2i`. Spaces separate those components into
ordinary tokens, so `1 + 2i` is an addition expression.

```mufi
print 2.5;   // 2.5
print 3i;    // 0 + 3i
print 1+2i;  // 1 + 2i
```

```mufi
print 1e3; // compile error
```

Double quotes delimit ordinary strings. Triple double quotes and paired
backticks delimit multiline forms. The ordinary scanner skips the byte
following a backslash when looking for the closing quote. The literal
compiler copies the bytes between delimiters, so a spelling such as
`\n` remains a backslash followed by `n` in the value. The scanner also
recognizes an adjacent `f"` prefix for interpolation. The interpolation
parser and escape semantics are outside the core grammar below.

````mufi
print "a\nb" == `a\nb`; // true
print """two
lines"""; // prints two lines
````

= Declarations and statements

== Declarations

```text
program      = { declaration }, EOF ;
block        = "{", { declaration }, "}" ;
declaration  = binding | function | class | symbolic | import
             | "pub", exported | statement ;
binding      = "var", identifier, [ ":", identifier ],
               [ "=", expression ], ";"
             | "const", identifier, "=", expression, ";" ;
function     = "fun", identifier, parameters, block ;
parameters   = "(", [ identifier, { ",", identifier } ], ")" ;
class        = "class", identifier, [ "<", identifier ],
               "{", { identifier, parameters, block }, "}" ;
symbolic     = "sym", identifier, { ",", identifier }, ";" ;
exported     = public-var | symbolic | constant | function | class ;
public-var   = "var", identifier, [ "=", expression ], ";" ;
constant     = "const", identifier, "=", expression, ";" ;
import       = "import", module, [ "as", identifier ], ";"
             | "from", module, "import",
               identifier, { ",", identifier }, ";" ;
module       = identifier | quoted-string ;
```

A nonpublic `var` annotation takes a type name recognized by the compiler.
The public declaration parser has separate forms and accepts `pub` only
at script scope. A class names its superclass using `<`. Class methods
use a name followed by parameters and a body. A module path string in
these import forms uses ordinary double quotes.

== Statements

```text
statement    = block | expression, ";" | "print", expression, ";"
             | "return", [ expression ], ";"
             | "break", ";" | "continue", ";"
             | "if", "(", expression, ")", statement,
                 [ "else", statement ]
             | "while", "(", expression, ")", statement
             | "for", "(", for-init, [ expression ], ";",
                 [ expression ], ")", statement
             | "foreach", "(", identifier, "in", expression, ")",
                 statement
             | switch ;
for-init     = ";" | expression, ";"
             | "var", identifier, [ ":", identifier ],
                 [ "=", expression ], ";" ;
switch       = "switch", "(", expression, ")",
               "{", { case }, [ default ], "}" ;
case         = "case", expression, "=>", case-body ;
default      = "_", "=>", case-body ;
case-body    = block | expression ;
```

The switch production covers a final default and ordinary case bodies.
Numeric range patterns and case-specific syntax can have additional parser
rules. A declaration used as a branch or loop body goes inside a block.
An `else` attaches to the nearest unmatched `if`.

```mufi
if (true)
  if (false) print 1;
  else print 2; // 2
```

= Expressions

== Precedence and grouping

The table goes from loosest binding to tightest binding. Calls, member
access, and subscripts share one postfix level. Parentheses can override
the grouping of an expression.

#table(
  columns: (1.25fr, 2fr, 2fr),
  inset: 5pt,
  table.header([*Level*], [*Forms*], [*Grouping*]),
  [Assignment], [`=` `+=` `-=` `*=` `/=`], [Right-hand side is a full expression.],
  [Conditional], [`? :`], [Special form with recursively parsed alternatives.],
  [Logical OR], [`or`], [Right-grouped.],
  [Logical AND], [`and`], [Right-grouped.],
  [Bitwise OR], [`bor` or `|`], [Left-grouped.],
  [Bitwise XOR], [`bxor`], [Left-grouped.],
  [Bitwise AND], [`band` or `&`], [Left-grouped.],
  [Equality], [`==` `!=`], [Left-grouped.],
  [Comparison], [`<` `<=` `>` `>=`], [Left-grouped.],
  [Shifts], [`shl` `shr`], [Left-grouped.],
  [Additive and pair], [`+` `-` `=>`], [Left-grouped in ordinary expressions.],
  [Range], [`..` `..=`], [Left-grouped.],
  [Multiplicative], [`*` `/` `%` `.*` `./`], [Left-grouped.],
  [Exponentiation], [`^` `.^`], [Left-grouped.],
  [Unary], [`-` `!` `bnot` or `~`], [Nested prefix operators.],
  [Postfix], [`f(x)` `a.name` `a[i]`], [Chained from left to right.],
)

The matrix operator tokens for `.*`, `./`, and `.^` also accept
`*.`, `/.`, and `^.` respectively. The scanner uses keyword shifts
`shl` and `shr`. It scans each angle bracket separately in `<<` and `>>`.
In ordinary expressions `=>` constructs a pair. In a switch clause it
separates the case pattern from its body.

The compiler parses a power chain from the left, so `2 ^ 3 ^ 2` is
`(2 ^ 3) ^ 2`. Unary minus binds before exponentiation, so `-2 ^ 2`
means `(-2) ^ 2`. Ranges bind tighter than addition. To use `2 + 3`
as the upper bound, write `1..(2 + 3)`.

```mufi
print 2 + 3 * 4;  // 14
print 2 ^ 3 ^ 2;  // 64
print -2 ^ 2;     // 4
print 1 bor 2 band 4; // 1
var r = 1..=3;
print r[2];       // 3
```

== Primary and postfix forms

#table(
  columns: (1fr, 2.3fr),
  inset: 5pt,
  table.header([*Form*], [*Syntax*]),
  [Primary], [Identifiers, literals, `nil`, `true`, `false`, and parenthesized expressions. `@name` creates a symbol from the name.],
  [Collections], [`[a, b]` and expression-position `{a, b}` are vector literals. `[[a, b], [c, d]]` is a matrix literal. `#{name: a, "key": b}` is a dictionary literal.],
  [Call or member], [`f(a, b)`, `receiver.name`, and `receiver.name(a)`. Class context also has `self` and `super.name`.],
  [Subscript], [`a[i]`, `a[start:end]`, `m[row, col]`, and `m[r0:r1, c0:c1]`. The compiler requires an expression at each ordinary slice bound.],
)

The following productions capture the ordinary postfix forms. The precedence
table governs how these forms combine with prefix and infix operators.

```text
expression   = conditional, [ assignment-op, expression ] ;
conditional  = operator-expr, [ "?", conditional, ":", conditional ] ;
postfix      = primary, { arguments | member | subscript } ;
arguments    = "(", [ expression, { ",", expression } ], ")" ;
member       = ".", identifier ;
subscript    = "[", bound, [ ",", bound | ":", bound,
                 [ ",", bound, ":", bound ] ], "]" ;
bound        = expression | "end", [ "-", unary-expr ] ;
assignment-op = "=" | "+=" | "-=" | "*=" | "/=" ;
```

Here `operator-expr` follows the precedence levels from logical OR through
postfix, and `unary-expr` starts at the unary level. Assignment requires a
valid target. The subscript production covers the documented index and slice
forms. The baseline parser also accepts a partial two-dimensional slice
whose behavior remains open.

A bare opening brace at statement position starts a block. A brace vector
literal can appear after an initializer's equals sign or within parentheses.
The dictionary parser allows a trailing comma. Ordinary vector literals,
matrix rows, parameter lists, and call argument lists require another item
after a comma. Matrix rows must have the same number of elements.

In a subscript, the keyword `end` lowers to `-1` and `end - offset`
subtracts the offset from that value. Whether negative bounds are valid
depends on the target type. The index and slice rules are in MUFI-LANG-001.

```mufi
var a = [10, 20, 30];
var b = {10, 20, 30};
var m = [[1, 2], [3, 4]];
var d = #{name: 7, "rank": 2,};
print a[end] == b[2];   // true
print m[1, 0] == 3.0;  // true
print d["name"];       // 7
```

== Assignment targets

Plain assignment syntax accepts a name, a member, or an index target.
Compound assignment is parsed for names and members. The compiler also
recognizes postfix `++` and `--` in its name-assignment path. Shape checks
for assignment come before runtime checks such as constness and indexed
mutation support. The current compound-write divergence is documented in
MUFI-LANG-002.

```mufi
(a + b) = 2; // compile error
```

= Open syntax questions <open-syntax>

- Decide which escape sequences ordinary strings decode, whether ordinary
  double-quoted strings can include physical newlines, and how interpolated
  strings handle nested expressions and escaped delimiters.
- Decide whether to retain left-grouped exponentiation and the current
  relationship between unary operators, range operators, and arithmetic.
- Specify diagnostics and token boundaries for out-of-range numeric literals,
  contiguous imaginary suffixes, and incomplete numeric spellings.
- Resolve the remaining switch case forms, alternate default placement,
  and partial two-dimensional slices before treating those productions as
  stable.

= Implementation references

#let source = "https://github.com/Mufi-Lang/MufiZ/blob/11697cc0c1131171057828b54541d79dc994e961/"
- #link(source + "src/scanner_optimized.zig")[Keyword recognition, character classes, comments, and tokens]
- #link(source + "src/compiler.zig")[Declarations, statement grammar, precedence, and literal lowering]
- #link(source + "src/objects/string.zig")[String literal byte storage]
