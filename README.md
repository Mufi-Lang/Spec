# Mufi Specifications

Technical specifications for Mufi-Lang.

<!-- spec-index:start -->

| ID | Specification | Version | Status |
| --- | --- | --- | --- |
| MUFI-LANG-001 | [Mufi Values and Operations](specs/language/MUFI-LANG-001-values-and-operations.typ) | 0.1.0 | Draft |
| MUFI-LANG-002 | [Bindings, Scope, and Closures](specs/language/MUFI-LANG-002-bindings-scope-and-closures.typ) | 0.1.0 | Draft |
| MUFI-LANG-003 | [Functions and Control Flow](specs/language/MUFI-LANG-003-functions-and-control-flow.typ) | 0.1.0 | Draft |
| MUFI-LANG-004 | [Lexical Structure and Grammar](specs/language/MUFI-LANG-004-lexical-structure-and-grammar.typ) | 0.1.0 | Draft |
| MUFI-LANG-005 | [Collections and Numerical Types](specs/language/MUFI-LANG-005-collections-and-numerical-types.typ) | 0.1.0 | Draft |
| MUFI-LANG-006 | [Modules and Imports](specs/language/MUFI-LANG-006-modules-and-imports.typ) | 0.1.0 | Draft |
| MUFI-VM-001 | [Mufi Bytecode](specs/vm/MUFI-VM-001-bytecode/main.typ) | 0.1.0 | Draft |

<!-- spec-index:end -->

## Repository layout

- `specs/` groups specifications by subject. Each multi-file specification keeps its chapters, data, and figures in its own directory.
- `src/template.typ` provides the shared document layout and helpers for opcode entries, bit fields, execution traces, stacks, bytecode listings, and SVG figures.
- `src/diagrams.typ` provides the shared Mermaid style and rendering helpers.
- `examples/template-demo.typ` shows the basic template setup.
- `src/spec.css` provides the shared stylesheet for HTML exports. The site uses the [official Mufi favicon](https://branding.mufi-lang.org/assets/favicon.ico).
- `scripts/build_specs.py` updates the index and builds the static site.
- `out/` holds generated PDFs, HTML previews, and the site.

## Build

Use Typst 0.15.0 or newer. Run these commands from the repository root. The font path loads the bundled Inter font. The bytecode spec uses `@preview/merman:0.6.0`, which requires network access on the first build or an existing package cache.

```sh
mkdir -p out
typst compile --root . --font-path src/assets specs/vm/MUFI-VM-001-bytecode/main.typ out/MUFI-VM-001.pdf
typst compile --root . --font-path src/assets examples/template-demo.typ out/template-demo.pdf
```

To refresh the README index and generate a homepage that links to existing HTML and PDF exports, run:

```sh
python3 scripts/build_specs.py
```

Open `out/index.html` locally, or serve `out/` with a static web server. The homepage links to files named after the document ID, such as `out/MUFI-VM-001.html` and `out/MUFI-VM-001.pdf`. Run the script again when you add an export. This command creates the homepage without compiling or copying the export files. Use `--index-only` to refresh just the README table. The script discovers `main.typ` and `MUFI-*.typ` entry points under `specs/` and reads each title, ID, version, and status from its `mufi-doc` settings.

To build the HTML preview with Typst's experimental HTML exporter, run the command below. The stylesheet and figures are embedded in the output file.

```sh
typst compile --features html --root . --font-path src/assets specs/vm/MUFI-VM-001-bytecode/main.typ out/MUFI-VM-001.html
```

## GitHub Pages

In the GitHub repository, select **Settings → Pages → Build and deployment → Source → GitHub Actions**. The Pages workflow runs on pushes to `main` and can also be run manually from the Actions tab. It uses `python3 scripts/build_specs.py --export` with a clean output directory to build and publish the homepage, HTML specs, and PDFs. To build the same files locally, run that command with the default output directory.

The shared template and brand artwork are licensed under CC BY-SA 4.0. The imported bytecode specification's license is pending confirmation.
