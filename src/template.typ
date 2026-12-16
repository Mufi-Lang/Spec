// Mufi-lang Technical Document Template

#let forest = rgb("#216C59")
#let mint = rgb("#83D9B6")
#let graphite = rgb("#141A1D")
#let slate = rgb("#1B2327")
#let muted = rgb("#647079")
#let border = rgb("#D8E0DF")

#let mufi-paged-doc(
  title: "Untitled Document",
  subtitle: "",
  author: "Mustafif Khan",
  version: "0.1.0",
  status: "Draft",
  document-id: "MUFI-001",
  category: "Language Design",
  document-type: "Technical Specification",
  abstract: none,
  book-cover: false,
  body,
) = {
  set document(
    title: title,
    author: author,
  )

  set text(
    font: "Libertinus Serif",
    size: 11pt,
    fill: graphite,
    lang: "en",
  )

  set par(
    justify: true,
    leading: 0.65em,
  )

  set page(
    paper: "a4",
    margin: (
      top: 3.25cm,
      bottom: 2.5cm,
      left: 2.5cm,
      right: 2.5cm,
    ),

    header: [
      #grid(
        columns: (1fr, 1fr),
        align: (left + horizon, right + horizon),

        image(
          "assets/logo-light.svg",
          width: 3.5cm,
        ),

        [
          #text(
            font: "Inter",
            size: 8pt,
            fill: muted,
          )[#upper(document-type)]

          #text(
            font: "Inter",
            size: 8pt,
            fill: forest,
          )[#document-id]
        ],
      )

      #v(5pt)

      #line(
        length: 100%,
        stroke: 1pt + forest,
      )
    ],

    footer: context [
      #line(
        length: 100%,
        stroke: 0.5pt + border,
      )

      #set text(
        font: "Inter",
        size: 8pt,
        fill: muted,
      )

      Mufi-Lang · #document-id

      v#version · Page #counter(page).display("1")
    ],
  )

  set heading(numbering: "1.1")

  show heading.where(level: 1): set text(
    font: "Inter",
    size: 16pt,
    weight: "bold",
    fill: forest,
  )

  show heading.where(level: 2): set text(
    font: "Inter",
    size: 13pt,
    weight: "semibold",
    fill: graphite,
  )

  show heading.where(level: 3): set text(
    font: "Inter",
    size: 11pt,
    weight: "semibold",
    fill: graphite,
  )

  // Document title

  v(if book-cover { 4cm } else { 0.5cm })

  text(
    font: "Inter",
    size: 9pt,
    weight: "semibold",
    fill: forest,
  )[#upper(category)]

  v(8pt)

  text(
    font: "Inter",
    size: if book-cover { 42pt } else { 28pt },
    weight: "bold",
    fill: graphite,
  )[#title]

  v(5pt)

  text(
    font: "Inter",
    size: 12pt,
    fill: muted,
  )[#subtitle]

  v(18pt)

  // Document metadata

  let metadata(label, value) = [
    #set par(leading: 5pt)

    #text(
      font: "Inter",
      size: 8pt,
      fill: muted,
    )[#upper(label)]
    #linebreak()
    #text(
      font: "Inter",
      size: 10pt,
      weight: "medium",
    )[#value]
  ]

  grid(
    columns: (auto, auto),
    column-gutter: 24pt,
    row-gutter: 12pt,

    metadata("Author", author),
    metadata("Version", version),
    metadata("Status", status),
    metadata("Document ID", document-id),
  )

  v(7pt)

  line(
    length: 100%,
    stroke: 0.5pt + border,
  )

  v(10pt)

  // Abstract

  if abstract != none {
    text(
      font: "Inter",
      size: 12pt,
      weight: "bold",
      fill: forest,
    )[Abstract]

    v(5pt)

    abstract

    v(15pt)
  }

  // Main document content

  if book-cover { pagebreak() }
  body
}

#let mufi-doc(
  title: "Untitled Document",
  subtitle: "",
  author: "Mustafif Khan",
  version: "0.1.0",
  status: "Draft",
  document-id: "MUFI-001",
  category: "Language Design",
  document-type: "Technical Specification",
  abstract: none,
  book-cover: false,
  body,
) = context {
  if target() == "html" {
    set text(lang: "en")
    set heading(numbering: "1.1")
    show pagebreak: _ => none
    show h: _ => [#sym.space.nobreak]

    let metadata(label, value) = html.elem("div")[
      #html.elem("dt", label)
      #html.elem("dd", value)
    ]

    html.elem("html", attrs: (lang: "en"), [
      #html.elem("head")[
        #html.elem("meta", attrs: (charset: "utf-8"))
        #html.elem("meta", attrs: (name: "viewport", content: "width=device-width, initial-scale=1"))
        #html.elem("title", title)
        #html.elem("link", attrs: (rel: "icon", href: "favicon.ico"))
        #html.elem("style", read("spec.css"))
        #html.elem("script", read("theme.js"))
        #html.elem("script", attrs: (type: "module", src: "runner/examples.mjs"), [])
      ]
      #html.elem("body")[
        #html.elem("header", attrs: (class: "spec-cover"))[
          #html.elem("div", attrs: (class: "spec-masthead"))[
            #html.elem("a", attrs: (class: "spec-home-logo", href: "index.html", "aria-label": "Mufi-Lang specifications homepage"))[
              #html.elem("span", attrs: (class: "brand-light"))[#image("assets/logo-light.svg", alt: "Mufi-Lang")]
              #html.elem("span", attrs: (class: "brand-dark"))[#image("assets/logo-dark.svg", alt: "Mufi-Lang")]
            ]
            #html.elem("span", document-type)
            #html.elem("button", attrs: (
              class: "theme-toggle", type: "button", "aria-label": "Dark mode",
              "aria-pressed": "false", title: "Toggle dark mode", hidden: "",
            ))[#html.elem("span", attrs: ("aria-hidden": "true"))[]]
          ]
          #html.elem("a", attrs: (class: "spec-back-link", href: "index.html"))[
            #html.elem("span", attrs: ("aria-hidden": "true"))[←]
            Go back
          ]
          #html.elem("p", attrs: (class: "spec-category"), category)
          #html.elem("h1", title)
          #if subtitle != "" {
            html.elem("p", attrs: (class: "spec-subtitle"), subtitle)
          }
          #html.elem("dl", attrs: (class: "spec-metadata"))[
            #metadata("Author", author)
            #metadata("Version", version)
            #metadata("Status", status)
            #metadata("Document ID", document-id)
          ]
        ]
        #html.elem("main")[
          #if abstract != none {
            html.elem("section", attrs: (class: "spec-abstract"))[
              #html.elem("h2")[Abstract]
              #abstract
            ]
          }
          #body
        ]
      ]
    ])
  } else {
    [#metadata((id: document-id, title: title, subtitle: subtitle, version: version, status: status, category: category)) <mufi-spec-index>]
    mufi-paged-doc(
      title: title,
      subtitle: subtitle,
      author: author,
      version: version,
      status: status,
      document-id: document-id,
      category: category,
      document-type: document-type,
      abstract: abstract,
      book-cover: book-cover,
      body,
    )
  }
}

