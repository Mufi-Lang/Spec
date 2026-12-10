#import "../../../../src/template.typ": listing, trace, diagram, stack-transition
#import "../../../../src/diagrams.typ": mufi-figure
= Translating language constructs
This chapter specifies representative baseline lowering. Labels denote byte addresses and are resolved before execution. A sequence C(e) evaluates expression e and leaves one temporary result on the stack, assuming normal completion. A statement normally restores the temporary stack depth at its entry, except for declarations that extend the live local region or control transfers that change frames. These are compiler correctness obligations, not proven invariants of the current implementation.

== Arithmetic and precedence
Mufi's precedence-driven parser emits operations after their operands. For a binary expression, C(a op b) is C(a), followed by C(b), followed by the opcode for op. Parentheses affect grouping rather than introducing a runtime instruction. Unary operators are emitted after their operand. Constants can be folded by the compiler; examples with local variables avoid that simplification.

```text
a + b * c
```
Assume a, b and c occupy local slots 4, 5 and 6. The baseline translation is:
#listing((([0000], [`05 04`], [`OP_GET_LOCAL 4`]), ([0002], [`05 05`], [`OP_GET_LOCAL 5`]), ([0004], [`05 06`], [`OP_GET_LOCAL 6`]), ([0006], [`16`], [`OP_MULTIPLY`]), ([0007], [`14`], [`OP_ADD`])))
For a = 2, b = 3, c = 4, the temporary operand stack evolves as follows (the live local prefix is omitted).
#trace((([`GET_LOCAL 4`], [`[]`], [`[2]`]), ([`GET_LOCAL 5`], [`[2]`], [`[2,3]`]), ([`GET_LOCAL 6`], [`[2,3]`], [`[2,3,4]`]), ([`MULTIPLY`], [`[2,3,4]`], [`[2,12]`]), ([`ADD`], [`[2,12]`], [`[14]`])))

#diagram(read("../assets/diagrams/arithmetic-stack.svg", encoding: none), caption: [Temporary operand stack throughout arithmetic evaluation.])
#stack-transition("OP_MULTIPLY", (2, 3, 4), (2, 12))

#table(columns: (1fr, 2fr), inset: 5pt, [*Source operator*], [*Baseline emitted operation*], [`+`], [`OP_ADD`], [`-`], [`OP_SUBTRACT`], [`*`], [`OP_MULTIPLY`], [`/`], [`OP_DIVIDE`], [`%`], [`OP_MODULO`], [`^`], [`OP_EXPONENT`], [`-` unary], [`OP_NEGATE`], [`.*`], [`OP_ELEMENT_WISE_MULTIPLY`], [`./`], [`OP_ELEMENT_WISE_DIVIDE`], [`.^`], [`OP_ELEMENT_WISE_POWER`])
The handler pops b before a. Noncommutative operations therefore compute a minus b or a divided by b, not the reverse. Addition dispatches to string handling when applicable and otherwise to arithmetic handling; the latter includes specialized numeric, complex, vector, matrix and symbolic paths. The precise compatibility rules belong to a separate value semantics specification. Do not infer that every operator accepts every type.

== Literals, declarations and assignments
`emitConstant` emits `OP_CONSTANT` followed by a constant-pool index. Compact constant loads can substitute one opcode when the index falls in 0–15; they do not encode the numerical value. Nil and Boolean literals have dedicated single-byte opcodes.

```text
var x = 10;
x = x + 1;
```
For a local declaration, the initializer result becomes the live stack-backed slot. At top level, the appropriate global-definition instruction consumes the initializer and binds its name. Assume x is already local slot 4, and K[0] = 1. The second statement can be lowered to:
```text
OP_GET_LOCAL 4
OP_CONSTANT 0
OP_ADD
OP_SET_LOCAL 4
OP_POP
```
The assignment opcode preserves the computed value; the expression-statement compiler emits POP to discard it. For x initially 10, the local slot becomes 11, and the temporary evaluation stack returns to its prior depth. A nested assignment may retain its result for the enclosing expression.

