// Shared Mufi Mermaid style. Requires Typst >= 0.15.0.
#import "@preview/merman:0.6.0": mermaid, mermaid-figure, mermaid-profile, show-mermaid-blocks

#let mufi-profile = mermaid-profile(
  background: "#FFFFFF",
  typography: (font: ("Inter", "sans-serif"), size: "14px"),
  theme-name: "base",
  theme-variables: (
    primaryColor: "#E1F0E9",
    primaryTextColor: "#141A1D",
    primaryBorderColor: "#216C59",
    lineColor: "#647079",
    secondaryColor: "#F7F8FA",
    tertiaryColor: "#F7F8FA",
    actorBkg: "#E1F0E9",
    actorBorder: "#216C59",
    actorTextColor: "#141A1D",
    signalColor: "#647079",
    signalTextColor: "#141A1D",
  ),
)

#let mufi-diagram = mermaid.with(profile: mufi-profile, width: 85%, error-mode: "panic")
#let mufi-figure = mermaid-figure.with(profile: mufi-profile, width: 85%, numbering: none, error-mode: "panic")
#let mufi-mermaid-block = show-mermaid-blocks(profile: mufi-profile, width: 85%, error-mode: "panic")
