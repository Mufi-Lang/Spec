# MUFI-VM-001 Mufi Bytecode

Working draft v0.1.0, pinned to MufiZ commit `11697cc0c1131171057828b54541d79dc994e961`.

The spec covers instruction encoding, operational semantics, and translation of language constructs. It includes 136 opcode entries, a numerical index, and byte-exact baseline listings for arithmetic, conditionals, and while loops. The listings are worked examples. Some entries still need edge-case verification, and `LOOP_COUNT` is provisional.

Edit `opcodes.csv` to update both an instruction's entry and its numerical index. Fixed-width encoding diagrams are defined in `opcode-fields.typ`. The chapter sources contain the Mermaid diagrams, and `assets/diagrams/` holds the SVG figures and the retained SVG versions of some Mermaid diagrams.

See the [repository build instructions](../../../README.md#build).