`namedVariable` resolves local, captured and global names. Project globals normally use direct global slots; built-in module names use name-based lookup. The captured-variable emission path and compound-assignment handling merit dedicated tests: the current implementation's conditional encoding logic does not consistently distinguish upvalues from direct global slots, and compound assignment inspects parser state after parsing the right-hand side. Treat generalized lowering of those cases as intended semantics rather than verified behavior.

== Comparisons and Boolean expressions
#table(columns: (1fr, 2fr), inset: 5pt, [*Source operator*], [*Instructions after both operands*], [`==`], [`OP_EQUAL`], [`!=`], [`OP_EQUAL; OP_NOT`], [`>`], [`OP_GREATER`], [`<`], [`OP_LESS`], [`>=`], [`OP_LESS; OP_NOT`], [`<=`], [`OP_GREATER; OP_NOT`])
The compiler does not use the declared GREATER_EQUAL opcode for the ordinary greater-or-equal syntax in the inspected binary routine. Negating a strict comparison is equivalent to a non-strict comparison only on ordered operands. NaN handling requires explicit tests. NOT implements the VM falsey predicate, not a bitwise complement.

=== Short-circuit conjunction
For `a and b`, the `and_` compiler routine emits the following structure after the left expression:
```text
C(a)
OP_JUMP_IF_FALSE L_end
OP_POP
C(b)
L_end:
```
If a is falsey, it remains as the result. If a is truthy, it is discarded and b is evaluated. This is operand-valued short-circuit evaluation, not necessarily Boolean normalization.

=== Short-circuit disjunction
```text
C(a)
OP_JUMP_IF_FALSE L_rhs
OP_JUMP L_end
L_rhs:
OP_POP
C(b)
L_end:
```
The `or_` routine preserves a if truthy; otherwise it discards a and evaluates b. In both cases one value remains at the join point, and skipped operands have no evaluation side effects.

== Conditional statements
```text
if (a < b) {
    print(a);
} else {
    print(b);
}
```
With a and b in slots 4 and 5, a representative byte-exact baseline listing is:
#listing((([0], [`05 04`], [`GET_LOCAL 4`]), ([2], [`05 05`], [`GET_LOCAL 5`]), ([4], [`12`], [`LESS`]), ([5], [`1E 00 07`], [`JUMP_IF_FALSE 15`]), ([8], [`04`], [`POP`]), ([9], [`05 04`], [`GET_LOCAL 4`]), ([11], [`1C`], [`PRINT`]), ([12], [`1D 00 04`], [`JUMP 19`]), ([15], [`04`], [`POP`]), ([16], [`05 05`], [`GET_LOCAL 5`]), ([18], [`1C`], [`PRINT`]), ([19], [—], [Continuation])))
The displayed branch targets are absolute addresses for readability, while the actual operands are relative displacements. For example the conditional branch ends at offset 8 and has displacement 7, reaching offset 15. The unconditional branch ends at offset 15 and has displacement 4, reaching offset 19.

Both branches begin with POP because the conditional jump merely peeks at its operand. Printing consumes the selected value. At the merge point the temporary stack is empty on both paths. For a = 2 and b = 3 the executed offsets are 0, 2, 4, 5, 8, 9, 11, 12, then 19. For a = 4 and b = 3 they are 0, 2, 4, 5, 15, 16, 18, then 19.

#mufi-figure(
  "flowchart TD
  A[Evaluate condition] --> B{JUMP_IF_FALSE}
  B -->|Truthy| C[POP condition]
  B -->|Falsey| D[POP condition]
  C --> E[Execute then branch]
  D --> F[Execute else branch]
  E --> G[JUMP to end]
  G --> H[Continue execution]
  F --> H",
  width: 80%,
  caption: [Conditional control flow and cleanup of the retained condition.],
)

