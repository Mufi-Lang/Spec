= Correctness, limitations and validation
This specification is a working description of one implementation revision. The enum, dispatch table, encoder, analyzer and compiler are not entirely synchronized. A declared mnemonic or a comment in the encoder is not sufficient to infer successful behavior. The following issues should be resolved before claiming stable bytecode compatibility.

- Instruction-length analysis omits several newer opcodes, including four-byte register arithmetic. It also treats INT as a one-byte instruction although the handler reads a constant index, and assigns an operand to INHERIT although its handler reads none.
- The general format helper uses outdated numeric mappings, including vector and matrix instructions. Its generic iterator does not determine closure length from the referenced function's upvalue count.
- Closure length in the analyzer is estimated by scanning potential capture descriptors. A valid following instruction can resemble such a descriptor. It should instead use the function's actual capture count.
- `OP_IMPORT_MODULE_AS` reads two constant indices in the VM. The analyzer reports two bytes total instead of three. It also defaults `OP_SYMBOL` to one byte even though the VM reads a name index.
- `OP_LOOP_COUNT` uses the first operand byte both as the local slot and as the high byte of the backward displacement. The handler compares the slot with the top-of-stack limit and leaves both unchanged. The disassembler reads a two-byte jump displacement. A separate slot-plus-offset encoding is unresolved.
- `OP_SET_GLOBAL_CONST` writes through `tableSet` and reports an undefined-variable error on a false return. The table API returns false for an existing key, even after writing the value. This handler therefore cannot be assumed to preserve ordinary global assignment semantics.
- Short jump eligibility excludes -128; the signed negation path needs edge-case tests, and LOOP_SHORT requires a nonnegative displacement.
- Default optimizer settings disable superinstruction fusion because of constant-index corruption concerns. The implementation skips chunks containing jumps; constant folding inside the optimizer is temporarily disabled despite configuration flags. This is distinct from compiler-side folding.
- The compiler's nested scope behavior for break and continue and its encoding of captured variables require targeted validation. Unknown opcodes reach an error handler in the VM, but format/analyzer helpers default to simple one-byte lengths.

== Suggested test matrix
#table(columns: (1fr, 2fr), inset: 5pt, [*Category*], [*Test*], [Encoding], [Compare decoder lengths against actual bytes consumed by every handler.], [Stack], [Verify exact successful stack depth and values, including peek-preserving operations.], [Arithmetic], [Test operand ordering, runtime type combinations, NaN, zero divisors and dimension errors.], [Branches], [Test zero displacement, boundary distances, both condition paths and invalid targets.], [Loops], [Check zero iterations, nested break/continue, captured locals and repeated stack balance.], [Calls], [Check arity, native and closure calls, recursion, tail-call fallback and returned values.], [Closures], [Check zero, one and multiple captures and lifetime after return.], [Globals], [Check slots 127, 128 and higher, const rules and exported bindings.], [Optimizations], [Differentially execute baseline and optimized chunks and compare observable results.])

The recommended long-term design is one authoritative opcode metadata registry from which instruction declarations, decoder lengths, stack effects, disassembler tables and documentation can be generated. Dynamic effects (calls, collection construction, closure captures) need explicit metadata functions rather than fixed integers. Invalid opcode or operand encodings should be rejected by a verifier, not silently treated as one-byte instructions.

= Appendix: numerical opcode index
#let rows = csv("../opcodes.csv").slice(1)
#table(columns: (0.65fr, 0.75fr, 2.8fr, 1fr), inset: 4pt, table.header([*Dec*], [*Hex*], [*Mnemonic*], [*Bytes*]), ..rows.map(r => (r.at(1), r.at(3), raw(r.at(2)), r.at(5))).flatten())

= Source references
#let base = "https://github.com/Mufi-Lang/MufiZ/blob/11697cc0c1131171057828b54541d79dc994e961/"
The following source files constitute the implementation evidence for this draft. Source inspection was performed without building or executing MufiZ. The document uses independently written explanations and illustrative pseudocode rather than reproducing implementation source.
- #link(base + "src/chunk.zig")[src/chunk.zig] — opcode enumeration, chunk storage and constants.
- #link(base + "src/vm.zig")[src/vm.zig] — instruction dispatch and operational handlers.
- #link(base + "src/compiler.zig")[src/compiler.zig] — expression lowering, variable resolution and branch backpatching.
- #link(base + "src/table.zig")[src/table.zig] — name-table writes and return values.
- #link(base + "src/objects/fvec.zig")[src/objects/fvec.zig] — vector slice bounds.
- #link(base + "src/debug.zig")[src/debug.zig] — disassembly and displayed operand formats.
- #link(base + "src/instruction_format.zig")[src/instruction_format.zig] — encoding utilities and format metadata.
- #link(base + "src/bytecode_analyzer.zig")[src/bytecode_analyzer.zig] — instruction length and analysis infrastructure.
- #link(base + "src/bytecode_optimizer.zig")[src/bytecode_optimizer.zig] — optimization settings and limitations.

Brand artwork: Mufi-lang project, #link("https://creativecommons.org/licenses/by-sa/4.0/")[CC BY-SA 4.0]. No change to the license of the underlying MufiZ code is intended.
