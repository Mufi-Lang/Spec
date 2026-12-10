#import "../../../../src/template.typ": entry
#import "../opcode-fields.typ": opcode-fields
#let render-entry(row) = entry(row.slice(1), fields: opcode-fields.at(row.at(2), default: ()))
#let rows = csv("../opcodes.csv").slice(1)
= Instruction set reference
The following entries enumerate all declared opcode values at the pinned revision. The encoding field shows the opcode byte in hexadecimal, followed by typed operands in stream order. The stack effect is a successful-path summary; asterisks denote effects across completed calls. The conditional and error notes identify important restrictions, not an exhaustive validation contract. All instructions listed have corresponding dispatch-table assignments; this does not establish that the compiler emits them or that all handlers are correct.

== Constants and stack
#for row in rows.filter(r => r.at(0) == "Constants and stack") { render-entry(row) }

== Local, global and captured storage
#for row in rows.filter(r => r.at(0) == "Local, global and captured storage") { render-entry(row) }

== Objects and closures
#for row in rows.filter(r => r.at(0) == "Objects and closures") { render-entry(row) }

== Arithmetic and comparison
#for row in rows.filter(r => r.at(0) == "Arithmetic and comparison") { render-entry(row) }

== Control flow and calls
#for row in rows.filter(r => r.at(0) == "Control flow and calls") { render-entry(row) }

== Collections and numerical objects
#for row in rows.filter(r => r.at(0) == "Collections and numerical objects") { render-entry(row) }

== Modules and visibility
#for row in rows.filter(r => r.at(0) == "Modules and visibility") { render-entry(row) }

== Fused and register instructions
#for row in rows.filter(r => r.at(0) == "Fused and register instructions") { render-entry(row) }