== While loops
```text
while (i < n) {
    i = i + 1;
}
```
Let R[4] be i, R[5] be n, and K[0] be 1. The loop condition is evaluated before each iteration. The `whileStatement` routine emits a forward conditional exit, a true-path POP, the body, and a backward LOOP. It patches the exit to a false-path POP.
#listing((([0], [`05 04`], [`GET_LOCAL 4`]), ([2], [`05 05`], [`GET_LOCAL 5`]), ([4], [`12`], [`LESS`]), ([5], [`1E 00 0C`], [`JUMP_IF_FALSE 20`]), ([8], [`04`], [`POP`]), ([9], [`05 04`], [`GET_LOCAL 4`]), ([11], [`00 00`], [`CONSTANT 0`]), ([13], [`14`], [`ADD`]), ([14], [`06 04`], [`SET_LOCAL 4`]), ([16], [`04`], [`POP`]), ([17], [`1F 00 14`], [`LOOP 0`]), ([20], [`04`], [`POP`]), ([21], [—], [Continuation])))
With i initially 0 and n = 3, the condition evaluates true at i = 0, 1 and 2, and false at i = 3. The true path increments i and clears temporary results before the backward branch. The false path clears the condition and exits. A correct lowering preserves the live local region and temporary stack depth at each loop header.

#mufi-figure(
  "flowchart TD
  A[Evaluate condition] --> B{JUMP_IF_FALSE}
  B -->|Truthy| C[POP condition]
  C --> D[Execute body]
  D --> E[OP_LOOP]
  E --> A
  B -->|Falsey| F[POP condition]
  F --> G[Scope cleanup and exit]",
  width: 80%,
  caption: [While-loop control-flow graph.],
)

== For loops
```text
for (var i = 0; i < n; i = i + 1) {
    print(i);
}
```
The compiler emits the increment before the body in physical bytecode order, then uses jumps to produce the required logical order.
```text
INITIALIZE i
L_condition:
    C(i < n)
    OP_JUMP_IF_FALSE L_exit
    OP_POP
    OP_JUMP L_body
L_increment:
    C(i = i + 1)
    OP_POP
    OP_LOOP L_condition
L_body:
    C(i)
    OP_PRINT
    OP_LOOP L_increment
L_exit:
    OP_POP
    SCOPE_CLEANUP
```
The first successful test jumps over the increment. The body then loops backward to the increment, which loops backward to the condition. If there is no condition, the conditional exit is omitted; if there is no increment, the loop back edge targets the condition directly. Local scope cleanup is performed after the loop. With n = 3 this example prints 0, 1, 2.

#mufi-figure(
  "flowchart TD
  A[Initialization] --> B[Evaluate condition]
  B --> C{JUMP_IF_FALSE}
  C -->|Truthy| D[POP condition]
  D --> E[JUMP to body]
  E --> F[Execute body]
  F --> G[OP_LOOP to increment]
  G --> H[Evaluate increment and POP]
  H --> I[OP_LOOP to condition]
  I --> B
  C -->|Falsey| J[POP condition]
  J --> K[Scope cleanup]",
  width: 80%,
  caption: [For-loop logical execution order with an increment clause. The increment block physically precedes the body, as shown in the preceding listing.],
)

== Foreach iteration
```text
foreach (entry in collection) {
    print(entry);
}
```
The inspected compiler evaluates collection once and retains it in a synthetic local C. It initializes a synthetic index I to zero and an item slot V to nil. The body is entered only if I is less than the current collection length.
```text
C(collection); bind local C
OP_CONSTANT zero; bind local I
OP_NIL; bind local V
L_test:
    OP_GET_LOCAL I
    OP_GET_LOCAL C
    OP_LENGTH
    OP_LESS
    OP_JUMP_IF_FALSE L_exit
    OP_POP
    OP_GET_LOCAL C
    OP_GET_LOCAL I
    OP_GET_INDEX
    OP_SET_LOCAL V
    OP_POP
    BODY
L_increment:
    OP_GET_LOCAL I
    OP_CONSTANT one
    OP_ADD
    OP_SET_LOCAL I
    OP_POP
    OP_LOOP L_test
L_exit:
    OP_POP
    SCOPE_CLEANUP
```
This is index-driven iteration rather than an independent iterator protocol. Length is evaluated on each condition check; mutation of the collection during iteration may therefore affect the result. Collection-specific length and indexing behavior determines which values are supported.

