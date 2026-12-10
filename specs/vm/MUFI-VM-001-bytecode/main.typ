#import "../../../src/template.typ": mufi-doc
#import "../../../src/diagrams.typ": mufi-mermaid-block

#show raw.where(lang: "mermaid"): mufi-mermaid-block
#show: mufi-doc.with(
  title: "Mufi Bytecode",
  subtitle: "Instruction Set and Language Translation",
  version: "0.1.0",
  document-id: "MUFI-VM-001",
  category: "Virtual Machine Architecture",
)
#outline(title: [Contents], depth: 2)
#pagebreak()
#include "chapters/foundations.typ"
#pagebreak()
#include "chapters/instructions.typ"
#pagebreak()
#include "chapters/translation.typ"
#pagebreak()
#include "chapters/verification.typ"
