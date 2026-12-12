#import "../../src/template.typ": mufi-doc

#show: mufi-doc.with(
  title: "Mufi Standard Library",
  subtitle: "Built-in APIs, examples, and module availability",
  document-id: "MUFI-STD-001",
  version: "0.2.0",
  status: "Draft",
  category: "Standard Library",
  document-type: "Library Reference",
)

#let inventory = json("stdlib-inventory.json")
#let optional = json("stdlib-optional.json")
#let signature(module, entry) = context if target() == "html" {
  html.elem("span", attrs: (id: "api-" + module + "-" + entry.name), raw(entry.signature))
} else {
  raw(entry.signature)
}

#let signatures(module, entries) = table(
  columns: (1.4fr, 1.35fr),
  inset: 5pt,
  table.header([*Signature*], [*Behavior and registry example*]),
  ..entries.map(entry => (
    signature(module, entry),
    if entry.examples.len() == 0 { entry.description } else [
      #entry.description
      #linebreak()
      #raw(entry.examples.first())
    ],
  )).flatten(),
)
#let module-reference(name) = signatures(name, inventory.modules.at(name))

#outline(title: [Contents], depth: 2)

= Reading the reference

The signatures in this draft come from the registry reported by
#inventory.version. A question mark marks an optional parameter.
`Number` includes integers and floats. The return types describe successful
calls. At this baseline, the shared native validation helper returns the
default absence value, currently integer zero, for failures it handles.
Individual functions can have additional restrictions.

The tables cover the function groups reported by `mufiz --full-stdlib --docs`.
When the registry supplies an example, the table includes one illustrative
snippet. These snippets can use placeholders. The standalone programs in
the module introductions were checked independently.

Run the module programs with `mufiz --full-stdlib -r example.mufi`. Registry
group names do not necessarily correspond to importable namespaces.

See the #link("MUFI-GUIDE-001.html")[Language Guide] for an introduction and
#link("MUFI-LANG-006.html")[Modules and Imports] for import rules.

= math

Use `import math;` and call functions through `math`. The module covers numeric, trigonometric, complex, and statistical operations.

```mufi
import math;
print math.sqrt(81) == 9.0; // true
print math.gcd(18, 12);     // 6
print math.floor(3.75);     // 3
```

`sqrt` returns a float, and a negative numeric argument produces NaN. Pass integers to `gcd`. Trigonometric functions such as `sin` and `cos` take angles in radians.

== Function signatures

#module-reference("math")

= collections

This module provides collection construction, mutation, searches, and vector statistics. Use an alias with the compatibility flag for the documented MufiZ baseline.

```sh
mufiz --full-stdlib -r example.mufi
```

```mufi
import collections as col;
var values = [2, 4, 6];
print col.len(values);         // 3
print col.get(values, 1) == 4.0; // true
print col.mean(values) == 4.0;  // true
col.push(values, 8);
print col.len(values);         // 4
```

On the tested build, `import collections as col;` by itself can create a module object that lacks these functions. `len` accepts strings, linked lists, float vectors, and dictionaries. `get` uses zero-based positions for the vector example and string keys for dictionaries. `push` modifies the supplied vector.

== Function signatures

#module-reference("collections")

= core

Core functions inspect or manage global bindings. Call `what_is` directly.
Its type names can differ from those returned by other APIs. Use `whos` for
interactive inspection. `clear` changes the set of global bindings.

```mufi
print what_is(42); // Integer
```

#module-reference("core")

= io

Use the language's `print` statement for simple output. Import the module
for qualified calls to the native I/O functions. `input` reads from standard
input and can wait for the caller to enter a line.

```mufi
import io as console;
console.println("ready"); // ready
```

#module-reference("io")

= types

Use explicit conversions before doing arithmetic on text. Conversion
helpers and the language's ordinary operators can have different rules
for unsupported values.

```mufi
import types as types_api;
var count = types_api.int("42");
print count + 1; // 43
```

#module-reference("types")

= utils

Utilities include assertions, formatting, equality, and process control.
Use an assertion to check an expected value in an example. `exit` and
`panic` affect execution of the current program.

```mufi
import utils as helpers;
print helpers.equals([1, 2], [1, 2]); // true
```

#module-reference("utils")

= matrix

An identity matrix has ones on its main diagonal. Pick an operation
whose shape requirements match your inputs. Determinant and inverse
require square matrices. See #link("MUFI-LANG-005.html")[Collections and Numerical Types]
for indexing and operator shape rules.

```mufi
import matrix as mat;
var identity = mat.eye(2);
print identity[1, 1] == 1.0; // true
```

#module-reference("matrix")

= tensor

Rank counts axes. Total size counts stored elements. Use an accessor
that matches the tensor's rank.

```mufi
import tensor as tensors;
var identity = tensors.tensor_eye(2);
print tensors.tensor_rank(identity);       // 2
print tensors.tensor_total_size(identity); // 4
```

#module-reference("tensor")

= json

Check input syntax with `json_is_valid` and use `json_parse` to obtain a
Mufi value. A JSON scalar can return a scalar Mufi value.

```mufi
import json as codec;
print codec.json_is_valid("true"); // true
print codec.json_parse("42");     // 42
```

#module-reference("json")

= serde

Serialization helpers cover JSON, TOML, and YAML. Prefer a format-specific
function when you already know the format. The detector can return
`unknown` for an otherwise valid input.

```mufi
import serde as serial;
print serial.serde_from_json("42");        // 42
print serial.serde_detect_format("[1,2]"); // unknown at the baseline
```

#module-reference("serde")

= symbolic

The symbolic functions are callable directly with the full standard
library enabled. The registry calls this group symbolic. The named-module
loader does not list `symbolic` as an importable built-in at this revision.

```mufi
var x = sym_var("x");
print sym_is_constant(x); // false
```

#module-reference("symbolic")

= Source-only and optional modules

These functions are declared in the source at revision
`11697cc0c1131171057828b54541d79dc994e961`. The installed executable did
not report these groups. Their functions were not executed for this reference.

== time

The source has a separate time registration entry point. The ordinary
full-library initialization does not call it. Match units when measuring
durations.

#signatures("time", optional.time)

== filesystem

Registration depends on the build's `enable_fs` flag. These functions
take paths and can change files or directories.

#signatures("filesystem", optional.filesystem)

== network

Registration depends on the build's `enable_net` flag. This group contains
HTTP helpers and URL utilities. It is not a named built-in in the pinned
module registry.

#signatures("network", optional.network)
