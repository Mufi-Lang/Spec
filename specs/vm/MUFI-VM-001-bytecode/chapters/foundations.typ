#import "../../../../src/template.typ": encoding, diagram, stack-effect-notation
#import "../../../../src/diagrams.typ": mufi-figure
= Scope and design
MufiZ implements a predominantly stack-oriented virtual machine with variable-length bytecode and explicit local-slot arithmetic extensions. This document describes its executable instruction vocabulary, operand layouts, successful state transitions and representative lowering of language constructs. The reference is pinned to commit `11697cc0c1131171057828b54541d79dc994e961` of the `next` branch. Opcode declarations are obtained from `src/chunk.zig`; execution semantics are based on the dispatch handlers in `src/vm.zig`; lowering is based on `src/compiler.zig`.

The distinction between source-language operations, encoded instructions and optimized sequences is essential. A source operator may lower to several opcodes, and a declared opcode may not be emitted in ordinary compilation. Example bytecode in this document is constructed from the source, not captured from a running compiler. It represents baseline lowering unless noted otherwise.

= Machine state and notation
The machine state comprises a bytecode stream B, constant pool K, operand stack S, call frames F and a global environment G. A frame stores its closure, instruction pointer and a pointer to local slots. Local slots R are backed by the VM stack; they are not an independent register file. The active frame determines which bytecode and constant pool are accessible. The interpreter fetches an opcode, advances the instruction pointer by one byte, and dispatches the associated handler. The handler consumes any additional operands and carries out its operation.

#mufi-figure(
  "flowchart TD
  A[Source code] --> B[Compiler]
  B --> C[Bytecode chunk]
  C --> D[Instruction dispatch]
  D --> E[Stack instructions]
  D --> F[Register instructions]
  E --> G[Operand stack]
  F --> H[Frame-local slots]
  H -. Backed by .-> G",
  width: 80%,
  caption: [Compiler and hybrid virtual machine execution model.],
)

#table(columns: (1fr, 3fr), inset: 6pt, [*Notation*], [*Interpretation*], [`S, a, b`], [Stack prefix S with b at the top and a immediately below.], [`K[i]`], [Constant-pool entry i.], [`R[i]`], [Local slot i in the active call frame.], [`U[i]`], [Captured upvalue i in the active closure.], [`G[name]`], [Name-based global environment.], [`Gslot[i]`], [Direct global-value slot.], [`pc`], [Byte address of the instruction opcode, before fetch.], [`d`], [Branch displacement relative to the end of the instruction.])

Stack effects describe successful execution. The notation omits the unchanged stack prefix. #stack-effect-notation("a,b -> c") replaces the two top values with `c`. #stack-effect-notation("a -> a") preserves the top value. #stack-effect-notation("- -> -") leaves the stack depth unchanged without an explicit push or pop. Local-slot writes can nevertheless mutate stack-backed storage. All examples assume well-formed bytecode, valid indices, initialized locals and sufficient stack capacity. These are preconditions, not claims that every handler validates them.

The VM treats nil-tagged values and Boolean false as falsey. Numeric zero and empty strings are truthy. At the pinned revision, the nil constructor returns integer zero, so the nil opcode currently produces a truthy value. MUFI-LANG-001 records the language-level nil rule and this implementation difference. Instruction operands and stack values are distinct: an encoded operand is a byte in B, while a runtime operand is a Value obtained from the stack or another storage location.

= Instruction encoding
An opcode is an unsigned eight-bit value. An instruction occupies one opcode byte followed by zero or more operand bytes. The instruction length is opcode-dependent. Ordinary constant indices, local slots and argument counts are encoded as `u8`. The compiler allows up to 256 constants per chunk. Long branch offsets are unsigned 16-bit quantities in high-byte-first order; short branch operands use signed eight-bit representations. The VM's backward short-loop handler expects a nonnegative distance.

#encoding(([Opcode (u8)], [Index (u8)]))
#align(center, text(size: 9pt)[Figure 1. Conventional constant or local access.])
#encoding(([Opcode (u8)], [High byte], [Low byte]))
#align(center, text(size: 9pt)[Figure 2. Long branch.])
#encoding(([Opcode (u8)], [Destination], [Source 1], [Source 2]))
#align(center, text(size: 9pt)[Figure 3. Register arithmetic.])

For a long forward branch at p, the next address is p + 3 + d; for a long backward loop it is p + 3 - d. A short jump uses $p + 2 + d$ with a signed displacement. A short loop uses $p + 2 - d$ with a distance in the range 0–127. A closure contains a constant index and two bytes per captured upvalue, so its length is 2 + 2n for n captures. Direct global slots use one operand byte for indices 0–127, or two when the high bit of the first is set; the remaining fifteen bits encode the slot. The representable maximum is 32767, independently of whether all such slots are allocated.

== Chunk representation
A Chunk stores byte count, capacity, contiguous code bytes, a parallel i32 source-line array, a constant pool and optional sparse inline caches. With n used bytes, the code and line arrays alone contain 5n bytes of occupied element storage; allocated capacity and object storage are additional. This is not a serialized bytecode file format. The reference does not claim a stable on-disk ABI.

#diagram(read("../assets/diagrams/chunk.svg", encoding: none), caption: [Illustrative chunk with two constant loads and an addition.])

== Opcode allocation
#table(columns: (1fr, 2fr), inset: 5pt, [*Range*], [*Family*], [0–66], [Baseline], [67–82], [Compact constants], [83–90], [Compact locals], [91–93], [Compact branches], [94–97], [Visibility and file imports], [100–191], [Sparse superinstruction allocation], [192–195], [Register arithmetic], [196–211], [Global slots, loops, bitwise and numerical extensions])
Unassigned values are not valid instructions. The range comments in the implementation do not fully reflect later extensions. Use the actual enum and dispatch table, rather than assuming every value within a range is assigned.
