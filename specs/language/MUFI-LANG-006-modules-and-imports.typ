#import "../../src/template.typ": mufi-doc

#show: mufi-doc.with(
  title: "Modules and Imports",
  subtitle: "Resolution, initialization, and export visibility",
  document-id: "MUFI-LANG-006",
  version: "0.1.0",
  status: "Draft",
  category: "Language Semantics",
  abstract: [
    This draft describes imports by module name and file path in Mufi. It
    distinguishes the proposed export boundary from current behavior in name
    selection, alias construction, and repeated file imports.
  ],
)

#outline(title: [Contents], depth: 2)

= Scope

The source baseline is MufiZ revision
`11697cc0c1131171057828b54541d79dc994e961`. This document covers import
syntax, resolution, execution order, and visibility. MUFI-LANG-004 defines
the import productions. MUFI-LANG-002 covers binding and assignment, and
MUFI-VM-001 covers the import instructions. Dependency fetching, package
versions, and standard library APIs are outside this draft.

The code examples show current behavior unless a rule is marked proposed.
File import examples use the fixture defined in @fixture. Run each importer
in a fresh process unless the example explicitly imports twice.

= Import forms

#table(
  columns: (1.65fr, 2.35fr),
  inset: 5pt,
  table.header([*Source form*], [*Baseline behavior*]),
  [`import math;`], [Loads a named module and creates a module object under its name. Built-in loading can also register unqualified functions.],
  [`import math as maths;`], [Loads a named module and binds an alias for a constructed module object.],
  [`from math import sqrt, cos;`], [Passes the requested names to the loader. At this revision the loader loads the module as a whole and ignores each requested name.],
  [`import "lib/toolkit.mufi";`], [Compiles and executes the file in the current VM. Its top-level declarations enter the shared global environment.],
  [`import "lib/toolkit.mufi" as tools;`], [Executes the file and builds an alias object from the most recent import's newly introduced globals. This path does not filter private names.],
  [`from "lib/toolkit.mufi" import version;`], [Executes the file, then checks whether each requested name is newly introduced and marked public. The implementation uses the already-established global bindings.],
)

Aliases use identifiers, and selective imports accept a comma-separated list
of identifiers. Each import ends with a semicolon. This draft does not
assign block-local semantics to imports. File loaders and alias handlers
currently use shared global state.

= Resolution and initialization

== Named modules

A named import first checks the registry's loaded-module state. On a new
load, the registry selects a built-in module by its exact name before
checking registered package dependencies. When the package loader has
registered a dependency name, the registry uses its configured source
entry point. A name absent from both lists produces a load error. An
unquoted name does not trigger a search for a neighboring file of the
same name.

Loaded-module tracking suppresses repeat registration for built-ins and
repeat execution through the same successfully loaded dependency name.
Alias construction can still run for each import. The baseline builds
built-in module members from native values in the shared global table and
adds some constants in a module-specific path. Membership is therefore
not a strict per-module export list.

```mufi
import math;
print math.sqrt(16) == 4.0; // true
import math as maths;
print maths.PI > 3.0;       // true
```

The baseline loader does not validate requested members in the named
`from` form. Loading `sqrt` can make `cos` available as well, and naming a
nonexistent member does not fail if the module itself loads.

```mufi
from math import sqrt;
print sqrt(9) == 3.0; // true
print cos(0) == 1.0;  // true at the baseline
from math import noSuchMember;
print 7;             // 7 at the baseline
```

== Quoted file paths

For a normal relative file path, the runtime first tries the directory of
the importing function's source file, if available. If that lookup fails,
it tries the process working directory, and then a registered dependency
mapping keyed by the supplied path. The runtime does not append a file
extension to the path.

A quoted file import reads, compiles, and executes the selected source
before the importer resumes. It runs in the same VM. When the file returns,
the loader records globals that were absent from the name table before
that execution. This is a snapshot by global name, so it excludes names
that were already present even if the file reassigned them. A quoted file
import does not consult the named-module cache and can execute the same
file again.

A missing or unreadable file, an error compiling the file, or a failure
executing it is reported as an import failure. Failure rollback and
circular imports are unresolved. The file loader has no in-progress
path check, and the named dependency loader only marks a module loaded
after successful execution. Programs should not depend on either cycle
detection or access to partially initialized exports.

