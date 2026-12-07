// Mufi-lang Technical Document Template

#let forest = rgb("#216C59")
#let mint = rgb("#83D9B6")
#let graphite = rgb("#141A1D")
#let slate = rgb("#1B2327")
#let muted = rgb("#647079")
#let border = rgb("#D8E0DF")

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

  v(0.5cm)

  text(
    font: "Inter",
    size: 9pt,
    weight: "semibold",
    fill: forest,
  )[#upper(category)]

  v(8pt)

  text(
    font: "Inter",
    size: 28pt,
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
    columns: (1fr, 1fr),
    row-gutter: 12pt,

    metadata("Author", author),
    metadata("Version", version),
    metadata("Status", status),
    metadata("Document ID", document-id),
  )

  v(14pt)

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

  body
}