// Preserve formatted content used by legacy chapters.
#let code-value(value) = if type(value) == content { value } else { raw(str(value)) }

// CSV stack effects use ASCII separators. Render those separators as math arrows.
#let stack-effect-notation(value) = if type(value) == str and value.contains(" -> ") {
  box(value.split(" -> ").map(code-value).join([ $arrow.r$ ]))
} else {
  code-value(value)
}

#let web-table(class, body) = context if target() == "html" {
  html.elem("div", attrs: (class: class), body)
} else {
  body
}

// Each field can be legacy content (one byte) or a named bit-field.
#let encoding(fields, total-label: none) = {
  let fields = fields.map(f => if type(f) == dictionary { f } else { (name: f, value: none, bits: 8) })
  if fields.len() > 0 {
    let total = fields.map(f => f.bits).sum()
    let positions = fields.enumerate().map(((i, f)) => {
      let high = total - fields.slice(0, i).fold(0, (a, b) => a + b.bits) - 1
      let low = high - f.bits + 1
      text(size: 8pt, fill: muted)[#high–#low]
    })
    block(breakable: false, above: 5pt, below: 5pt)[
      #web-table("spec-encoding", table(
        columns: fields.map(f => f.bits * 1fr),
        align: center + horizon,
        inset: 4pt,
        stroke: (x, y) => if y == 1 { 0.5pt + border } else { none },
        fill: (x, y) => if y == 1 { if x == 0 { rgb("#E1F0E9") } else { rgb("#F7F8FA") } },
        ..positions,
        ..fields.map(f => [
          #context if target() == "html" { strong(f.name) } else { text(size: 8pt, weight: "bold", f.name) }
          #if f.at("value", default: none) != none { linebreak(); text(size: 8pt, code-value(f.value)) }
        ]),
        ..fields.map(f => text(size: 8pt, fill: muted)[#f.bits bits]),
      ))
      #let label = if total-label == none { [#total bits (#(total / 8) bytes)] } else { total-label }
      #context if target() == "html" {
        html.elem("p", attrs: (class: "spec-encoding-total"), label)
      } else {
        align(center, text(size: 8pt, fill: muted, label))
      }
    ]
  }
}