#mufi-figure(
  "flowchart TD
  A[Evaluate collection once] --> B[Initialize index and item slots]
  B --> C{Index below length?}
  C -->|Yes| D[POP condition and load indexed item]
  D --> E[Execute body]
  E --> F[Increment index]
  F --> G[OP_LOOP]
  G --> C
  C -->|No| H[POP condition]
  H --> I[Scope cleanup]",
  width: 80%,
  caption: [Foreach iteration through synthetic local slots.],
)

== Break, continue and scope
The compiler rejects break or continue outside a loop. Break emits a forward JUMP whose destination is patched after the normal condition cleanup. Continue emits a backward LOOP to the condition for while, or the increment for a for loop with an increment clause. For foreach it emits a forward JUMP patched to the synthetic increment section. The runtime BREAK and CONTINUE handlers are no-ops; source statements must not be lowered to those handlers alone.

The intended control-flow targets are established by the compiler's innermost-loop tracker. The inspected break and continue routines do not themselves emit explicit cleanup of deeper nested scopes. This requires verification for live local slots and captured upvalues when control exits a nested scope. Do not claim that scope unwinding is correct in all cases before such tests pass.

== Branch backpatching
`emitJump` writes an opcode and two placeholder bytes FF FF. Once the target is known, `patchJump` computes d = t - (p + 3), where p is the opcode address and t is the destination. The high byte is floor(d / 256) and the low byte is d modulo 256. `emitLoop` computes the inverse displacement d = (p + 3) - t for an earlier target. The compiler diagnoses distances greater than 65535. If a transformation changes instruction sizes, every affected target and displacement must be recomputed. Branch targets must be instruction boundaries.

#mufi-figure(
  "flowchart TD
  A[Emit opcode and FF FF placeholder] --> B[Compile intervening bytecode]
  B --> C[Determine target address t]
  C --> D[Compute displacement from end of jump]
  D --> E[Write high and low bytes]",
  width: 80%,
  caption: [Forward-branch displacement backpatching.],
)

== Function calls and returns
At the instruction level a call evaluates the callable and arguments in the expected order, then emits CALL with an argument count. A representative lowering of `f(a,b)` is:
```text
C(f)
C(a)
C(b)
OP_CALL 2
```
For a closure call the VM establishes a frame whose slot base refers into stack storage. Argument placement and frame setup must agree with the compiler's local-slot numbering. On return the result is popped, captured locations are closed as necessary, the frame is removed and the result is placed on the caller's stack. Native calls may complete without a new bytecode frame. RETURN terminates the interpreter when the last frame exits. Tail-call reuse is a separate handler, not a guarantee that recursive source code always receives tail-call optimization.

#mufi-figure(
  "sequenceDiagram
  participant A as Caller
  participant V as VM
  participant B as Callee
  A->>V: Push callable and arguments
  A->>V: OP_CALL argc
  V->>V: Establish closure call frame
  V->>B: Dispatch callee bytecode
  B->>V: OP_RETURN
  V->>V: Close upvalues and restore caller frame
  V-->>A: Push result",
  width: 100%,
  caption: [Closure-call and return protocol for a call with a surviving caller frame. Native calls and final-frame return follow different paths.],
)

== Closures and lexical capture
A function object in a constant pool provides bytecode and its upvalue count. CLOSURE reads the function index and then n pairs (isLocal,index). A local capture references the active frame slot, whereas a nonlocal capture references an upvalue of the enclosing closure. GET_UPVALUE and SET_UPVALUE then access that shared location. When the original stack location ceases to be live, CLOSE_UPVALUE or frame return preserves the captured value by closing it.
```text
OP_CLOSURE function_index
    01 04    ; capture local slot 4
    00 00    ; capture enclosing upvalue 0
```
This example is six bytes long, assuming the function declares two captures. The operand bytes are not independent instructions. Captured variable identity, mutation and lifetime must be tested separately from encoding length.

#mufi-figure(
  "flowchart TD
  A[OP_CLOSURE] --> B[Read function constant]
  B --> C[Read capture descriptors]
  C --> D{Local capture?}
  D -->|Yes| E[Capture frame slot]
  D -->|No| F[Reuse enclosing upvalue]
  E --> G[Closure upvalue array]
  F --> G
  G --> H[GET_UPVALUE / SET_UPVALUE]",
  width: 80%,
  caption: [Local and enclosing capture descriptors resolve to shared upvalue locations.],
)