= File exports and aliases

The proposed export boundary is that a file's external namespace exposes
only the declarations explicitly marked `pub`. An exported function can
still read its own file's private helpers. Selective imports should
validate every requested export, and an alias should expose the same
public names that can be selected explicitly.

The baseline public-global table stores visibility by name in the VM.
A quoted selective import checks the snapshot of newly introduced names
and this visibility table. A quoted alias instead copies the entire
snapshot without that check. Both forms execute the imported code
before building or validating the namespace.

== Shared example fixture <fixture>

Save this as `lib/toolkit.mufi` relative to the example importer.
The printed `90` marks each time the file runs.

```mufi
print 90;
pub const version = 3;
pub var count = 1;
var hidden = 40;
pub fun read() { return count; }
pub fun advance() { count = count + 1; }
pub fun useHidden() { return hidden + 2; }
```

== Plain and selective imports

A plain file import executes the file and leaves its declarations
accessible through the shared globals. The baseline makes the
unmarked `hidden` accessible this way.

```mufi
import "lib/toolkit.mufi";
print read();  // 1 after the file prints 90
print hidden;  // 40 at the baseline
```

A selective file import accepts public declarations by name, including
constants and functions. The selected function still reads the file's
private variable when invoked. The selection check does not remove names
from the shared globals.

```mufi
from "lib/toolkit.mufi" import version, useHidden;
print version;     // 3 after the file prints 90
print useHidden(); // 42
```

```mufi
from "lib/toolkit.mufi" import hidden; // runtime error after 90
```

A missing name in a selective file import also produces a runtime error.
Selective named and selective file imports differ in this check.

== Aliases and writable member storage

An alias is a module object with member entries that hold values copied
from the snapshot. Member lookup uses the module's member table.
Calling a member invokes the stored callable. Writing a member updates
the table on that alias, and does not update the source file's global
binding. If a member value refers to a mutable object, copying the value
can still refer to the same object.

The baseline file alias exposes the private `hidden` name even though
selective import rejects it. Reassigning the original global `count`
also leaves the scalar alias member unchanged.

```mufi
import "lib/toolkit.mufi" as tools;
print tools.hidden; // 40 at the baseline, after 90
tools.advance();
print tools.count;  // 1 at the baseline
print tools.read(); // 2
tools.count = 8;
print tools.count;  // 8
print tools.read(); // 2
```

== Repeated imports and collisions

A second quoted import can execute the file again and produce a different
snapshot. When all of its globals already existed, the new alias may have
no members. The baseline reports a missing member when attempting to
read an absent field from a module object.

```mufi
import "lib/toolkit.mufi" as first;
print first.version; // 3 after the file prints 90
import "lib/toolkit.mufi" as second;
print second.version; // runtime error after the file prints 90 again
```

The same snapshot rule can omit exports that collide with globals from
another file. In the other direction, executing nested imports can
contribute newly introduced names to the outer snapshot. These behaviors
follow from sharing a VM-wide global table instead of collecting per-file
declarations.

= Open conformance cases

- Define export ownership per file and apply the same public-name check
  to aliases and selective imports. Verify that nested imports do not
  implicitly re-export their names.
- Define what a named selective import binds and require diagnostics for
  missing members if selection is part of the language contract.
- Decide whether alias members are live bindings, writable copies, or
  read-only values. Exercise exported mutable objects and scalar rebinding
  separately.
- Define module identity across literal paths, normalized paths, and
  dependency names. Specify repeated initialization, cycle diagnostics,
  and recovery after a failed import.
- Test name collisions, including collisions with built-in names and
  import aliases declared inside functions or blocks.

= Implementation references

#let source = "https://github.com/Mufi-Lang/MufiZ/blob/11697cc0c1131171057828b54541d79dc994e961/"
- #link(source + "src/compiler.zig")[Import syntax, source-file metadata, and lowering]
- #link(source + "src/module_registry.zig")[Module registry, path resolution, initialization, and snapshots]
- #link(source + "src/vm.zig")[Public-name checks, globals, and import and member handlers]
- #link(source + "src/objects/module.zig")[Module member storage]
- #link(source + "src/pm.zig")[Package dependency registration]