// Both CSV rows and named manual entries are accepted.
#let render-entry(
  mnemonic: "", opcode: "", length: "", operands: (),
  stack-effect: none, description: none, fields: (), semantics: none,
  operation: none, exceptions: none, notes: none, example: none,
  layout: none,
) = {
    heading(level: 3, outlined: false, raw(mnemonic))
    block(breakable: false, above: 4pt, below: 6pt)[
      #line(length: 100%, stroke: 0.8pt + forest)
      #if description != none { description }
      #web-table("spec-opcode", table(columns: (1fr, 2.5fr), inset: 5pt, stroke: 0.5pt + border,
        fill: (x, y) => if x == 0 { rgb("#F7F8FA") },
        [*Opcode*], opcode, [*Length*], length,
        ..(if layout != none { ([*Encoding*], layout) } else { ([*Operands*], if operands.len() == 0 { [None] } else { operands.join(", ") }) }),
        [*Stack effect*], if stack-effect == none { [Not specified] } else { stack-effect },
      ))
      #if fields.len() > 0 { encoding(fields) }
      #for (label, value) in (("Operational semantics", semantics), ("Operation", operation), ("Exceptions", exceptions), ("Conditions and notes", notes), ("Example", example)) {
        if value != none {
          v(3pt)
          context if target() == "html" {
            html.elem("strong", attrs: (class: "spec-entry-label"), [#label.])
          } else {
            text(weight: "bold", fill: forest)[#label.]
          }
          h(0.25em)
          value
        }
      }
    ]
}

#let entry(..args) = {
  let row = args.pos().at(0, default: none)
  if row == none {
    render-entry(..args.named())
  } else {
    render-entry(mnemonic: row.at(1), opcode: [#row.at(2) (#row.at(0))], length: row.at(4),
      stack-effect: stack-effect-notation(row.at(5)), layout: code-value(row.at(3)),
      operation: row.at(6), notes: row.at(7), ..args.named())
  }
}

#let csv-entry(row, fields: ()) = entry(row, fields: fields)

#let trace(rows, show-pc: false, show-locals: false, show-notes: false) = {
  let rows = rows.map(r => if type(r) == array { (instruction: r.at(0), before: r.at(1), after: r.at(2)) } else { r })
  let headers = ([*Step*], ..(if show-pc { ([*PC*],) } else { () }), [*Instruction*], [*Before*], [*After*], ..(if show-locals { ([*Locals*],) } else { () }), ..(if show-notes { ([*Notes*],) } else { () }))
  let widths = (0.45fr, ..(if show-pc { (0.8fr,) } else { () }), 2fr, 1.2fr, 1.2fr, ..(if show-locals { (1.2fr,) } else { () }), ..(if show-notes { (1.5fr,) } else { () }))
  let cells = rows.enumerate().map(((i, r)) => (str(i + 1), ..(if show-pc { (code-value(r.at("pc", default: "")),) } else { () }), code-value(r.instruction), code-value(r.before), code-value(r.after), ..(if show-locals { (r.at("locals", default: [—]),) } else { () }), ..(if show-notes { (r.at("notes", default: [—]),) } else { () }))).flatten()
  table(columns: widths, inset: 5pt, align: left + horizon, stroke: 0.5pt + border,
    fill: (x, y) => if y == 0 { rgb("#E1F0E9") } else if calc.rem(y, 2) == 0 { rgb("#F7F8FA") },
    table.header(..headers), ..cells)
}