== Classes, properties and methods
CLASS creates a class from a name constant. METHOD associates a closure with a class, while INHERIT copies inherited methods. Property access uses a name constant and replaces the receiver with the resolved value or bound method. Property assignment takes a receiver and a value and retains the assignment result. INVOKE encodes a method name and argument count; SUPER_INVOKE additionally expects the superclass in the runtime stack layout.
```text
C(receiver)
C(argument)
OP_INVOKE name_index 1
```
This listing describes the instruction-level call protocol rather than a verified compiler emission for every method syntax. Property and method lookup may use inline caches; cache validity must not change observable lookup semantics.

== Collections, ranges and numerical expressions
Indexing evaluates a target and an index before GET_INDEX. Index assignment evaluates target, index and value before SET_INDEX, retaining the assigned value. `OP_SLICE` consumes a target and two integer bounds. Strings use an exclusive end. Vectors use an inclusive end and accept negative indices. RANGE and RANGE_INCLUSIVE create different endpoint conventions; `OP_GET_RANGE_LENGTH` and `OP_CHECK_RANGE` use the range object's helpers.

For a vector literal with three entries, a representative construction sequence is:
```text
C(e1)
C(e2)
C(e3)
OP_FVECTOR 3
```
The handler consumes three values and pushes one vector. It uses the original stack order and converts primitive numbers to the vector element representation; nonnumeric values become zero in the inspected implementation. MATRIX encodes rows and columns as two u8 operands and consumes the corresponding row-major input values. A 2-by-2 construction with four stack inputs is therefore represented by `3C 02 02` in hexadecimal. MATRIX_SLICE instead consumes target and four bounds from the operand stack. Matrix operations `.*`, `./` and `.^` dispatch to their dedicated element-wise handlers rather than the ordinary arithmetic instructions.

For dictionary construction, HASH_TABLE pushes an empty table. Each key and value is evaluated and ADD_ENTRY consumes the pair while preserving the table. PAIR constructs a pair object from key and value. Collection-specific indexing and numeric conversion policies should be tested before treating this chapter as a full type-system specification.

== Modules and imports
Module and file import instructions encode name or path constants. Aliased import instructions add a second constant index for the alias; specific imports add a requested member constant. For `import "file.mufi" as helpers;`, the compiler emits `OP_IMPORT_FILE`, discards the file result, and emits `OP_IMPORT_FILE_AS` with the path and alias indices. The alias handler copies newly introduced globals without a public-name check. `OP_FROM_IMPORT_FILE` does check that a requested new global is public. `OP_IMPORT_SPECIFIC` loads the named module and currently ignores the requested member. `OP_GET_MODULE_MEMBER` reads an encoded name and replaces the module receiver with the resolved value. See MUFI-LANG-006 for source-level visibility and initialization.

== Optimized equivalents
A compact local instruction can replace a generic two-byte access for slots 0–3. Two consecutive local loads may be represented by GET_LOCAL_LOCAL with two explicit operands; this changes four bytes into three and two dispatches into one. For a local assignment such as `r6 = r4 + r5;`, an illustrative register-based replacement is:
```text
OP_GET_LOCAL 4
OP_GET_LOCAL 5
OP_ADD
OP_SET_LOCAL 6
OP_POP
```
```text
OP_ADD_REG 6 4 5
```
The baseline requires eight bytes and five dispatches; the register alternative requires four bytes and one dispatch. Equivalence assumes the destination is a valid live slot and the arithmetic result is discarded by the statement. If the assignment result is used by a larger expression, a register write alone does not reproduce the required stack result. These are structural savings, not benchmark measurements. The fused arithmetic handlers use their encoded constant or variable as the left operand and the previous stack value as the right operand, so operand order must be checked before applying a fusion. LESS_JUMP_IF_FALSE consumes both numeric operands and does not leave the comparison result, unlike LESS followed by the ordinary conditional jump; any cleanup must be adapted accordingly.


#diagram(read("../assets/diagrams/register-add.svg", encoding: none), caption: [Register addition reads source slots and writes a destination slot.])