#let stack(values, title: none, width: 2.2cm) = align(center)[
  #if title != none { text(size: 9pt, weight: "bold", fill: muted, title); v(4pt) }
  #block(width: width, inset: 3pt, stroke: (left: 0.8pt + muted, right: 0.8pt + muted, bottom: 0.8pt + muted))[
    #if values.len() == 0 { text(size: 8pt, fill: muted)[Empty] } else {
      for value in values.rev() {
        block(width: 100%, inset: 5pt, above: 1pt, below: 1pt, fill: rgb("#E1F0E9"), stroke: 0.5pt + forest, align(center, code-value(value)))
      }
    }
  ]
]

#let stack-transition(instruction, before, after) = context {
  if target() == "html" {
    let column(title, values) = html.elem("div")[
      #html.elem("strong", title)
      #if values.len() == 0 {
        html.elem("p")[Empty]
      } else {
        html.elem("ul", values.rev().map(value => html.elem("li", code-value(value))).join())
      }
    ]
    html.elem("div", attrs: (class: "spec-stack-transition"), [
      #column("Before", before)
      #html.elem("div")[
        #code-value(instruction)
        #linebreak()
        $arrow.r$
      ]
      #column("After", after)
    ])
  } else {
    block(breakable: false)[
      #grid(columns: (1fr, 1.5fr, 1fr), align: center + horizon, gutter: 8pt,
        stack(before, title: "Before"), [#text(size: 8pt, code-value(instruction)) \ #text(fill: forest, size: 18pt)[$arrow.r$]], stack(after, title: "After"))
    ]
  }
}

// Pass image bytes from read() to resolve spec-local paths at the call site.
#let diagram(source, caption: none, width: 100%) = figure(image(source, width: width), caption: caption, numbering: none)

#let listing(
  rows,
  show-bytes: true,
  show-labels: false,
  show-notes: false,
) = {
  // Normalize old array rows into dictionaries.
  let rows = rows.map(row => {
    if type(row) == array {
      (
        offset: row.at(0),
        bytes: row.at(1),
        instruction: row.at(2),
        notes: row.at(3, default: []),
        label: "",
      )
    } else {
      row
    }
  })

  // Preserve existing content, otherwise render as code.
  let as-code(value) = {
    if type(value) == content {
      value
    } else {
      raw(str(value))
    }
  }

  let headers = (
    [*Offset*],
    ..if show-labels { ([*Label*],) } else { () },
    ..if show-bytes { ([*Bytes*],) } else { () },
    [*Instruction*],
    ..if show-notes { ([*Description*],) } else { () },
  )

  let widths = (
    0.8fr,
    ..if show-labels { (0.9fr,) } else { () },
    ..if show-bytes { (1.2fr,) } else { () },
    2.5fr,
    ..if show-notes { (2.5fr,) } else { () },
  )

  let cells = rows.map(row => (
    as-code(row.offset),

    ..if show-labels {
      (as-code(row.at("label", default: "")),)
    } else { () },

    ..if show-bytes {
      (as-code(row.at("bytes", default: "")),)
    } else { () },

    text(
      size: 9pt,
      fill: forest,
      as-code(row.instruction),
    ),

    ..if show-notes {
      (row.at("notes", default: []),)
    } else { () },
  )).flatten()

  table(
    columns: widths,
    align: left + horizon,
    inset: 6pt,
    stroke: 0.5pt + border,

    fill: (x, y) => {
      if y == 0 {
        rgb("#E1F0E9")
      } else if calc.rem(y, 2) == 0 {
        rgb("#F7F8FA")
      } else {
        white
      }
    },

    table.header(..headers),

    ..cells,
  )
}
